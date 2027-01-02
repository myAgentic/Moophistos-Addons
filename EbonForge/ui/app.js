"use strict";

// EbonForge's window. It shows what /api/state says and sends orders to /api/...; everything else happens in the program.
// Names and texts come from other people's addons, so they are only ever set as text, never as HTML.

const key = location.hash.slice(1);
const $ = id => document.getElementById(id);

let data = null;         // the last answer of /api/state
let page = "mine";
let kind = "all";        // which category Get addons shows
let opened = new Set();  // rows that show their details
let place = null;        // the folder that is open while choosing the game folder
let choosing = false;    // the game folder is being changed
let drawn = {};          // what each part of the window was last drawn from
let told = "";           // the newest line of the log that was already shown as a message
let order = "";          // what Get addons is sorted by

// building blocks

function h(what, props, ...inside) {
  const [name, ...classes] = what.split(".");
  const node = document.createElement(name || "div");
  if (classes.length) node.className = classes.join(" ");
  for (const [k, v] of Object.entries(props || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k.startsWith("on")) node.addEventListener(k.slice(2), v);
    else if (["value", "checked", "disabled", "selected"].includes(k)) node[k] = v;
    else node.setAttribute(k, v === true ? "" : v);
  }
  node.append(...inside.flat(3).filter(x => x !== null && x !== undefined && x !== false && x !== ""));
  return node;
}

// drawn with lines, so they take the color of the text around them
const shapes = {
  load: "M12 3v12M7 10.500l5 5 5-5M4 20h16",
  talk: "M4 4.500h16v11.500h-8l-5 4.500v-4.500H4z",
  heart: "M12 20C5.500 15.500 3 12.200 3 8.900 3 6.100 5.100 4 7.700 4c1.800 0 3.400 1 4.300 2.600C12.900 5 14.500 4 16.300 4 18.900 4 21 6.100 21 8.900c0 3.300-2.500 6.600-9 11.100z",
  thumb: "M8 11l4-8c1.700 0 2.700 1.400 2.300 3L13.500 9.500H18c1.600 0 2.700 1.500 2.300 3l-1.500 6c-.3 1.200-1.300 2-2.500 2H8M3.500 11H8v9.500H3.500z",
  bug: "M12 7.500c2.700 0 4.500 2.200 4.500 5.500S14.700 20.500 12 20.500 7.500 16.300 7.500 13 9.300 7.500 12 7.500zM9 8c-.3-2.500.9-4 3-4s3.300 1.500 3 4M12 11v9.500M3.500 8.500l4 2M20.500 8.500l-4 2M3 14.500h4.500M21 14.500h-4.500M4.500 20.500l3.700-3M19.500 20.500l-3.700-3",
};
function icon(name, turned) {
  const make = (tag, at) => { const n = document.createElementNS("http://www.w3.org/2000/svg", tag); for (const k in at) n.setAttribute(k, at[k]); return n; };
  const svg = make("svg", { viewBox: "0 0 24 24", class: "icon" + (turned ? " turned" : ""), "aria-hidden": "true" });
  svg.append(make("path", { d: shapes[name] }));
  return svg;
}

const button = (look, text, act, more) => h("button." + look, { type: "button", onclick: act, ...more }, text);
const plural = (n, one, many) => n + " " + (n === 1 ? one : many || one + "s");
const listOf = words => words.length < 2 ? words.join("") : words.slice(0, -1).join(", ") + " and " + words[words.length - 1];

function ago(when) {
  const t = new Date(when), s = (Date.now() - t) / 1000;
  if (!(t.getFullYear() > 2000)) return "";
  if (s < 60) return "just now";
  if (s < 3600) return plural(Math.floor(s / 60), "minute") + " ago";
  if (t.toDateString() === new Date().toDateString()) return "today at " + t.toLocaleTimeString([], { hour: "numeric", minute: "2-digit" });
  return t.toLocaleDateString([], { month: "short", day: "numeric", year: t.getFullYear() === new Date().getFullYear() ? undefined : "numeric" });
}

// put replaces what a part of the window shows, and keeps the keyboard focus and the place where it was scrolled to.
function put(node, ...inside) {
  const focus = document.activeElement && node.contains(document.activeElement) ? document.activeElement.dataset.key : null;
  const top = node.scrollTop;
  node.replaceChildren(...inside.flat(3).filter(Boolean));
  node.scrollTop = top;
  if (focus) { // a button that is gone passes the focus on to its row
    const same = node.querySelector(`[data-key="${CSS.escape(focus)}"]`) || node.querySelector(`[data-key$="${CSS.escape(" " + focus.split(" ").pop())}"]`);
    same?.focus({ preventScroll: true });
  }
}

// changed says whether a part has to be drawn again.
function changed(part, ...from) {
  const now = JSON.stringify(from);
  if (drawn[part] === now) return false;
  drawn[part] = now;
  return true;
}

// talking to the program

let quiet;
function say(text, calm) {
  const box = $("message");
  box.textContent = text;
  box.classList.toggle("note", !!calm);
  box.hidden = false;
  if (box.showPopover) { // in front of an open dialog
    if (box.matches(":popover-open")) box.hidePopover();
    box.showPopover();
  }
  clearTimeout(quiet);
  quiet = setTimeout(() => { $("message").hidden = true; }, 5000 + text.length * 60);
}

async function call(name, body) {
  let answer;
  $("message").hidden = true;
  try {
    const r = await fetch("/api/" + name, { method: "POST", headers: { "X-Key": key }, body: body instanceof Blob ? body : JSON.stringify(body || {}) });
    answer = r.ok ? await r.json() : { error: "EbonForge didn't accept that: " + (await r.text()).trim() + "." };
  } catch {
    return null; // follow() notices when the program is gone
  }
  if (answer.error) {
    say(sentence(answer.error));
    return null;
  }
  return answer;
}

async function follow() {
  for (let misses = 0; ;) {
    try {
      const r = await fetch("/api/state?rev=" + (data ? data.rev : -1), { headers: { "X-Key": key } });
      if (r.status === 403) return over("This window belongs to an earlier start of EbonForge", "Close it and start EbonForge again.");
      data = await r.json();
      misses = 0;
      document.title = "EbonForge " + data.version;
      $("version").textContent = data.version;
      if (data.leaving) {
        window.close();
        return over("EbonForge is closed", "You can close this window.");
      }
    } catch {
      if (++misses > 4) return over("EbonForge isn't running any more", "Your addons stay as they are. Close this window and start EbonForge again to keep them up to date.");
      await new Promise(done => setTimeout(done, 500));
      continue;
    }
    try {
      draw();
    } catch (problem) { // a mistake in the window must not look like the program has ended
      console.error(problem);
    }
  }
}

function over(title, text) {
  if ($("dialog").open) $("dialog").close();
  $("shell").hidden = true;
  $("start").hidden = false;
  put($("start"), h("div.step", null, h("h1", null, title), h("p", null, text)));
}

// drawing

function draw() {
  const first = !data.accepted || !data.game || choosing;
  $("start").hidden = !first;
  $("shell").hidden = first;
  if (first) {
    if (changed("start", data.accepted, data.game, data.guesses, place, choosing)) put($("start"), data.accepted ? chooseGame() : warning());
  } else {
    drawRail();
    drawLight();
    drawNotice();
    drawWork();
    drawPage();
  }
  drawQuestion();
  drawOlder();
  const newest = data.log[0];
  if (newest && newest.kind !== "ok") {
    const mark = newest.when + newest.text;
    if (told !== mark && Date.now() - new Date(newest.when) < 15000) say(newest.text, newest.kind === "note");
    told = mark;
  }
}

function drawRail() {
  for (const b of document.querySelectorAll("#rail button[data-page]")) {
    if (b.dataset.page === page) b.setAttribute("aria-current", "page"); else b.removeAttribute("aria-current");
  }
  const ready = data.mine.filter(m => m.next && !m.held).length, stopped = data.mine.filter(m => m.held).length;
  $("count-mine").textContent = stopped ? "!" : ready || "";
  $("count-mine").title = stopped ? "The safety check holds back " + plural(stopped, "update") : ready ? plural(ready, "update") + " ready" : "";
  $("count-mine").classList.toggle("alarm", stopped > 0);
  const broken = pairs(data.clashes.filter(c => c.bad)).length;
  $("count-compat").textContent = broken || "";
  $("count-compat").title = broken ? plural(broken, "problem") + " to look at" : "";
  const starting = data.busy && data.busy.id === "" && /^(Getting ready|Starting)/.test(data.busy.text);
  $("play").disabled = data.running || !!starting || !data.programs.length;
  $("play").textContent = starting ? "Starting" : "Play";
  const starts = data.programs.find(p => p.file === data.play)?.name;
  $("where").textContent = data.running ? data.mine.some(m => m.reload) ? "Type /reload in the game to use what's new." : "The game is open. Updates go in anyway when a /reload is enough for them."
    : !data.programs.length ? "There is no program to start in your game folder."
    : data.auto ? "Updates your addons, then starts " + starts + "." : "Starts " + starts + ".";
}

