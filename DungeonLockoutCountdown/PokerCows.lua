-- The cows at the poker table. Each of them only knows its own two cards and what lies open on the table, like everybody else, and tries out in its head how often that wins. What it makes of that is a
-- matter of its temper. And then there are the wild cards. One or a few of them sit at every table, and they don't think much, or not at all.

local _, BN = ...

local Cards, Poker = BN.Cards, BN.Poker
local floor, max, min, random = math.floor, math.max, math.min, math.random
local byte = string.byte

local TRIES = 140                       -- so many ends of the hand does a cow play through

-- look: what they wear, see Wardrobe.lua. brave: how much worse than it should be a hand can be that it still pays for. wild: how often it raises with a good one. liar: how often it bets with nothing.
-- says: what they talk at the table. raise, allin, call, fold, check, win and loss, and talks is how often.
Poker.COWS = {
  { name = "Mooberta", moo = 10, brave = 0.02, wild = 0.45, liar = 0.05, look = { race = "Tauren", skin = 3, hat = "Straw hat", top = "Dungarees", hand = "Flower" }, talks = 0.12,
    says = { raise = { "Mama raised me. Now I raise you." }, fold = { "Not with these, dear." }, win = { "Oh my, all for me?" }, loss = { "Easy come, easy go." } } },
  { name = "Hoofington", moo = 15, brave = 0, wild = 0.65, liar = 0.1, look = { race = "Tauren", skin = 6, hat = "Top hat", face = "Monocle", top = "Tuxedo", legs = "Suit trousers" }, talks = 0.12,
    says = { raise = { "I've read a book about this." }, call = { "The odds are acceptable." }, fold = { "Statistically unwise." }, loss = { "Highly improbable." } } },
  { name = "Bullbeard", moo = 13, brave = 0.06, wild = 0.8, liar = 0.2, look = { race = "Tauren", skin = 4, hat = "Pirate hat", face = "Eye patch", top = "Sailor shirt", legs = "Striped trousers", hand = "Sword" }, talks = 0.15,
    says = { raise = { "Arr! More on the pile!" }, allin = { "All hands on deck!" }, fold = { "Abandon ship!" }, win = { "Plunder!" }, loss = { "Mutiny!" } } },
  { name = "Milkshake", moo = 11, brave = 0.1, wild = 0.3, liar = 0.06, look = { race = "Tauren", skin = 5, hat = "Flowers", top = "Winter sweater", legs = "Cow slippers", hand = "Milk bottle" }, talks = 0.12,
    says = { call = { "I like the pictures on them.", "Is it my turn again?" }, win = { "Did I do that?" }, loss = { "Moo." } } },
}

