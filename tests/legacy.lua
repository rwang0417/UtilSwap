-- emulates UtilSwap <=1.10 defaults and Abao migrations, so old tests keep their meaning
local DEFAULT_SETS = { skin = { "Gardening Gloves", "Shadowforge Skinner" }, ride = { "Carrot on a Stick" } }
local CHAR_DEFAULTS = { Abao = { ride = { "Primalist's Gloves", "Walking Boots" }, skin = { "Finkle's Skinner", "Zulian Slicer" } } }
local CHAR_REMOVALS = { Abao = { skin = { "Gardening Gloves", "Shadowforge Skinner" } } }
local function lower(s) return s and string.lower(s) or "" end
function legacy()
  local DB
    if type(UtilSwapDB) ~= "table" then UtilSwapDB = {} end
    DB = UtilSwapDB
    if type(DB.sets) ~= "table" then
      DB.sets = {}
      for k, v in pairs(DEFAULT_SETS) do
        DB.sets[k] = {}
        for _, n in ipairs(v) do table.insert(DB.sets[k], n) end
      end
    end
    if type(DB.saved) ~= "table" then DB.saved = {} end
    if DB.auto == nil then DB.auto = true end
    -- defaults added in later versions go into existing sets once; a later /us del sticks
    if type(DB.seenDefaults) ~= "table" then
      DB.seenDefaults = { ["skin:gardening gloves"] = true, ["ride:carrot on a stick"] = true }
    end
    if type(DB.icons) ~= "table" then DB.icons = {} end
    if not DB.seenDefaults["icon:skin"] then
      DB.seenDefaults["icon:skin"] = true
      if not DB.icons.skin then DB.icons.skin = "Shadowforge Skinner" end
    end
    if not DB.seenDefaults["icon3:skin"] then
      DB.seenDefaults["icon3:skin"] = true
      local ic = DB.icons.skin
      if CHAR_DEFAULTS[UnitName("player") or ""] and (ic == "Shadowforge Skinner" or ic == "Finkle's Skinner") then
        DB.icons.skin = "Zulian Slicer"
      end
    end
    local defaults = {}
    for set, names in pairs(DEFAULT_SETS) do defaults[set] = names end
    local mine = CHAR_DEFAULTS[UnitName("player") or ""] or {}
    for set, names in pairs(mine) do
      local all = {}
      for _, n in ipairs(defaults[set] or {}) do table.insert(all, n) end
      for _, n in ipairs(names) do table.insert(all, n) end
      defaults[set] = all
    end
    -- Abao 2026-12-20: skinning = two Zulian Slicers (Finkle's Skinner goes to the bank)
    if UnitName("player") == "Abao" and not DB.seenDefaults["abao:dualzulian"] then
      DB.seenDefaults["abao:dualzulian"] = true
      DB.seenDefaults["skin:zulian slicer"] = true
      DB.seenDefaults["skin:finkle's skinner"] = true
      DB.seenDefaults["-skin:shadowforge skinner"] = true
      DB.seenDefaults["-skin:gardening gloves"] = true
      if type(DB.retired) ~= "table" then DB.retired = {} end
      DB.retired["finkle's skinner"] = true
      DB.retired["shadowforge skinner"] = true
      DB.retired["gardening gloves"] = true
      DB.sets.skin = { "Zulian Slicer", "Zulian Slicer" }
      DB.icons.skin = "Zulian Slicer"
      DB.seenDefaults["icon:skin"] = true
      DB.seenDefaults["icon3:skin"] = true
    end
    if type(DB.strip) ~= "table" then DB.strip = {} end
    -- Abao 2026-12-22: Nefarian hunter call -> take bow and both melee weapons off
    -- instead of wearing a backup gun and two-hander
    if UnitName("player") == "Abao" and not DB.seenDefaults["abao:nefstrip"] then
      DB.seenDefaults["abao:nefstrip"] = true
      DB.seenDefaults["nef:daryl's hunting rifle"] = true
      DB.seenDefaults["nef:archeus"] = true
      if type(DB.retired) ~= "table" then DB.retired = {} end
      DB.retired["daryl's hunting rifle"] = true
      DB.retired["archeus"] = true
      DB.sets.nef = nil
      DB.strip.nef = { 18, 16, 17 }
    end
    for set, names in pairs(CHAR_REMOVALS[UnitName("player") or ""] or {}) do
      for _, n in ipairs(names) do
        local key = "-" .. set .. ":" .. lower(n)
        if not DB.seenDefaults[key] then
          DB.seenDefaults[key] = true
          if type(DB.retired) ~= "table" then DB.retired = {} end
          DB.retired[lower(n)] = true
          local list = DB.sets[set] or {}
          for i = table.getn(list), 1, -1 do
            if lower(list[i]) == lower(n) then table.remove(list, i) end
          end
        end
      end
    end
    for set, names in pairs(defaults) do
      for _, n in ipairs(names) do
        local key = set .. ":" .. lower(n)
        if not DB.seenDefaults[key] then
          DB.seenDefaults[key] = true
          if not DB.sets[set] then DB.sets[set] = {} end
          local have = false
          for _, m in ipairs(DB.sets[set]) do if lower(m) == lower(n) then have = true end end
          if not have then table.insert(DB.sets[set], n) end
        end
      end
    end
end