// drawLight shows whether the fight logs get through to Moophisto.
function drawLight() {
  const on = data.canShare && data.logs, state = !on ? "" : data.share ? data.link || "trying" : "off";
  const sent = new Date(data.sharedAt), ever = sent.getFullYear() > 2000;
  $("light").hidden = !on;
  $("light").className = state;
  $("light").lastElementChild.textContent = { off: data.shareSaid ? "Fight logs: not shared" : "Fight logs: not shared yet", trying: "Fight logs: connecting", green: "Fight logs: connected", waits: "Fight logs: connected, but they have to wait", red: "Fight logs: no connection" }[state] || "";
  $("light").title = { off: data.errors ? "Only errors are sent." : "EbonForge doesn't contact the service while you don't share.", trying: "EbonForge looks whether the service for the logs is there.", green: "The service for the logs answers." + (ever ? " The last ones were sent " + ago(sent) + "." : " New fights go there after you log out or reload."),
    waits: "The service answers, but takes no more logs right now. EbonForge tries again within the hour.", red: "The service for the logs can't be reached. EbonForge tries again every two minutes, and no fight gets lost." }[state] || "";
}

const SENT = "your class, talents, skill tree, glyphs, Echoes, affixes, gear and stats, what you fought for how long, the damage of each skill, and every buff and debuff in the fight, with the day but not the time. Your name, your account and other files are never sent, and neither are other players. Somebody who knows your gear could recognize your character by it, so the logs themselves aren't published, only the builds that come out of them.";

const ERRORS = "which addon and version it was, where in the code it broke and the way there, the numbers that the code was working with, which pages were open, the zone, how often it came, and the day but not the time. If other addons were on the way there, the names of their files are in it. Your name, other players, chat, your account and other files are never sent.";

// drawNotice says what gets shared, before anything is: fight logs, and then errors.
function drawNotice() {
  const show = data.canShare && data.logs && !data.shareSaid && data.fights > 0;
  const broke = !show && data.canShare && !data.errorsSaid && data.errorsFound > 0;
  $("notice").hidden = !show && !broke;
  $("notice").setAttribute("aria-label", broke ? "Sending errors" : "Sharing your fight logs");
  if (broke && changed("notice", "errors", data.errorsFound, data.errorSample)) put($("notice"), h("h2", null, "Help to fix errors in Moophisto's addons"),
    h("p", null, "Something broke in them while you played. EbonForge can send Moophisto " + (data.errorsFound === 1 ? "the error that's saved already" : "the " + data.errorsFound + " errors that are saved already") + " and new ones after you play, so that they get fixed: " + ERRORS),
    h("p", null, "Nothing has been sent yet. You can switch it off and delete what you've sent at any time in the Settings."),
    h("details", null, h("summary", null, "Show what's sent for one error"), h("pre.sample", null, data.errorSample)),
    h("div.buttons", null, button("go", "OK, send them", () => call("errors", { on: true }), { "data-key": "errors yes" }), button("calm", "Don't send", () => call("errors", { on: false }), { "data-key": "errors no" })));
  if (show && changed("notice", data.fights, data.sample)) put($("notice"), h("h2", null, "Your fights help to find better builds"),
    h("p", null, "EbonForge shares the fights of Moo's Meter with Moophisto, " + (data.fights === 1 ? "the one that's saved already" : "the " + data.fights.toLocaleString("en-US") + " that are saved already") + " and the new ones after you play: " + SENT),
    h("p", null, "Nothing has been sent yet. You can switch it off and delete what you've shared at any time in the Settings."),
    data.sample && h("details", null, h("summary", null, "Show what's sent for one fight"), h("pre.sample", null, data.sample)),
    h("div.buttons", null, button("go", "OK, share them", () => call("share", { on: true }), { "data-key": "share yes" }), button("calm", "Don't share", () => call("share", { on: false }), { "data-key": "share no" })));
}

function drawWork() {
  const b = data.busy;
  $("work").hidden = !b;
  if (!b) return;
  const waiting = data.waiting.length;
  $("work-text").textContent = b.text + (waiting ? ", then " + plural(waiting, "more thing") : "");
  $("bar").classList.toggle("unknown", !(b.total > 0));
  $("bar").style.setProperty("--heat", b.total > 0 ? Math.min(100, 100 * b.done / b.total) + "%" : "0%");
}

function drawPage() {
  for (const p of document.querySelectorAll(".page")) p.hidden = p.id !== page;
  const working = data.busy && data.busy.id && data.busy.text, line = data.waiting.filter(Boolean);
  if (page === "mine" && changed("mine", data.list.length, data.mine, data.found, data.others, data.removed, data.clashes, data.compared, working, data.busy && !working, line, data.running, data.auto, data.newer, ago(data.checked), [...opened])) put($("mine"), pageMine());
  if (page === "get") drawGet(working, line);
  if (page === "compat" && changed("compat", data.clashes, data.compared, data.read, data.mine.map(m => m.id), data.others, data.list.length, working, line, [...opened])) put($("compat"), pageCompat());
  if (page === "log" && changed("log", data.log, new Date().getDate())) put($("log"), pageLog());
  if (page === "settings" && changed("settings", data.mine.length, data.removed, data.game, data.addons, data.auto, data.play, data.programs, data.version, data.newer, data.command, data.menu, data.antivirus, data.older, !!data.busy, data.logs, data.fights, data.share, data.shareSaid, data.shared, data.sample, data.errors, data.errorsSaid, data.errorsFound, data.errorSample)) put($("settings"), pageSettings());
  heat();
}

// heat shows a download on the addon's own plate: it glows brighter the further it gets.
function heat() {
  for (const s of document.querySelectorAll(".stamp.hot-now")) {
    const b = data.busy;
    s.style.setProperty("--heat", b && b.total > 0 ? 100 * b.done / b.total : 0);
  }
}

function go(to) {
  page = to;
  $("message").hidden = true;
  draw();
}

function flip(id) {
  if (!opened.delete(id)) opened.add(id);
  draw();
}

// the pages

const kindOf = id => {
  const e = data.list.find(e => e.id === id);
  return e ? data.categories.indexOf(e.cat) : -1;
};

function stamp(name, id) {
  const words = name.replace(/^(Ebon(hold)?|Echo|Ew|Affix|Auto)(?=[A-Z ])/, "").trim() || name;
  const letters = words.match(/[A-Z0-9]/g) || [words[0].toUpperCase()];
  const working = data.busy && data.busy.id === id && id;
  return h("div.stamp.k" + kindOf(id) + (working ? ".hot-now" : ""), { "aria-hidden": true }, letters.slice(0, 2).join(""));
}

// stage is what an addon's row says while something happens to it.
function stage(id) {
  if (data.busy && data.busy.id === id) return h("span.hot", null, data.busy.text.split(" ")[0]);
  if (data.waiting.includes(id)) return h("span.quiet", null, "In line");
  return null;
}