-- The wild cards. plays(game, seat, tilt) returns what they do, or nil when they play like the others this time. tilt: they've just lost a lot, and that makes it worse.
Poker.WILD = {
  -- goes all in without a look at her cards
  { name = "Mad Maddie", moo = 14, brave = 0.08, wild = 0.7, liar = 0.25, talks = 0.7,
    look = { race = "Tauren", skin = 7, hat = "Propeller cap", face = "Star glasses", neck = "Spiked collar", top = "Fur and straps", legs = "Kilt", back = "Rocket", aura = "Flames" },
    says = { allin = { "I didn't even look!", "ALL IN, baby!", "Cards? What cards?", "Hold my milk!" }, raise = { "More! MORE!", "Too quiet in here." }, call = { "Show me something!" }, fold = { "Boring.", "I'm saving my rage." },
      win = { "The voices were right!", "HAHAHA!" }, loss = { "Worth it!", "Again! Again!" } },
    plays = function(game, seat, tilt, high)
      if seat.madAt ~= game.hand then
        seat.madAt, seat.mad = game.hand, random() < (tilt and 0.6 or 0.25)
      end

      if seat.mad then
        return high and "r" or "c", high
      end
    end },
  -- has had one too many, and loses track of the game
  { name = "Moojito", moo = 4, brave = 0.12, wild = 0.4, liar = 0.2, talks = 0.6,
    look = { race = "Tauren", skin = 2, hat = "Party hat", face = "Clown nose", neck = "Flower garland", top = "Hawaiian shirt", legs = "Shorts", hand = "Mug of ale", aura = "Little stars" },
    says = { allin = { "All of it? Sure. *hic*" }, raise = { "I raise you a goat. *hic*", "Is this the bar?" }, call = { "*hic*", "Are those hearts or bees?", "Which game is this?" }, check = { "Whose turn is it?", "*hic*" },
      fold = { "Wait, was that free?", "The table is spinning." }, win = { "Did I win a drink?" }, loss = { "That was my rent.", "*hic*" } },
    plays = function(game, seat, tilt, high, low)
      if random() < (tilt and 0.7 or 0.45) then
        local dice = random()

        if dice < 0.48 or not low then
          return dice < 0.9 and "c" or "f"
        elseif dice < 0.72 then
          return "r", low
        elseif dice < 0.86 then
          return "r", min(high, max(low, game.top + game.blind * random(3, 24)))
        end

        -- also when it would have cost nothing
        return "f"
      end
    end },
  -- takes every raise as an insult
  { name = "Count Brisket", moo = 9, brave = 0.12, wild = 0.6, liar = 0.12, talks = 0.7,
    look = { race = "Tauren", skin = 6, hat = "Crown", face = "Monocle", neck = "Medal", top = "Waistcoat", legs = "Suit trousers", back = "King's cape" },
    says = { allin = { "You leave me no choice, sir!" }, raise = { "How DARE you.", "Nobody raises me!", "Know your place." }, call = { "Pocket change.", "Naturally." }, check = { "Proceed." }, fold = { "Beneath me." },
      win = { "As expected of a Brisket." }, loss = { "This table is rigged!", "I demand a recount!" } },
    plays = function(game, seat, tilt, high, low)
      local call = game.top - seat.bet

      if call > 0 and game.top > game.blind then
        if low and random() < (tilt and 0.8 or 0.55) then
          return "r", min(high, max(low, game.top * (2 + random())))
        elseif call < seat.chips * 0.5 then
          return "c"
        end
      end
    end },
  -- a murloc. Nobody knows what it wants, and it bets a lot of it
  { name = "Mrrgl", moo = 12, brave = 0.08, wild = 0.8, liar = 0.3, talks = 0.7, own = true,
    look = { race = "Murloc", skin = 2, hat = "Pot", neck = "Gold chain", top = "Barrel", hand = "Rubber chicken" },
    says = { allin = { "MRGLGLGLGL!!!" }, raise = { "Mrglglgl!", "Aaaaughl!" }, call = { "Mrgl.", "Mrgl?" }, check = { "Mrgl..." }, fold = { "Grlbl." }, win = { "MRGLGLGL! GLGL!" }, loss = { "Mrrrrgl..." } },
    plays = function(game, _, tilt, high, low)
      -- when nobody else wants to, it does, and always too much
      if low and game.top <= game.blind and random() < (tilt and 0.65 or 0.35) then
        return "r", min(high, max(low, game.top + (game:Pot() + game.blind) * (1.5 + 2.5 * random())))
      end
    end },
  -- asks a die
  { name = "Fizzle", moo = 6, brave = 0.05, wild = 0.5, liar = 0.1, talks = 0.7,
    look = { race = "Goblin", skin = 3, hat = "Top hat", face = "Goggles", neck = "Gold chain", top = "Waistcoat", legs = "Striped trousers", hand = "Stack of chips", aura = "Sparkles" },
    says = { allin = { "The die says six. ALL IN!" }, raise = { "It's a five. I raise!", "The die has spoken." }, call = { "A three. I stay.", "Never doubt the die." }, check = { "A two. Next." }, fold = { "A one. Ugh." }, win = { "I love this die!" },
      loss = { "Stupid die.", "I need a new die." } },
    plays = function(game, seat, tilt, high, low)
      local die = random(6)

      if die == 1 then
        return game.top > seat.bet and "f" or "c"
      elseif die == 5 and low then
        return "r", min(high, max(low, game.top + game:Pot()))
      elseif die == 6 and high and random(tilt and 1 or 3) == 1 then
        return "r", high
      end

      return "c"
    end },
  -- never folds. What could happen to him?
  { name = "Bony Tony", moo = 16, brave = 0.3, wild = 0.35, liar = 0.05, talks = 0.6,
    look = { race = "Skeleton", skin = 1, hat = "Cowboy hat", neck = "Bow tie", top = "Tuxedo", hand = "Fan of cards" },
    says = { allin = { "What could happen? I'm dead." }, raise = { "I feel it in my bones." }, call = { "I never fold.", "No guts, no glory.", "Nobody scares me." }, check = { "I have time." }, win = { "Rattle me bones!" },
      loss = { "Killed again.", "It hurts. No, it doesn't." } },
    plays = function(game, _, _, high, low)
      if low and random() < 0.1 then
        return "r", min(high, max(low, game.top + game:Pot() * (0.5 + random())))
      end

      return "c"
    end },
}

local by = {}

for index, list in ipairs({ Poker.COWS, Poker.WILD }) do
  for _, cow in ipairs(list) do
    by[cow.name] = cow
    cow.mad = index == 2
    cow.letters = BN.Wardrobe.Write(BN.Wardrobe.Named(cow.look))
  end
end

function Poker.Cow(name)
  return by[name]
end

-- rounded to halves of a blind, so that nobody bets 137
local function Even(game, amount)
  local unit = max(1, floor(game.blind / 2))

  return max(unit, floor(amount / unit + 0.5) * unit)
end

-- how many of the others have paid all of it already
local function Paid(game, index)
  local count = 0

  for other, seat in pairs(game.seats) do
    if other ~= index and Poker.In(seat) and (seat.bet >= game.top or seat.chips == 0) then
      count = count + 1
    end
  end

  return count
end

