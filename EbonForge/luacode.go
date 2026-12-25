package main

import (
	"html"
	"regexp"
	"strconv"
	"strings"
)

// Reading Lua just well enough to see what an addon's code calls. Comments are skipped, strings are decoded, and the
// usual tricks for hiding a name are undone: "Send".."Mail", "\83\101\110\100", string.char(83, 101, ...), _G["..."].

type token struct {
	kind   byte   // n name, s text, # number, ~ for .., or the character itself
	text   string // decoded
	line   int
	coded  int  // how many of its letters are written as numbers
	hidden bool // put together from pieces, turned around, or written as numbers
	global bool // it was written as _G.name or _G["name"]
}

func isLetter(c byte) bool { return c == '_' || c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' }
func isDigit(c byte) bool  { return c >= '0' && c <= '9' }

// longBracket returns the text inside [[ ]] or [==[ ]==] at i, and where it ends.
func longBracket(src string, i int) (text string, end int, ok bool) {
	j := i + 1
	for j < len(src) && src[j] == '=' {
		j++
	}
	if j >= len(src) || src[j] != '[' {
		return "", 0, false
	}
	stop := "]" + src[i+1:j] + "]"
	at := strings.Index(src[j+1:], stop)
	if at < 0 {
		return src[j+1:], len(src), true
	}
	return src[j+1 : j+1+at], j + 1 + at + len(stop), true
}

// quoted decodes the text that starts with a quote at i.
func quoted(src string, i int) (text string, end int, coded int) {
	var out strings.Builder
	for j := i + 1; j < len(src); j++ {
		c := src[j]
		if c == src[i] {
			return out.String(), j + 1, coded
		}
		if c == '\n' {
			return out.String(), j, coded
		}
		if c != '\\' || j+1 >= len(src) {
			out.WriteByte(c)
			continue
		}
		j++
		if isDigit(src[j]) {
			k := j
			for k < len(src) && k < j+3 && isDigit(src[k]) {
				k++
			}
			n, _ := strconv.Atoi(src[j:k])
			if n > 32 && n < 127 {
				coded++
			}
			out.WriteByte(byte(n))
			j = k - 1
			continue
		}
		switch src[j] {
		case 'n':
			out.WriteByte('\n')
		case 't':
			out.WriteByte('\t')
		case 'r':
			out.WriteByte('\r')
		default:
			out.WriteByte(src[j])
		}
	}
	return out.String(), len(src), coded
}

func readLua(src string) []token {
	var out []token
	line := 1
	for i := 0; i < len(src); {
		c, from := src[i], i
		switch {
		case c == '\n' || c == ' ' || c == '\t' || c == '\r':
			i++
		case strings.HasPrefix(src[i:], "--"):
			i += 2
			if i < len(src) && src[i] == '[' {
				if _, end, ok := longBracket(src, i); ok {
					i = end
					break
				}
			}
			for i < len(src) && src[i] != '\n' {
				i++
			}
		case c == '"' || c == '\'':
			text, end, coded := quoted(src, i)
			out, i = append(out, token{kind: 's', text: text, line: line, coded: coded, hidden: coded > 2}), end
		case c == '[' && i+1 < len(src) && (src[i+1] == '[' || src[i+1] == '='):
			text, end, ok := longBracket(src, i)
			if !ok {
				out, i = append(out, token{kind: '[', text: "[", line: line}), i+1
				break
			}
			out, i = append(out, token{kind: 's', text: text, line: line}), end
		case isLetter(c):
			for i < len(src) && (isLetter(src[i]) || isDigit(src[i])) {
				i++
			}
			out = append(out, token{kind: 'n', text: src[from:i], line: line})
		case isDigit(c):
			for i < len(src) && (isLetter(src[i]) || isDigit(src[i]) || src[i] == '.') {
				i++
			}
			out = append(out, token{kind: '#', text: src[from:i], line: line})
		case strings.HasPrefix(src[i:], "..."):
			out, i = append(out, token{kind: 'v', text: "...", line: line}), i+3
		case strings.HasPrefix(src[i:], ".."):
			out, i = append(out, token{kind: '~', text: "..", line: line}), i+2
		default:
			out, i = append(out, token{kind: c, text: src[i : i+1], line: line}), i+1
		}
		if c == '\n' {
			line++
		} else if i > from+1 {
			line += strings.Count(src[from:i], "\n")
		}
	}
	return simplify(out)
}

// simplify undoes the hiding, until nothing changes any more. Joining the pieces of a long text is one step a round, so
// that happens first.
func simplify(t []token) []token {
	t = joinTexts(t)
	for range 6 {
		out := make([]token, 0, len(t))
		for i := 0; i < len(t); {
			is := func(at int, kind byte, text string) bool {
				return i+at < len(t) && t[i+at].kind == kind && (text == "" || t[i+at].text == text)
			}
			switch {
			case is(0, '(', "") && is(1, 's', "") && is(2, ')', "") && (len(out) == 0 || out[len(out)-1].kind != 'n' && out[len(out)-1].kind != ']'): // ("text")
				out = append(out, t[i+1])
				i += 3
			case is(0, 'n', "_G") && is(1, '[', "") && is(2, 's', "") && is(3, ']', ""): // _G["SendMail"]
				out = append(out, token{kind: 'n', text: t[i+2].text, line: t[i].line, hidden: t[i+2].hidden, global: true})
				i += 4
			case is(0, 'n', "_G") && is(1, '.', "") && is(2, 'n', ""): // _G.SendMail
				name := t[i+2]
				name.global = true
				out = append(out, name)
				i += 3
			case is(0, 'n', "getglobal") && is(1, '(', "") && is(2, 's', "") && is(3, ')', ""):
				out = append(out, token{kind: 'n', text: t[i+2].text, line: t[i].line, hidden: t[i+2].hidden, global: true})
				i += 4
			case is(0, 'n', "string") && is(1, '.', "") && (is(2, 'n', "char") || is(2, 'n', "reverse")): // string.char and string.reverse
				out = append(out, token{kind: 'n', text: "str" + t[i+2].text, line: t[i].line})
				i += 3
			case is(0, 'n', "strchar") && is(1, '(', "") && is(2, '#', ""):
				var text strings.Builder
				j := i + 2
				for j+1 < len(t) && t[j].kind == '#' && (t[j+1].kind == ',' || t[j+1].kind == ')') {
					n, _ := strconv.Atoi(t[j].text)
					text.WriteByte(byte(n))
					j += 2
				}
				if t[j-1].kind != ')' {
					out, i = append(out, t[i]), i+1
					break
				}
				out = append(out, token{kind: 's', text: text.String(), line: t[i].line, coded: text.Len(), hidden: true})
				i = j
			case (is(0, 'n', "strreverse") || is(0, 'n', "strrev")) && is(1, '(', "") && is(2, 's', "") && is(3, ')', ""):
				out = append(out, token{kind: 's', text: backwards(t[i+2].text), line: t[i].line, coded: t[i+2].coded, hidden: true})
				i += 4
			case is(0, 's', "") && is(1, ':', "") && is(2, 'n', "reverse") && is(3, '(', "") && is(4, ')', ""):
				out = append(out, token{kind: 's', text: backwards(t[i].text), line: t[i].line, coded: t[i].coded, hidden: true})
				i += 5
			default:
				out, i = append(out, t[i]), i+1
			}
		}
		if len(out) == len(t) {
			return out
		}
		t = joinTexts(out)
	}
	return t
}

// joinTexts makes one text out of "Send".."Mail", however many pieces there are.
func joinTexts(t []token) []token {
	out := t[:0]
	for i := 0; i < len(t); i++ {
		one := t[i]
		if one.kind == 's' && i+2 < len(t) && t[i+1].kind == '~' && t[i+2].kind == 's' {
			var text strings.Builder
			text.WriteString(one.text)
			for i+2 < len(t) && t[i+1].kind == '~' && t[i+2].kind == 's' {
				text.WriteString(t[i+2].text)
				one.coded += t[i+2].coded
				i += 2
			}
			one.text, one.hidden = text.String(), true
		}
		out = append(out, one)
	}
	return out
}

func backwards(s string) string {
	b := []byte(s)
	for i, j := 0, len(b)-1; i < j; i, j = i+1, j-1 {
		b[i], b[j] = b[j], b[i]
	}
	return string(b)
}

var xmlCode = regexp.MustCompile(`(?s)<(?:Script|On[A-Z]\w*)(?:\s[^>]*[^/>])?>(.*?)</(?:Script|On[A-Z]\w*)>`)

// readXML reads the pieces of Lua inside an interface file.
func readXML(src string) []token {
	var out []token
	for _, m := range xmlCode.FindAllStringSubmatchIndex(src, -1) {
		code := src[m[2]:m[3]]
		code = strings.TrimSuffix(strings.TrimPrefix(strings.TrimSpace(code), "<![CDATA["), "]]>")
		first := strings.Count(src[:m[2]], "\n")
		for _, t := range readLua(html.UnescapeString(code)) {
			t.line += first
			out = append(out, t)
		}
		out = append(out, token{kind: ';', text: ";", line: first})
	}
	return out
}