function pageMine() {
  const mine = data.mine, stopped = mine.filter(m => m.held), all = mine.filter(m => m.next && !m.held);
  const later = all.filter(m => m.waits), ready = all.filter(m => !m.waits), held = ready.filter(m => !m.auto), fresh = mine.filter(m => m.reload);
  const out = [];
  if (data.newer) {
    out.push(h("p.news", null, "EbonForge " + data.newer + " is out, this is " + data.version + ". ", button("bare", "Get it on GitHub", () => call("open", { what: "launcher" }))));
  }
  if (fresh.length) out.push(h("p.news", { role: "status" }, listOf(fresh.map(m => m.name)) + (fresh.length === 1 ? " was" : " were") + " updated while you play. Type ", h("strong", null, "/reload"), " in the game to use " + (fresh.length === 1 ? "it." : "them.")));
  out.push(h("div.top", null, h("h1", null, "My addons"),
    ready.length > 0 && button("go", ready.length === 1 ? "Update 1 addon" : "Update all " + ready.length, () => call("update", { id: "" }), { "data-key": "all" }),
    mine.some(m => !m.zip) && button("calm", "Check for updates", () => call("check"), { disabled: !!(data.busy && !data.busy.id), "data-key": "check" }),
    data.game && button("calm", "Open the AddOns folder", () => call("open", { what: "folder" }), { "data-key": "folder" })));

  const others = data.others.filter(o => !o.known);
  if (!mine.length && !data.found.length && !others.length && !data.removed.length) {
    out.push(h("p.empty", null, "There is nothing here yet. Pick addons under ", button("bare", "Get addons", () => go("get")), ". You can also drop a zip from the Ebonhold Discord anywhere on this window."));
    return out;
  }
  if (mine.length) {
    let how = stopped.length && !all.length ? "" : ready.length ? plural(ready.length, "update") + (ready.length === 1 ? " is" : " are") + " ready." : later.length ? "" : "Everything is up to date.";
    if (!ago(data.checked)) how = "";
    else {
      if (held.length && data.auto) {
        how += held.length < ready.length ? " Automatic updates are off for " + held.length + " of them, so these wait for you."
          : held.length === 1 ? " It waits for you, because automatic updates are off for this addon." : " They wait for you, because automatic updates are off for these addons.";
      }
      if (later.length) how += (how ? " " : "") + plural(later.length, "update") + (later.length === 1 ? " goes" : " go") + " in as soon as you close the game, because a /reload isn't enough for " + (later.length === 1 ? "it." : "them.");
    }
    out.push(h("p.lead", { role: "status" }, how, ago(data.checked) && how ? " Checked " + ago(data.checked) + "." : "",
      stopped.length > 0 && h("span.bad", null, " The safety check holds back " + plural(stopped.length, "update") + ".")));
    out.push(h("div.heads", { "aria-hidden": true }, h("span", null, "Addon"), h("span", null, "Version"), h("span.since", null, "Feedback"), h("span", null, "")));
    out.push(h("ul.list", null, mine.map(rowMine)));
  }
  if (data.found.length) {
    const easy = data.found.filter(f => f.ids.length === 1);
    out.push(h("div.top.part", null, h("h2", null, "Already in your AddOns folder"),
      easy.length > 1 && button("calm", "Keep all " + easy.length + " updated", () => takeOver(easy), { "data-key": "takeall" })));
    out.push(h("p.lead", null, "EbonForge knows these, but doesn't update them yet." + (easy.length ? " When you choose Keep updated, the author's current version takes the place of yours. Your copy gets saved, and your settings in the game stay." : "")));
    out.push(h("ul.list", null, data.found.map(rowFound)));
  }
  if (others.length) {
    out.push(h("h2.part", null, "Other addons"),
      h("p.lead", null, "These aren't in EbonForge's list, so it can't update them. It can remove them. If one of them has a GitHub page, paste the link under ", button("bare", "Get addons", () => go("get")), " and it gets updated, too."),
      h("ul.list", null, others.map(rowOther)));
  }
  if (data.removed.length) {
    out.push(h("h2.part", null, "Removed"), h("p.lead", null, "A copy of these is still there, in case you change your mind."),
      h("ul.list", null, data.removed.map(r => h("li", null, h("div.row.post", null,
        h("div.what", null, h("span.name", null, r.name), h("span.by", null, ago(r.when))),
        h("div.act", null, stage(r.key) || button("calm", "Put it back", () => call("putback", { key: r.key }), { "data-key": "putback " + r.key, "aria-label": "Put " + r.name + " back" })))))));
  }
  return out;
}

// what the files say about how addons get along

// pairs puts everything together that is about the same addons.
function pairs(clashes) {
  const all = new Map();
  for (const c of clashes) {
    const id = c.folders.join("/") || c.kind;
    if (!all.has(id)) all.set(id, { id, names: c.names, folders: c.folders, list: [] });
    all.get(id).list.push(c);
  }
  return [...all.values()];
}

const same = (a, b) => a.toLowerCase() === b.toLowerCase();

// owner finds the addon that a folder belongs to: one that EbonForge looks after, or another one.
function owner(folder) {
  const m = data.mine.find(m => m.folders.some(f => same(f, folder)));
  if (m) return { name: m.name, id: m.id, stamp: m.id, remove: name => removal(m, folder, name) };
  const o = data.others.find(o => o.folders.some(f => same(f, folder)));
  return o && { name: o.title, id: "own:" + o.folder, kept: o.kept, remove: name => removal(o, folder, name) };
}

// mainFolder is the one that an addon is known by.
const mainFolder = (folders, id) => folders.find(f => same(f, data.list.find(e => e.id === id)?.folder || "")) || [...folders].sort((a, b) => a.length - b.length)[0];

// trouble is the short version for an addon's own row. When it's about a single part of the addon, it says which one.
function trouble(folders, id) {
  const mine = f => folders.some(x => same(x, f)), hit = data.clashes.filter(c => c.folders.some(mine));
  if (!hit.length) return null;
  const c = hit[0], at = c.folders.findIndex(mine), alone = same(c.folders[at], mainFolder(folders, id)); // the worst comes first
  const them = [...new Set(hit.filter(x => x.kind === c.kind && x.folders.includes(c.folders[at])).flatMap(x => x.names.filter((_, i) => !mine(x.folders[i]))))];
  const words = { needs: "can't work without ", broken: "can't be loaded by the game", version: "is made for another version of the game", twice: "is much the same as ", job: "does the same job as ",
    slash: "shares a command with " }[c.kind] || (c.bad ? "doesn't work together with " : "could get in the way of ");
  const what = words + (c.need || listOf(them.length > 3 ? [...them.slice(0, 3), plural(them.length - 3, "other")] : them));
  const text = alone ? (what.charAt(0).toUpperCase() + what.slice(1)).replace(/^Is /, "").replace(/^./, x => x.toUpperCase()) : c.names[at] + " " + what;
  return h("div.trouble", null, button(c.bad ? "bare.bad" : "bare", text, () => go("compat"), { "data-key": "trouble " + folders[0] }));
}

function pageCompat() {
  const out = [h("div.top", null, h("h1", null, "Compatibility"))];
  if (!data.compared) return [...out, h("p.empty", null, "EbonForge is reading your addons. That takes a few seconds.")];
  if (!data.read) return [...out, h("p.empty", null, "There are no addons in your game yet. Once there are, EbonForge reads their files here and tells you whether they get along.")];
  out.push(h("p.lead", null, "EbonForge has read the files of the " + (data.read === 1 ? "one addon" : data.read + " addons") + " in your game and compared what they use: settings, commands, windows, and the parts of the game they change. It can't see everything, and a shared name doesn't always do harm. It also counts addons that you have switched off in the game."));
  const bad = pairs(data.clashes.filter(c => c.bad)), maybe = pairs(data.clashes.filter(c => !c.bad));
  if (bad.length) out.push(h("h2.part", null, "Broken"), h("ul.list", null, bad.map(rowClash)));
  if (maybe.length) out.push(h("h2.part", null, "Could get in each other's way"), h("ul.list", null, maybe.map(rowClash)));
  if (!bad.length && !maybe.length) out.push(h("p.empty", null, "They get along. Nothing in the files says otherwise."));
  return out;
}

function rowClash(p) {
  const who = p.folders.map(owner), show = opened.has("clash " + p.id), why = p.list.flatMap(c => c.why || []);
  const need = p.list.find(c => c.need), other = need && data.list.find(e => same(e.folder, need.need)), fix = p.list.some(c => c.fix);
  const now = who.map(o => o && stage(o.id)).find(Boolean) || other && stage(other.id), small = p.list.every(c => c.kind === "slash");
  return h("li", null,
    h("div.row.clash", null, h("div.pair", null, p.names.map((name, i) => stamp(name, who[i]?.stamp))),
      h("div.what", null, h("span.name", null, p.names.join(" and ")), p.list.map(c => h("p", null, c.text)),
        need && !other && h("p.quiet", null, need.need + " isn't in EbonForge's list either. Ask for it where you got " + p.names[0] + "."),
        h("div.links", null, now || [
          other && button("go", "Install " + other.name, () => call("install", { id: other.id }), { "data-key": "need " + p.id }),
          fix && button("go", "Repair the folder", () => call("fix", { id: p.folders[0] }), { "data-key": "fix " + p.id }),
          !small && who.map((o, i) => o && !o.kept && button("calm", "Remove " + p.names[i], () => o.remove(p.names[i]), { "data-key": "out " + i + " " + p.id }))],
          why.length > 0 && button("bare", show ? "Hide the places" : "Show where", () => flip("clash " + p.id), { "aria-expanded": String(show), "data-key": "why " + p.id })),
        show && h("ul.where", null, [...new Set(why)].map(w => h("li", null, w))))));
}

