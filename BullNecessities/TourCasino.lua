-- The walkthrough of the timer and the Cowsino, see Walk.lua. It has a file of its own because the small addon with only these two has it, too.

local _, BN = ...

-- opens one of the tabs of the Cowsino
local function Bet(name)
  return function() BN.OpenPage("casino", name) end
end

table.insert(BN.TOURS, { name = "casino", title = "Cowsino For Moogenerates, and the timer", page = "casino", steps = {
  { at = { "clock" }, title = "Dungeon Lockout Countdown", text = "At level 80 ten dungeons an hour are all that's possible, for your whole account. When you've done them, this counts down until the next one lets you in, and a small note tells you." },
  { at = { "timer", "clock" }, title = "The timer on your screen", text = "The same without this window: ten marks for ten dungeons, and the big numbers when all of them are taken. A click on the clock up here shows it or puts it away. Right-click the timer for more: that's also where the Cowsino "
    .. "can be switched off, when you only want the timer." },
  { at = { "count" }, title = "Your cowpies", text = "Everybody begins with 1,000 and gets 2,000 for the opening. Each dungeon brings 100, a raid 1,000, and a full hour 500. One purse for all of your characters. Nobody can buy, sell or trade them, and they have nothing to do "
    .. "with gold." },
  { at = { "floor" }, start = Bet("floor"), title = "The floor", text = "Click somewhere, and you walk there. A click on a table walks you to it and opens the game. All the others with a white name are players who are in here right now." },
  { at = { "zoom" }, start = Bet("floor"), title = "Closer, or the whole floor", text = "The mouse wheel does it, too. Hold the right mouse button and pull to look around." },
  { at = { "emotes" }, start = Bet("floor"), title = "Emotes", text = "Everybody sees what your figure does. In the chat /dance, /moo and the others work, too." },
  { at = { "talk" }, title = "Say something", text = "A click on the strip at the right opens the chat. What's said in here is only seen in here. Each game has a chat of its own, and \"Everybody\" is for the whole Cowsino." },
  { at = { "table" }, start = Bet("roulette"), title = "Roulette", text = "Pick one of the five below, then click a number, a color or a dozen. A right-click takes it back. A number pays 35 to 1, the green zero even more, and everything in the lowest row 1 to 1." },
  { at = { "go" }, title = "Spin", text = "The wheel turns, and the ball says who's right. \"Same again\" puts the same down once more and spins right away." },
  { at = { "table" }, start = Bet("blackjack"), title = "Blackjack", text = "Come closer to 21 than Moophisto, but not above it. Kings, queens and jacks count 10, an ace 1 or 11. He has to take cards until he has 17." },
  { at = { "table" }, start = Bet("craps"), title = "Craps", text = "Moophisto throws two dice. Put something on the pass line: the first throw wins with a 7 or 11 and loses with a 2, 3 or 12. Any other number is the point, and it has to come again before a 7. Hold your mouse over a field for what it does." },
  { at = { "go" }, title = "Throw the dice", text = "He shakes them, blows on them and throws. What isn't decided yet stays on the table for the next throw. With a right-click you take back what can still be taken back." },
  { at = { "bar", "table" }, start = Bet("roulette"), title = "Together at one table", text = "At roulette, blackjack and craps you can open a table here, or sit down at somebody else's. Everybody plays with their own cowpies, and all of you see the same ball, the same cards and the same dice." },
  { at = { "reels" }, start = Bet("slots"), title = "Slots", text = "Three reels and five lines. The same hat three times in a line pays what stands beside it, for each cowpie on that line. \"By itself\" pulls until you stop it." },
  { at = { "own", "table" }, start = Bet("poker"), title = "Poker", text = "Pick how high you play, and press Play. Four cows sit down with you, and alone with them you have all the time in the world. \"Bet\" asks how much first." },
  { at = { "list", "leave" }, title = "With other players", text = "Everybody with this addon can open a table, and the open ones are listed here. Who sits down gets the seat of a cow. With others at the table each of you has 25 seconds for a move." },
  { at = { "kinds", "stage" }, start = Bet("shop"), title = "Moodiste's shop", text = "Hats, necklaces, capes, little pets and more. A click tries something on, and it only costs cowpies when you buy it. Three things cost less every day." },
  { at = { "stage" }, start = Bet("wardrobe"), title = "Your figure", text = "One of 40 races, with hair, beard, and everything that you've bought. Pull it with the mouse to turn it around. Everybody sees you like this." },
  { at = { "lists" }, start = Bet("riches"), title = "Leaderboard", text = "Who has won the most at the tables, all losses taken off, who had the biggest win, and who owes Moophisto the most. Gifts, dungeons and what's borrowed don't count." },
  { at = { "ask", "requests" }, start = Bet("tab"), title = "Out of cowpies?", text = "Only Moophisto hands out more. He sees who asks him, and it goes on your tab. Every 15,000 that you owe him make you a level more of a Moogenerate." },
  { at = { "pay", "board" }, title = "Getting out of it", text = "What you pay back makes your debt smaller, and your level, too, until you're out of it." },
} })

table.insert(BN.TOURS, { name = "raids", title = "Raid Lockouts", page = "raids", steps = {
  { at = { "top" }, title = "Once a week", text = "On Ebonhold raids have no ID. You can go along with any group at any time, but each of your characters gets the loot of each boss only once a week. Here you see when it all starts over." },
  { at = { "heads", "top" }, title = "All of your characters", text = "Each one is there after its first login with this addon, from level 80 on. The small number says how many raids still have something for it. A right-click takes a deleted one off the list." },
  { at = { "list" }, title = "Who can still go?", text = "\"open\": nothing looted yet. Two numbers: so many of the bosses are done. A tick: all of them. Hold your mouse over a field, and it lists the bosses." },
  { at = { "timer", "top" }, title = "Quick to open", text = "The padlock at the right end of the dungeon timer opens this page, too. Hold your mouse over it for the raids of the character that you play." },
} })