-- What a cow can win: from each of the others only as much as it puts in itself
local function Prize(game, seat, call)
  local sum = game.pot

  for _, other in pairs(game.seats) do
    sum = sum + min(other.bet or 0, seat.bet + call)
  end

  return sum
end

-- How much one believes a very big bet, 1 = all of it. Somebody who does that hand after hand is believed less each time, and it takes a while until that's forgotten.
local function Trust(game, index)
  local boldest

  for other, seat in pairs(game.seats) do
    if other ~= index and Poker.In(seat) and seat.bet >= game.top then
      -- everybody knows the wild cards
      if seat.kind == "cow" and by[seat.name] and by[seat.name].mad then
        return 0.35
      elseif seat.kind ~= "cow" then
        boldest = seat
      end
    end
  end

  if not boldest then
    return 1
  elseif boldest.pushed ~= game.hand then
    boldest.habit = (boldest.habit or 0) * 0.85 ^ (game.hand - (boldest.pushed or game.hand)) + 0.25
    boldest.pushed = game.hand
  end

  return max(0, 1 - max(0, boldest.habit - 0.25) * 1.2)
end

-- Has somebody just lost a third of what it had, or more? That takes two hands to get over.
local function Tilt(game, seat)
  if seat.sawHand ~= game.hand then
    local now = seat.chips + seat.all

    if seat.sawChips and now < seat.sawChips * 0.67 then
      seat.tilt = game.hand + 1
    end

    seat.sawHand, seat.sawChips = game.hand, now
  end

  return (seat.tilt or 0) >= game.hand
end

-- What they say to what they've just done, or to how it went, and which emote goes with it. Everybody at the table sees the same, because it only depends on the hand and what happened in it, so it doesn't
-- have to be told to anybody.
local FACES = { allin = "flex", win = "dance", fold = "sleep" }

function Poker.Quip(seat, hand, phase, what)
  local cow = by[seat.name]
  local list = cow and cow.says[what]

  if not list then
    return nil
  end

  local sum = hand * 7919 + phase * 104729 + (seat.bet or 0) * 31

  for index = 1, #seat.name do
    sum = (sum * 33 + byte(seat.name, index)) % 1000003
  end

  if sum % 1000 >= cow.talks * 1000 and not (cow.mad and what == "allin") then
    return nil
  end

  return list[floor(sum / 1000) % #list + 1], cow.mad and (what == "loss" and (sum % 2 == 0 and "rage" or "cry") or what == "raise" and cow.name == "Count Brisket" and "rage" or FACES[what]) or nil, cow.own
end

-- What a cow does when it's its turn: the same words as in Game:Act
function Poker.Think(game, index)
  local seat = game.seats[index]
  local cow = by[seat.name] or Poker.COWS[1]
  local call, low, high = game:Options(index)
  local tilt = Tilt(game, seat)

  if cow.plays then
    local what, amount = cow.plays(game, seat, tilt, high, low)

    if what then
      return what, amount and low and (amount >= high and high or max(low, min(high, Even(game, amount)))) or nil
    end
  end

  local pot = Prize(game, seat, call)
  -- Against a big bet only those count who have paid it. The others mostly don't come along, and a hand that has to beat all of them at once never looks good enough.
  local others = call > game.blind * 3 and max(1, Paid(game, index)) or game:Count(Poker.In) - 1
  local odds = Cards.Odds(seat.cards, game.board, min(others, 5), TRIES)
  -- a hand as good as everybody else's wins so often
  local fair = 1 / (others + 1)
  local dice = random()

  -- whoever puts in a lot has something, most of the time
  if call > game.blind then
    odds = odds - min(0.16, 0.22 * call / (pot + call)) * (1 - cow.brave * 3) * (call >= game.blind * 8 and Trust(game, index) or 1)
  end

  -- how much of a raise that would be: half of the pot to all of it, and with all that it has only when that's nearly for sure
  local function Raise(size)
    local amount = Even(game, game.top + max(game.raise, (pot + call) * size))

    if amount >= high * 0.7 then
      return odds > 0.72 and high or nil
    end

    return max(low, min(high, amount))
  end

  if call == 0 then
    local good = odds > fair + 0.16
    local amount = low and (good and dice < cow.wild + 0.2 or not good and dice < cow.liar and others < 3) and Raise(0.4 + 0.4 * random())

    if amount and (amount < high or odds > 0.72) then
      return "r", amount
    end

    return "c"
  end

  if low and odds > fair + 0.22 and odds > 0.42 and dice < cow.wild then
    local amount = Raise(0.6 + 0.5 * random())

    if amount then
      return "r", amount
    end
  end

  -- what it costs, measured by what there is to win
  local price = call / (pot + call)

  if odds + cow.brave >= price or call <= game.blind / 2 and odds + cow.brave > price * 0.6 then
    -- for nearly all of its chips it has to be a bit better than that
    if call < seat.chips * 0.6 or odds > price + 0.02 - cow.brave * 0.3 then
      return "c"
    end
  end

  return "f"
end