function rowMine(m) {
  const now = stage(m.id), show = opened.has(m.id);
  let act;
  if (now) act = now;
  else if (m.held) act = button("calm.bad", "Look at " + m.next, () => call("install", { id: m.id }), { disabled: data.running, "data-key": "up " + m.id, title: "The safety check holds this update back" });
  else if (m.waits) act = h("span.quiet", { title: "It goes in as soon as you close the game, because " + m.waits + "." }, m.next + " after the game");
  else if (m.next) act = button("go", "Update to " + m.next, () => call("update", { id: m.id }), { "data-key": "up " + m.id });
  else if (m.reload) act = h("span.done", { title: "It was updated while the game is open" }, "Type /reload");
  else if (m.restart) act = h("span.quiet", { title: "The game only looks for new files when it starts" }, "At the next start");
  else if (m.zip) act = h("span.quiet", null, "From a zip");
  else if (m.why) act = h("span.bad", null, "Couldn't check");
  else if (m.checked) act = h("span.done", null, "Up to date");
  else act = h("span.quiet", null, "Not checked yet");
  return h("li", null,
    h("div.row.mine", null, stamp(m.name, m.id),
      h("div.what", null, button("name", m.name, () => flip(m.id), { "aria-expanded": String(show), "data-key": "row " + m.id }), m.by && h("span.by", null, "by " + m.by), crowd(data.list.find(e => e.id === m.id)?.players),
        m.modules && h("div.about", null, h("strong", null, m.modules.length === 1 ? "Module: " : "Modules: "), m.modules.join(", ")), trouble(m.folders, m.id)),
      h("span.version", null, m.label),
      h("span.since", null, thumbs(aboutMine(m))),
      h("div.act", null, act, !now && removeButton(m.name, () => removal(m), "remove " + m.id))),
    show && h("div.more.mine", null,
      m.held && h("div.bad", null, "The safety check found something new in " + m.next + ", so it wasn't installed:", h("ul", null, m.held.map(w => h("li", null, w)))),
      m.waits && h("p", null, m.next + " is here already. It goes in as soon as you close the game, because " + m.waits + ", and the game only sees that when it starts."),
      m.reload && h("p", null, "It was updated while the game is open. Type /reload in the game to use the new version."),
      m.restart && h("p", null, "The game has it at its next start."),
      m.agreed && h("p.bad", null, "You installed it although the safety check found this: " + listOf(m.agreed) + "."),
      m.why && h("p.bad", null, "The last check for updates failed: " + m.why + "."),
      m.skip && h("p", null, "Without " + listOf(m.skip) + ". To get " + (m.skip.length === 1 ? "this part" : "these parts") + ", " + (m.zip ? "install the zip again." : "choose Install again.")),
      m.zip && h("p", null, "This came from a zip file, so EbonForge can't update it. For a newer version, download the new zip and drop it on this window."),
      m.leftOut && m.leftOut.length > 0 && h("p", null, "Left out, because the game doesn't need it: " + listOf(m.leftOut.slice(0, 6)) + (m.leftOut.length > 6 ? " and more" : "") + "."),
      m.safe && !m.agreed && h("p", null, m.held ? "The " + m.label + " that you have stays. The check found nothing suspicious in that one."
        : "The safety check found nothing suspicious" + (m.scanned ? ", and your antivirus had nothing against it." : ".")),
      m.can && h("p.quiet", null, "It's able to " + listOf(m.can) + "."),
      h("p.quiet", null, "Installed " + ago(m.when) + ". " + (m.folders.length === 1 ? "Folder: " + m.folders[0] : "Folders: " + m.folders.join(", "))),
      !m.zip && toggle("Update by itself", m.auto, on => call("set", { what: "auto", id: m.id, on }), "auto " + m.id),
      h("div.links", null,
        m.page && button("bare", "GitHub page", () => call("open", { what: "page", id: m.id }), { "data-key": "page " + m.id }),
        m.post && button("bare", "Discord post", () => call("open", { what: "post", id: m.id }), { "data-key": "post " + m.id }),
        !m.zip && !m.next && button("bare", "Install again", () => call("install", { id: m.id, on: !m.skip }), { "data-key": "again " + m.id }),
        m.older && button("bare", "Go back to the older version", () => call("restore", { id: m.id }), { "data-key": "older " + m.id }))));
}

const removeButton = (name, act, id) => button("bare.out", "Remove", act, { "data-key": id, "aria-label": "Remove " + name });

function rowFound(f) {
  const names = f.ids.map(id => data.list.find(e => e.id === id)).filter(Boolean);
  const o = data.others.find(o => same(o.folder, f.folder)), now = stage(f.ids[0]) || stage("own:" + f.folder);
  return h("li", null, h("div.row.known", null, stamp(names[0]?.name || f.folder, f.ids[0]),
    h("div.what", null, h("span.name", null, f.folder), names.length > 1 && h("div.about", null, "There are " + names.length + " versions of it. Pick the one you want under Get addons."),
      o?.kept && h("div.about", null, sentence(o.kept)), names.length === 1 && crowd(names[0].players), trouble(o ? o.folders : [f.folder])),
    h("span.version", null, f.version || "unknown"),
    h("div.act", null, now || !o?.kept && [names.length === 1
      ? button("calm", "Keep updated", () => call("install", { id: f.ids[0] }), { "data-key": "take " + f.folder })
      : button("calm", "Show them", () => { go("get"); search(f.folder); }, { "data-key": "take " + f.folder }),
      o && removeButton(f.folder, () => removal(o), "remove " + f.folder)])));
}

const sentence = text => text.charAt(0).toUpperCase() + text.slice(1) + (/[.!?]$/.test(text) ? "" : ".");

function rowOther(o) {
  const about = o.kept ? sentence(o.kept) : o.empty ? "There is no addon in this folder." : o.folders.length > 1 ? plural(o.folders.length, "folder") : "";
  return h("li", null, h("div.row.known.short", null, stamp(o.title),
    h("div.what", null, h("span.name", null, o.title), !same(o.title, o.folder) && h("span.by", null, o.folder), about && h("div.about", null, about), trouble(o.folders)),
    h("span.version", null, o.version),
    h("div.act", null, stage("own:" + o.folder) || !o.kept && removeButton(o.title, () => removal(o), "remove " + o.folder))));
}

// Get addons keeps its search field, only the list below gets drawn again

function drawGet(working, line) {
  const node = $("get");
  if (!node.firstChild) {
    put(node, h("div.top", null, h("h1", null, "Get addons"),
      h("select", { id: "order", "aria-label": "Sort the addons", onchange: e => { order = e.target.value; draw(); } },
        [["", "Standard order"], ["downloads", "Most downloads"], ["comments", "Most comments"], ["reactions", "Most reactions"], ["name", "Name"]].map(([value, text]) => h("option", { value }, text))),
      h("input", { id: "find", type: "search", placeholder: "Search by name, author or topic", "aria-label": "Search addons", oninput: () => draw() })),
      h("div.kinds", { id: "kinds" }), h("div", { id: "shelf" }));
  }
  if (changed("kinds", data.categories, data.posts.length, kind)) {
    const tab = (id, look, ...inside) => h("button" + look, { type: "button", "aria-pressed": String(kind === id), "data-key": "kind " + id, onclick: () => { kind = id; draw(); } }, inside);
    put($("kinds"), tab("all", "", "All"), data.categories.map(c => tab(c, "", c)), tab("discord", ".forum", icon("talk"), "Only on Discord", h("b", null, String(data.posts.length))));
  }
  const words = $("find").value.toLowerCase().split(/\s+/).filter(Boolean);
  if (changed("shelf", kind, words, order, data.list, data.posts, data.mine, working, line, data.live, [...opened])) put($("shelf"), shelf(words));
}

function search(text) {
  kind = "all";
  $("find").value = text;
  draw();
}

// numbers shows what others think of an addon: downloads from GitHub, comments and reactions from its Discord post.
const numbers = e => h("div.nums", null, [["downloads", "load", "downloads from GitHub"], ["comments", "talk", "comments in its Discord post"], ["reactions", "heart", "reactions to its Discord post"]].map(([key, shape, what]) =>
  e[key] > 0 ? h("span", { title: e[key].toLocaleString("en-US") + " " + what }, icon(shape), e[key].toLocaleString("en-US")) : h("span", null)));

// crowd shows how many players have an addon, online and offline. Only Moophisto's addons count that, inside the game.
function crowd(p) {
  if (!p) return null;
  const n = x => x.toLocaleString("en-US"), when = ago(p.when);
  return h("div.crowd", { title: when ? "The addon counts its players in the game. This is from the last time you played: " + when + ". All players so far are a good guess." : "The addon counts its players in the game. All players so far are a good guess." },
    when ? [h("b", null, n(p.online) + " online"), h("span", null, n(p.ever - p.online) + " offline")] : h("span", null, plural(p.ever, "player") + " so far"));
}

function sorted(list) {
  if (!order) return list;
  return [...list].sort((a, b) => order === "name" ? a.name.localeCompare(b.name) : (b[order] || 0) - (a[order] || 0));
}

