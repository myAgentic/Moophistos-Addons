-- What the call board's daily profession contracts ask for. The board itself only shows what's there today, so this list says what's worth having ready.
-- It's what players have seen up to December 27, 2026, so there can be more of them.

local _, TP = ...

local lower, match = string.lower, string.match

-- item -> { its name, the profession that makes it }
local DAILIES = {
  [929] = { "Healing Potion", "alchemy" }, [1710] = { "Greater Healing Potion", "alchemy" }, [13446] = { "Major Healing Potion", "alchemy" },
  [3486] = { "Heavy Grinding Stone", "blacksmithing" }, [7965] = { "Solid Weightstone", "blacksmithing" }, [23529] = { "Adamantite Sharpening Stone", "blacksmithing" },
  [28420] = { "Fel Weightstone", "blacksmithing" },
  [2888] = { "Beer Basted Boar Ribs", "cooking" }, [3662] = { "Crocolisk Steak", "cooking" }, [12217] = { "Dragonbreath Chili", "cooking" }, [27655] = { "Ravager Dog", "cooking" },
  [11287] = { "Lesser Magic Wand", "enchanting" }, [11288] = { "Greater Magic Wand", "enchanting" }, [20744] = { "Minor Wizard Oil", "enchanting" }, [20746] = { "Lesser Wizard Oil", "enchanting" },
  [4359] = { "Handful of Copper Bolts", "engineering" }, [4377] = { "Heavy Blasting Powder", "engineering" }, [15992] = { "Dense Blasting Powder", "engineering" },
  [39774] = { "Midnight Ink", "inscription" }, [43116] = { "Lion's Ink", "inscription" }, [43124] = { "Ethereal Ink", "inscription" }, [43126] = { "Ink of the Sea", "inscription" },
  [20816] = { "Delicate Copper Wire", "jewelcrafting" }, [20817] = { "Bronze Setting", "jewelcrafting" }, [20963] = { "Mithril Filigree", "jewelcrafting" },
  [2304] = { "Light Armor Kit", "leatherworking" }, [2313] = { "Medium Armor Kit", "leatherworking" }, [25650] = { "Knothide Armor Kit", "leatherworking" },
  [38375] = { "Borean Armor Kit", "leatherworking" }, [38376] = { "Heavy Borean Armor Kit", "leatherworking" },
  [4339] = { "Bolt of Mageweave", "tailoring" }, [14048] = { "Bolt of Runecloth", "tailoring" },
}

local makers                            -- item -> which of your other characters can make it. Their recipes don't change while you're on this one.

function TP.IsDaily(id)
  return DAILIES[id] ~= nil
end

local function Makers()
  if makers then
    return makers
  end

  makers = {}

  for who, person in pairs(TP.realm.people) do
    for _, known in pairs(person ~= TP.me and type(person) == "table" and type(person.crafts) == "table" and person.crafts or {}) do
      for _, text in pairs(type(known) == "table" and type(known.list) == "table" and known.list or {}) do
        local item = tonumber(match(tostring(text), "^(%d+)|"))

        if DAILIES[item] and (not makers[item] or who < makers[item]) then
          makers[item] = who
        end
      end
    end
  end

  return makers
end

-- All of them by name: { recipe, state, have, stored }. What this character can't make looks like a recipe, too: other = true, and who is the one of your characters that can.
function TP.Dailies()
  local list, mine = {}, 0

  for id, one in pairs(DAILIES) do
    local recipe = TP.MadeBy(id)
    local have, stored = TP.Have(id)
    local state

    if recipe then
      state, mine = TP.RecipeState(recipe), mine + 1
    else
      local price = TP.Fair(tostring(id))

      recipe = { spell = -id, trade = one[2], name = TP.Thing(tostring(id)) or one[1], item = id, key = tostring(id), low = 1, high = 1, parts = {}, other = true, who = Makers()[id] }
      state = { can = 0, with = 0, value = price and TP.Net(price) or nil }
    end

    list[#list + 1] = { recipe = recipe, state = state, have = have, stored = stored }
  end

  table.sort(list, function(a, b) return lower(a.recipe.name) < lower(b.recipe.name) end)

  return list, mine
end