function shelf(words) {
  const fits = (...texts) => { const all = texts.join(" ").toLowerCase(); return words.every(w => all.includes(w)); };
  const out = [], forum = kind === "discord", plain = kind === "all" && !words.length;
  const list = forum ? [] : data.list.filter(e => (kind === "all" || e.cat === kind) && fits(e.name, e.by, e.about, e.cat, e.folder, e.note || ""));
  const posts = plain || kind !== "all" && !forum ? [] : data.posts.filter(p => fits(p.name, p.by || "", p.note || ""));
  if (forum) {
    out.push(h("div.forum", null, h("h2", null, "Straight from the Ebonhold forum"),
      h("p", null, "These " + data.posts.length + " addons have no GitHub page, only a zip in their post on the Ebonhold Discord. It takes two more steps, and they get the same checks as all the others:"),
      h("ol", null, h("li", null, h("strong", null, "Open the post"), " and download the zip from it. You see who made it, and what others say about it."),
        h("li", null, h("strong", null, "Drop the zip"), " anywhere on this window, or ", button("bare", "choose it here", () => $("zips").click(), { "data-key": "forumzip" }), "."),
        h("li", null, h("strong", null, "EbonForge checks it"), " before anything reaches your game. It throws out programs, " + (data.antivirus ? "asks your antivirus, " : "") + "looks for known tricks, and tells you if it doesn't get along with your addons.")),
      h("p.quiet", null, "The only thing it can't do is update them by itself. When there's a new version, drop the new zip here.")));
  }
  if (list.length) out.push(h("ul.list", null, sorted(list).map(rowGet)));
  if (posts.length) out.push(!forum && h("h2.part", null, "Only on Discord"), h("ul.list", null, sorted(posts).map(rowPost)));
  if (!list.length && !posts.length) out.push(h("p.empty", null, "No addon fits this search. Try another word, or paste its GitHub link below."));
  if (plain && data.posts.length) {
    out.push(h("div.forum.slim", null, icon("talk"), h("p", null, h("strong", null, data.posts.length + " more addons are only on Discord."), " They go through the same checks."),
      button("calm", "Show them", () => { kind = "discord"; $("get").scrollTop = 0; draw(); }, { "data-key": "showforum" })));
  }
  if (data.counted) {
    out.push(h("p.about.counted", null, "Downloads are from GitHub and get counted again every day. Comments and reactions are from Discord, counted on " + new Date(data.counted + "T12:00").toLocaleDateString([], { month: "short", day: "numeric", year: "numeric" }) + "."
      + (data.list.some(e => e.players) ? " Players online and offline are only known for addons that count them in the game, as of the last time you played." : "")));
  }
  out.push(h("div.other", null, h("h2", null, "Not in the list?"),
    h("p.about", null, "Paste the link of any addon's GitHub page, or choose a zip file. Only do that if you trust where it comes from."),
    h("div.links", null,
      h("input", { type: "text", id: "link", placeholder: "https://github.com/author/addon", "aria-label": "Link to a GitHub project", "data-key": "link", onkeydown: e => { if (e.key === "Enter") addLink(); } }),
      button("calm", "Install from link", addLink, { "data-key": "addlink" }),
      button("calm", "Choose a zip", () => $("zips").click(), { "data-key": "zip" })),
    h("p.about", null, "Know one that belongs in the list? ", button("bare", "Suggest it on GitHub", () => call("open", { what: "suggest" }), { "data-key": "suggest" }))));
  if (!data.live) out.push(h("p.about", null, "The current list couldn't be loaded from GitHub, so this is the one from " + data.updated + "."));
  return out;
}

function rowPost(p) {
  return h("li", null, h("div.row.get", null, stamp(p.name),
    h("div.what", null, h("span.name", null, p.name), p.by && h("span.by", null, "by " + p.by), p.note && h("div.about", null, p.note)),
    numbers(p),
    h("div.act", null, thumbs({ name: p.name, post: p.post, tag: p.tag, who: p.by, key: p.post }), button("forum", "Open the post", () => call("open", { what: "post", id: p.post }), { "data-key": "post " + p.post, "aria-label": "Open the post of " + p.name }))));
}

function rowGet(e) {
  const show = opened.has("get " + e.id), now = stage(e.id);
  const act = now || (e.state === "mine" ? h("span.done", null, "Installed")
    : e.state === "part" ? h("span.done", { title: "It's a module of " + e.suite + ", and that's installed" }, "Included")
    : e.state === "found" ? button("calm", "Keep updated", () => call("install", { id: e.id }), { "data-key": "get " + e.id, "aria-label": "Keep " + e.name + " updated", title: "You already have this one" })
    : button("go", "Install", () => call("install", { id: e.id }), { "data-key": "get " + e.id, "aria-label": "Install " + e.name }));
  return h("li", null,
    h("div.row.get", null, stamp(e.name, e.id),
      h("div.what", null, button("name", e.name, () => flip("get " + e.id), { "aria-expanded": String(show), "data-key": "about " + e.id }), (e.parts || e.suite) && h("span.kind", null, e.parts ? "Suite" : "Standalone"), h("span.by", null, "by " + e.by), h("div.about", null, e.about),
        e.parts && h("div.about", null, h("strong", null, "Modules: "), e.parts.join(", ")), crowd(e.players)),
      numbers(e),
      h("div.act", null, act)),
    show && h("div.more", null,
      e.note && h("p", null, e.note),
      e.parts && h("p", null, "Everything in one download. If you have some of its modules as standalones, the suite takes their place by itself, and your settings stay."),
      e.suite && h("p", null, e.state === "part" ? "You have it as a module of " + e.suite + ", so there's nothing to install. It gets its updates there."
        : "The addon on its own. It's also a module of " + e.suite + ". If you install that one, this standalone goes by itself, and your settings stay."),
      e.wants && h("p", null, "Needs " + listOf(e.wants) + ", which comes along if you don't have it."),
      h("p.quiet", null, "Comes from github.com/" + e.page + (e.source === "branch" ? ", always the newest state of the project" : "")),
      h("div.links", null, button("bare", "GitHub page", () => call("open", { what: "page", id: e.id }), { "data-key": "gpage " + e.id }),
        e.post && button("bare", "Discord post", () => call("open", { what: "post", id: e.id }), { "data-key": "gpost " + e.id }),
        thumbs(aboutListed(e)))));
}

async function addLink() {
  const field = $("link"), link = field.value.trim();
  if (link && await call("link", { link })) field.value = "";
}

function pageLog() {
  const bare = { ok: "", note: "", bad: "bad" };
  return [h("div.top", null, h("h1", null, "Log"), data.log.length > 0 && button("calm", "Clear", () => call("log"))),
    data.log.length ? h("ul.lines", null, data.log.map(l => h("li", null, h("time", { datetime: l.when }, ago(l.when)), h("span" + (bare[l.kind] ? "." + bare[l.kind] : ""), null, l.text))))
      : h("p.empty", null, "Nothing has happened yet. Every install, update and problem gets a line here.")];
}

function pageSettings() {
  const one = (title, ...inside) => [h("dt", null, title), h("dd", null, inside)];
  return [h("h1", null, "Settings"), h("dl.settings", null,
    one("Game folder", h("div.path", null, data.game), h("div.links", null,
      button("calm", "Change", () => { choosing = true; place = null; draw(); }), button("calm", "Open the AddOns folder", () => call("open", { what: "folder" })))),
    one("Automatic updates", toggle("Keep addons up to date by itself", data.auto, on => call("set", { what: "auto", on }), "auto"),
      h("p.about", null, "At the start, every hour while this window is open, and before the game starts. While you play, updates go in when a /reload in the game is enough for them. The others wait until you close it. You can switch it off for a single addon under My addons.")),
    one("Play starts", data.programs.length ? h("select", { "aria-label": "Program that Play starts", onchange: e => call("set", { what: "play", value: e.target.value }) },
      data.programs.map(p => h("option", { value: p.file, selected: p.file === data.play, title: p.file }, p.name))) : h("div.path", null, "There is no program in your game folder."), linux() && ownCommand()),
    one("Safety check", h("p.path", null, "Every download gets checked before it reaches your game:"),
      h("ul.plain", null,
        h("li", null, "Programs and scripts are thrown out, also when they're dressed up as a picture or a sound."),
        h("li", null, data.antivirus ? "The antivirus on this computer looks at every file. If it says no, nothing is installed."
          : "An antivirus looks at every file when there is one that EbonForge can ask. Here there isn't: on Linux it knows ClamAV, and its service (clamd) has to run."),
        h("li", null, "The code is searched for known tricks: mail or gold to a fixed player, hidden code, code from other players, another login server.")),
      h("p.about", null, "If it finds something, you get a question, and an update like that never installs by itself. It's a basic check. It can't find everything.")),
    one("STFU", toggle("Silence the bosses of raids and of the Violet Hold", data.silence, on => call("silence", { on }), "silence"),
      h("p.about", null, "Short for Silence The File Update. Bosses lose their voices from the game's next start on. What they say still stands in the chat, and the sounds of their spells and blows stay."),
      h("p.about", null, "For that EbonForge puts silent sound files into the folder Data of your game. The game's own files stay as they are. If Ebonhold's launcher removes the silent ones, EbonForge puts them back before Play starts the game, and while this window is open. Without the tick it takes them out again.")),
    one("Fight logs", toggle("Save the fights of Moo's Meter to a file", data.logs, on => call("set", { what: "logs", on }), "logs"),
      h("p.about", null, "Moo's Meter in Bull Necessities by Moophisto writes down your own fights, each with your build. The game saves them when you log out or reload, and EbonForge then adds the new ones to a file, and to a table for a spreadsheet. " + (data.fights > 0 ? "So far: " + data.fights.toLocaleString("en-US") + (data.fights === 1 ? " fight. " : " fights. ") : "") + (data.share ? "" : "They stay on this computer.")),
      h("p.about", null, "Want to help with better builds? Make a file and send it to Moophisto on Discord: ibryguy. It has your class, talents, Echoes, gear, stats and fights in it, with the day but not the time, and no names of players. Somebody who knows your gear could recognize your character by it. That file is only sent by you."),
      h("div.links", null, button("calm", "Make a file to send", () => call("open", { what: "send" }), { "data-key": "send logs" }), button("calm", "Open their folder", () => call("open", { what: "logs" }), { "data-key": "open logs" }))),
    data.canShare && one("Share your fights", toggle("Share my fight logs with Moophisto, so that better builds can be worked out from them", data.share, on => call("share", { on }), "share"),
      h("p.about", null, (data.shareSaid ? "" : "Nothing is sent before you've said OK. ") + "While it's on, everything in the folder Fight logs is sent, now and after you play: " + SENT),
      data.sample && h("details", null, h("summary", null, "Show what's sent for one fight"), h("pre.sample", null, data.sample)),
      data.shared && button("calm.bad", "Delete what I have shared", () => call("forget", { on: true }), { "data-key": "forget", disabled: !!data.busy })),
    data.canShare && one("Errors in Moophisto's addons", toggle("Send them to Moophisto, so that they get fixed", data.errors, on => call("errors", { on }), "errors"),
      h("p.about", null, (data.errorsSaid ? "" : "Nothing is sent before you've said OK. ") + "While it's on, this is sent for each error: " + ERRORS + (data.errorsFound > 0 ? " Saved right now: " + data.errorsFound + "." : "")),
      data.errorSample && h("details", null, h("summary", null, "Show what's sent for one error"), h("pre.sample", null, data.errorSample)),
      data.shared && button("calm.bad", "Delete all that I have shared, fights and errors", () => call("forget", { on: true }), { "data-key": "forget errors", disabled: !!data.busy })),
    one("Older copies", h("p.path", null, "Before anything gets replaced or removed, EbonForge keeps a copy. The last two of each addon stay."), button("calm", "Open their folder", () => call("open", { what: "backups" }))),
    one("About", h("p.path", null, "EbonForge " + data.version + ". A fan project by Moophisto. It isn't connected to Project Ebonhold, Blizzard or CurseForge."),
      h("p.about", null, "The addons belong to their authors and come straight from their GitHub pages."),
      h("p.about", null, (data.downloads > 0 ? "EbonForge was downloaded " + (data.downloads === 1 ? "once" : data.downloads.toLocaleString("en-US") + " times") + ". " : "") + (data.share || data.errors ? "It only sends " + (data.share && data.errors ? "the fight logs and the errors" : data.share ? "the fight logs" : "the errors") + " that you share, and nothing else about you." : "It never sends anything about you, so nobody can see who has it open.")),
      h("div.links", null, button("bare", "EbonForge on GitHub", () => call("open", { what: "project" })))),
    data.menu && one("App menu", toggle("Show EbonForge in the app menu", data.menu === "yes", on => call("menu", { on }), "menu"),
      h("p.about", null, "With a picture, and with a second entry that updates your addons and starts the game.")),
    data.older.length > 0 && one(data.older.length === 1 ? "Older EbonForge" : "Older copies of EbonForge", h("p.path", null, "You only need the newest one, and that's this one. Your addons, settings and saved copies stay when you remove an older one."),
      h("ul.plain", null, data.older.map(o => h("li", null, nameOf(o) + whereOf(o) + " ", button("bare", "Remove", () => call("older", { on: true, parts: [o.path] }), { "data-key": "older " + o.path, "aria-label": "Remove " + nameOf(o) + whereOf(o), disabled: !!data.busy }))))),
    one("Uninstall", h("p.path", null, "Deletes EbonForge with its settings, saved copies and fight logs. Your game stays, and so do your addons, unless you say otherwise. The silent files of STFU go."),
      button("calm.bad", "Uninstall EbonForge", uninstall, { "data-key": "uninstall" })))];
}

const linux = () => data.system === "linux";

// Lutris, Steam, Bottles, Heroic and Wine are found by themselves. Whoever starts the game in another way types it here.
function ownCommand() {
  const field = h("input", { type: "text", id: "command", value: data.command || "", placeholder: "lutris lutris:rungame/ebonhold", "aria-label": "Your own command", "data-key": "command",
    onkeydown: e => { if (e.key === "Enter") save(); } });
  const save = () => call("set", { what: "command", value: field.value }).then(ok => ok && say(field.value.trim() ? "Play starts it with that from now on." : "Your own command is gone."));
  return [h("p.about", null, "It knows games in Lutris, Steam, Bottles and Heroic, and can start them with Wine. Do you start it in another way? Type the command:"), h("div.links", null, field, button("calm", "Save", save, { "data-key": "savecommand" }))];
}

function toggle(text, on, act, name) {
  return h("label.toggle", null, h("input", { type: "checkbox", role: "switch", checked: on, "data-key": name, onchange: e => act(e.target.checked) }), h("span", null, text));
}

// feedback: a ready text for the addon's post on Discord. EbonForge can't write there itself, so a person sends it.

// what the form has to know about an addon
function aboutListed(e, m = data.mine.find(m => m.id === e.id)) {
  return { name: e.name, version: m && m.label, post: e.post && e.id, page: e.id, tag: e.tag, who: e.poster || e.by, folders: m ? m.folders : [], key: "get " + e.id };
}

function aboutMine(m) {
  const e = data.list.find(e => e.id === m.id) || m.zip && data.list.find(e => m.folders.some(f => same(f, e.folder)));
  if (e) return { ...aboutListed(e, m), key: m.id };
  const short = t => t.toLowerCase().replace(/[^a-z0-9]/g, "");
  const p = data.posts.find(p => [m.name, ...m.folders].some(n => short(n) === short(p.name))); // it came from a zip in the forum
  return { name: m.name, version: m.label, post: p && p.post, page: m.page && m.id, tag: p && p.tag, who: p && p.by, folders: m.folders, key: m.id };
}

function thumbs(a) {
  if (!a.post && !a.page) return null;
  const one = (kind, shape, turned, text) => h("button.thumb", { type: "button", title: text, "aria-label": text + ": " + a.name, "data-key": kind + " " + a.key, onclick: () => feedback(a, kind) }, icon(shape, turned));
  return h("span.thumbs", null, one("up", "thumb", false, "Works great"), one("down", "thumb", true, "Doesn't work for me"), one("bug", "bug", false, "Report a bug"));
}

const longest = 2000; // what Discord allows in a message
const fence = "`".repeat(3);

function feedback(a, kind) {
  const what = "**" + a.name + (a.version ? " " + a.version : "") + "**", forum = !!a.post;
  const area = (label, hint, rows) => { const t = h("textarea", { rows, placeholder: hint, "aria-label": label, oninput: write }); return [h("label.field", null, h("span", null, label), t), t]; };
  const tick = (text, on) => { const c = h("input", { type: "checkbox", checked: on, onchange: write }); return [h("label.tick", null, c, h("span", null, text)), c]; };
  const ours = f => (a.folders || []).some(x => same(x, f));
  const near = [...new Set(data.clashes.filter(c => c.folders.length > 1 && c.folders.some(ours)).flatMap(c => c.names.filter((_, i) => !ours(c.folders[i]))))];
  const others = [...data.mine.map(m => m.name), ...data.others.map(o => o.title)].filter(n => n !== a.name);
  const [first, main] = kind === "up" ? area("What do you like about it? You can leave this empty.", "", 3) : kind === "down" ? area("What's wrong with it?", "", 3)
    : area("What happens?", "For example: my bags don't open at the bank", 3);
  const [second, before] = area("What did you do right before?", "", 2), [third, error] = area("Is there an error message? Paste it here.", "To see them in the game, type /console scriptErrors 1", 3);
  const [fourth, clash] = tick("Say that " + listOf(near) + " could get in its way", true), [fifth, all] = tick("Add a list of my other addons", false);
  const text = h("textarea", { rows: 6, readonly: true, hidden: true, "aria-label": "The text to copy" }), look = h("div.message", null), count = h("p.bad", null);

  function compose() {
    const said = main.value.trim(), tag = a.tag && forum ? "<@" + a.tag + "> " : "";
    if (kind === "up") return tag + "👍 " + what + " works great for me." + (said ? " " + said : "");
    if (kind === "down") return tag + "👎 " + what + " doesn't work for me." + (said ? " " + said : "");
    const lines = [tag + "🐞 Bug in " + what, "**What happens:** " + said];
    if (before.value.trim()) lines.push("**What I did before:** " + before.value.trim());
    if (near.length && clash.checked) lines.push("**Could get in its way:** " + listOf(near));
    if (all.checked) lines.push("**My other addons:** " + (others.join(", ").length > 500 ? others.join(", ").slice(0, 500) + "..." : others.join(", ")));
    lines.push("-# Written with EbonForge " + data.version);
    const wrong = error.value.trim().replaceAll(fence, "'''"), frame = t => "**Error:**\n" + fence + "\n" + t + "\n" + fence;
    const room = longest - lines.join("\n").length - frame("...").length - 1;
    if (wrong && room > 40) lines.splice(-1, 0, frame(wrong.length > room ? wrong.slice(0, room) + "..." : wrong));
    return lines.join("\n");
  }
  function write() {
    text.value = compose();
    look.replaceChildren(...looks(text.value, a.who));
    count.textContent = text.value.length > longest ? "That's " + (text.value.length - longest) + " characters more than Discord allows." : "";
  }
  const title = { up: a.name + " works great", down: a.name + " doesn't work for you", bug: "Report a bug in " + a.name }[kind];
  const end = [h("div.field", null, h("span", null, "Your message"), look, text), count,
    h("p.quiet", null, forum ? "EbonForge copies it and opens the addon's post on Discord. Paste it there with Ctrl+V and send it." + (a.tag ? " " + (a.who || "Whoever made the post") + " gets tagged." : "")
      : "EbonForge copies it and opens its GitHub page. Start a new issue there and paste it with Ctrl+V.")];
  ask(title, kind === "bug" ? h("div.halves", null, h("div", null, first, second, third, near.length > 0 && fourth, others.length > 0 && fifth), h("div", null, end)) : [first, end], forum ? "Copy and open the post" : "Copy and open GitHub", async () => {
    if (kind !== "up" && !main.value.trim()) { main.focus(); return say(kind === "bug" ? "Say what happens first." : "Say what's wrong first."); }
    if (text.value.length > longest) return say("The text is too long for Discord. Shorten it a little.");
    if (!await copy(text)) return say("The text couldn't be copied. Select it and press Ctrl+C.");
    text.hidden = true;
    shut();
    if (await call("open", { what: forum ? "post" : "issues", id: forum ? a.post : a.page })) say("Copied. Paste it with Ctrl+V and send it.", true);
  });
  write();
  main.focus({ preventScroll: true });
  $("dialog").scrollTop = 0;
}

// looks shows a text the way Discord will: with the name instead of the number, bold words, and the error in a box.
function looks(text, who) {
  return text.split(fence).flatMap((part, i) => i % 2 ? h("pre", null, part.trim()) : part.trim().split("\n").filter(Boolean).map(line => {
    const small = line.startsWith("-# "), bits = line.slice(small ? 3 : 0).split(/(<@\d+>|\*\*.+?\*\*)/);
    return h(small ? "small" : "p", null, bits.map(b => /^<@\d+>$/.test(b) ? h("span.tagged", null, "@" + (who || "whoever made the post")) : /^\*\*.+\*\*$/.test(b) ? h("strong", null, b.slice(2, -2)) : b));
  }));
}

async function copy(field) {
  try {
    await navigator.clipboard.writeText(field.value);
    return true;
  } catch {
    field.hidden = false;
    field.select();
    return document.execCommand("copy");
  }
}

// older copies of EbonForge itself, that this one has taken the place of

const nameOf = o => o.version ? "EbonForge " + o.version : "an older EbonForge";
const whereOf = o => /[\\/]ebonforge(\.exe)?$/i.test(o.path) ? " in " + o.path.replace(/[\\/][^\\/]*$/, "") : ": " + o.path;
let olderAsked = false; // once for each start

function drawOlder() {
  const list = data.older.filter(o => o.asks);
  if (olderAsked || !list.length || !data.accepted || !data.game || choosing || data.plan || data.busy || $("dialog").open) return;
  olderAsked = true;
  const one = list.length === 1, boxes = list.map(o => h("input", { type: "checkbox", checked: !!o.version }));
  const paths = () => list.filter((o, i) => one || boxes[i].checked).map(o => o.path);
  ask(one ? "Remove the older EbonForge?" : "Remove the older copies of EbonForge?", [
    h("p", null, one ? nameOf(list[0]).replace(/^an/, "An") + " is still on this computer. You only need this one, " + data.version + "." : "These are still on this computer. You only need this one, " + data.version + "."),
    one ? h("div.path", null, list[0].path) : list.map((o, i) => h("label.tick", null, boxes[i], h("span", null, nameOf(o) + whereOf(o)))),
    h("p", null, "Your addons, your settings and the saved copies stay. " + (linux() ? "If the app menu" : "If a shortcut") + " leads to an old one, it starts this one after that.")],
    "Remove", () => { const parts = paths(); shut(); if (parts.length) call("older", { on: true, parts }); const rest = list.map(o => o.path).filter(p => !parts.includes(p)); if (rest.length) call("older", { on: false, parts: rest }); },
    () => call("older", { on: false, parts: list.map(o => o.path) }), false, one ? "Keep it" : "Keep them");
}

// uninstalling

function uninstall() {
  const mine = data.mine.length, box = h("input", { type: "checkbox" });
  ask("Uninstall EbonForge?", [
    h("p", null, "This deletes " + (linux() ? "EbonForge" : "EbonForge.exe") + ", its settings, and the copies it saved of older addons and of your fights. " + (data.shared ? "If you want to delete what you have shared, do that first under Settings. Afterwards nobody can tell which ones were yours. " : "") + "Your game and your settings in it stay."),
    data.removed.length > 0 && h("p.bad", null, "What you removed can't be put back after this: " + listOf(data.removed.slice(0, 6).map(r => r.name)) + (data.removed.length > 6 ? " and more" : "") + "."),
    mine > 0 && h("label.tick", null, box, h("span", null, "Also remove the " + (mine === 1 ? "addon" : mine + " addons") + " that EbonForge keeps up to date"))],
    "Uninstall", () => { shut(); call("uninstall", { on: box.checked }); }, null, true);
}

// the first start

function warning() {
  return h("div.step", null,
    h("img", { src: "mark.svg", alt: "", width: 72, height: 72 }),
    h("h1", null, "Read this before you install anything"),
    h("p", null, "EbonForge downloads addons that other players made and put on GitHub. Nobody can promise that all of them are safe."),
    h("ul", null,
      h("li", null, "A download can contain malicious software. An addon can also do harm inside the game, for example mail your gold to somebody."),
      h("li", null, "EbonForge throws out programs" + (data.antivirus ? ", asks your antivirus about every file" : "") + " and searches the code for known tricks. That's a basic check, and it can't find everything."),
      h("li", null, "Updates come straight from the author. If somebody gets into an author's account, the next update can be a bad one. You can switch updates off for each addon."),
      h("li", null, "No addon needs your password or a program that you have to start. If one asks for that, delete it.")),
    h("p", null, "You install addons at your own risk."),
    button("go", "I understand the risk", () => call("accept"), { "data-key": "accept" }));
}

function chooseGame() {
  const pick = path => call("game", { path }).then(ok => { if (ok) { choosing = false; place = null; draw(); } });
  const look = path => call("browse", { path }).then(found => { if (found) { place = found; draw(); } });
  const out = [h("h1", null, "Where is your game?"), h("p", null, "EbonForge needs the folder with Wow.exe in it. It only changes Interface/AddOns in there, unless you switch on STFU in the Settings." + (linux() ? " With Lutris, Steam or Wine it's often inside of a folder called drive_c." : ""))];
  if (data.guesses && data.guesses.length && !choosing) {
    out.push(h("ul.folders", null, data.guesses.map(g => h("li", null, h("button", { type: "button", onclick: () => pick(g) }, h("span.hot", null, "Use this one"), g)))));
  }
  const typed = h("input", { type: "text", id: "typed", placeholder: linux() ? "/home/you/Games/ebonhold" : "C:\\Games\\Ebonhold", "aria-label": "Path of the game folder", "data-key": "typed", onkeydown: e => { if (e.key === "Enter") pick(typed.value); } });
  if (!place) {
    out.push(h("p", null, data.guesses && data.guesses.length && !choosing ? "Not one of these? Paste the folder's path or look for it." : "Paste the folder's path or look for it."),
      h("div.links", null, typed, button("go", "Use this folder", () => pick(typed.value)), button("calm", "Look for it", () => look(""), { "data-key": "browse" })));
  } else {
    out.push(h("p.path", null, place.path || "This computer"),
      h("ul.folders.tall", null,
        place.path && h("li", null, h("button", { type: "button", onclick: () => look(place.up) }, "Back")),
        place.folders.map(f => h("li", null, h("button", { type: "button", onclick: () => f.game ? pick(f.path) : look(f.path) }, f.game && h("span.hot", null, "Use this one"), f.name))),
        !place.folders.length && h("li.empty", null, "There are no folders in here.")),
      h("div.links", null, place.game && button("go", "Use this folder", () => pick(place.path)), button("calm", "Paste a path instead", () => { place = null; draw(); })));
  }
  if (choosing) out.push(button("bare", "Keep " + data.game, () => { choosing = false; place = null; draw(); }));
  return h("div.step", null, out);
}

// questions

let asked = null;  // the plan that the dialog is about
let answered = ""; // the last one that got an answer; the program may still be sending it for a moment

function ask(title, inside, yes, act, no, careful, leave) {
  const box = $("dialog");
  put(box, h("div.ask", null, h("h2", { id: "title" }, title), inside,
    h("div.buttons", null, button(careful ? "go" : "calm", leave || "Cancel", () => box.close(), { autofocus: !!careful }), button(careful ? "calm.bad" : "go", yes, () => { act(); }, { autofocus: !careful }))));
  box.setAttribute("aria-labelledby", "title");
  box.onclose = () => { box.onclose = null; if (no) no(); };
  if (!box.open) box.showModal();
}

function shut() {
  $("dialog").onclose = null;
  if ($("dialog").open) $("dialog").close();
}

function drawQuestion() {
  const p = data.plan;
  if (!p) {
    if (asked) { asked = null; shut(); }
    return;
  }
  if (asked === p.key || answered === p.key) return;
  asked = p.key;
  const several = p.parts.length > 1, over = p.parts.filter(x => x.replaces);
  const bad = p.parts.flatMap(x => (x.bad || []).map(f => ({ ...f, part: x.name })));
  const inside = [];
  if (bad.length) {
    inside.push(h("div.alert", null, h("p", null, bad.length === 1 ? "The safety check found something suspicious:" : "The safety check found " + bad.length + " suspicious things:"),
      h("ul", null, bad.slice(0, 12).map(f => h("li", null, f.what.charAt(0).toUpperCase() + f.what.slice(1) + ". ", h("small", null, (several ? f.part + "/" : "") + f.file + (f.line ? ", line " + f.line : "")))),
        bad.length > 12 && h("li", null, "and " + (bad.length - 12) + " more")),
      h("p", null, "There can be a harmless reason, but bad addons work like this. If you don't know the author well, cancel and ask on Discord.")));
  }
  if (!p.listed && p.repo) inside.push(h("p", null, "This isn't in EbonForge's list, so not even the author's name was looked at. It comes from github.com/" + p.repo + ". Only go on if you trust it."));
  if (!p.listed && !p.repo) inside.push(h("p", null, "This is a zip file from your computer. Only go on if you trust where it came from."));
  if (p.leftOut && p.leftOut.length) inside.push(h("p.bad", null, "These files don't belong into an addon and stay out: " + listOf(p.leftOut.slice(0, 8)) + (p.leftOut.length > 8 ? " and more" : "") + "."));
  const clashes = p.clashes || [], broken = clashes.some(c => c.bad), fresh = f => p.parts.some(x => same(x.name, f));
  const about = c => { const them = c.names.filter((_, i) => !fresh(c.folders[i])); return listOf(them.length ? them : c.names); };
  if (clashes.length) {
    inside.push(h("div" + (broken ? ".alert" : ".heed"), null, h("p", null, broken ? "It won't work with what is in your game now:" : "It could get in the way of something in your game:"),
      h("ul", null, clashes.slice(0, 8).map(c => h("li", null, h("strong", null, about(c)), ": ", c.text, c.need && data.list.some(e => same(e.folder, c.need)) && " You can install that under Get addons.")),
        clashes.length > 8 && h("li", null, "and " + (clashes.length - 8) + " more")),
      h("p", null, !broken ? "You find this under Compatibility later on." : clashes.some(c => c.bad && c.folders.length > 1) && "You can install it and remove the other one afterwards, under Compatibility.")));
  }
  if (several) inside.push(h("p", null, "It has " + p.parts.length + " parts. Untick what you don't want."));
  else if (over.length && over[0].newer) inside.push(h("p", null, "You have version " + over[0].newer + ", and the author's GitHub page only has " + p.label + ". If you go on, the older one takes the place of yours. Your copy gets saved, and your settings in the game stay."));
  else if (over.length) inside.push(h("p", null, over[0].replaces === "yours" ? "You already have it. The copy you have gets saved and the author's version " + p.label + " takes its place. Your settings in the game stay."
    : "It takes the place of " + over[0].replaces + ", which uses the same folder."));
  const boxes = p.parts.map(x => h("input", { type: "checkbox", checked: !x.skipped, value: x.name }));
  if (several) {
    inside.push(h("ul.parts", null, p.parts.map((x, i) => h("li", null, h("label", null, boxes[i], h("span", null, x.title === x.name ? x.name : x.title + " (" + x.name + ")"),
      (x.replaces || x.notes) && h("small", null, x.newer ? "Replaces your copy, although you have a newer version (" + x.newer + "). Yours gets saved first." : x.module && x.replaces ? "A module. It takes the place of the standalone that you have." : x.replaces === "yours" ? "Replaces your copy, which gets saved first." : x.replaces ? "Takes the place of " + x.replaces + "." : x.notes))))));
  }
  const answer = parts => { asked = null; answered = p.key; shut(); call("answer", { key: p.key, parts }); };
  const can = [...new Set(p.parts.flatMap(x => x.can || []))];
  if (can.length) inside.push(h("p.quiet", null, "It's able to " + listOf(can) + "."));
  ask("Install " + p.name + " " + p.label + "?", inside, bad.length || broken ? "Install it anyway" : "Install", () => {
    const parts = boxes.filter(b => b.checked).map(b => b.value);
    if (parts.length) answer(parts); else say("Tick at least one part.");
  }, () => answer([]), bad.length > 0 || broken);
}

function takeOver(list) {
  ask("Keep these " + list.length + " addons updated?", [h("p", null, "EbonForge downloads the authors' current versions and puts them in the place of yours. Each copy you have now gets saved first. Your settings in the game stay."),
    h("p.quiet", null, listOf(list.map(f => f.folder)) + ".")], "Keep them updated", () => { shut(); for (const f of list) call("install", { id: f.ids[0], on: true }); });
}

// removal asks before something leaves the game: an addon that EbonForge looks after, or another one. With part it's only
// about that folder of it, which goes by that name.
function removal(one, part, name) {
  const mine = !!one.id, title = one.name || one.title;
  const main = one.folder || mainFolder(one.folders, one.id);
  if (part && same(part, main)) part = null; // that's the addon itself
  const folders = part ? [part] : one.folders, several = folders.length > 1;
  const boxes = folders.map(f => h("input", { type: "checkbox", checked: true, value: f }));
  ask("Remove " + (part ? name : title) + "?", [
    h("p", null, several ? "It has " + folders.length + " folders. Untick what you want to keep. The others leave your AddOns folder."
      : part ? "It's a part of " + title + ". The rest stays" + (mine ? ", and updates leave this part out from now on." : ".") : "Its folder leaves your AddOns folder."),
    several && h("ul.parts", null, boxes.map(b => h("li", null, h("label", null, b, h("span", null, b.value))))),
    h("p", null, "A copy gets saved, so you can put it back. Your settings in the game stay."),
    !part && one.modules && h("p.quiet", null, "Its modules go, too. If you want to keep " + (one.modules.length === 1 ? "it" : "one of them") + ", untick it, or install the standalone afterwards under Get addons."), missed(folders),
    data.running && h("p.quiet", null, "The game is open. It notices the change when you start it the next time.")],
    "Remove", () => {
      const parts = boxes.filter(b => b.checked).map(b => b.value);
      if (!parts.length) return say("Tick at least one folder.");
      shut();
      if (mine) call("remove", { id: one.id, parts }); else call("takeout", { id: one.folder, parts });
    });
}

// missed warns when other addons can't do without these folders.
function missed(folders) {
  const mine = f => folders.some(x => same(x, f));
  const names = [...new Set(folders.flatMap(f => data.needed?.[f.toLowerCase()] || []).filter(f => !mine(f)).map(f => owner(f)?.name || f))];
  return names.length > 0 && h("p.bad", null, listOf(names) + (names.length === 1 ? " needs it and won't load" : " need it and won't load") + " without it.");
}

// zips from Discord

async function takeZips(files) {
  const zips = [...files].filter(f => /\.zip$/i.test(f.name));
  if (!zips.length) return say("That isn't a zip file. EbonForge can only install addons from a zip.");
  for (const f of zips) await call("zip?name=" + encodeURIComponent(f.name), f);
}

let drags = 0;
const withFiles = e => e.dataTransfer && [...e.dataTransfer.types].includes("Files") && data && data.game;
addEventListener("dragenter", e => { if (withFiles(e)) { drags++; $("drop").hidden = false; } });
addEventListener("dragleave", e => { if (withFiles(e) && --drags <= 0) { drags = 0; $("drop").hidden = true; } });
addEventListener("dragover", e => e.preventDefault());
addEventListener("drop", e => {
  e.preventDefault();
  drags = 0;
  $("drop").hidden = true;
  if (withFiles(e)) takeZips(e.dataTransfer.files);
});

for (const b of document.querySelectorAll("#rail button[data-page]")) b.addEventListener("click", () => go(b.dataset.page));
$("light").onclick = () => go("settings");
$("play").addEventListener("click", () => call("play"));
$("stop").addEventListener("click", () => call("stop"));
$("zips").addEventListener("change", e => { takeZips(e.target.files); e.target.value = ""; });
$("message").addEventListener("click", () => { $("message").hidden = true; });
addEventListener("pagehide", () => navigator.sendBeacon("/api/bye", key));
setInterval(() => { if (data && !$("shell").hidden) draw(); }, 30000); // "5 minutes ago" gets older

if (key) follow(); else over("Start EbonForge with its program", "This page only works in the window that EbonForge opens itself.");
