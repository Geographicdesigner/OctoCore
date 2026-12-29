-- OctoHarvest. Live gathering nodes: what the game knows about right now, nothing remembered.
-- The OctoCore mod (mods/OctoCore.dll) gives OctoNodes() / OctoNode(i): every herb, vein, Survival tree and
-- chest the server has sent to this client (about the server's view range). A gathered node disappears from the list
-- when the game removes it, so a marker means "it is there now". Entries are matched to names in Data.lua.
-- Shown: only kinds switched on, and each kind only on characters that have its skill. Chests and world finds: everyone.
-- A node above your skill stays on the minimap, dimmed, with the skill it needs in red; it gets no world pointer.
-- Fishing pools, locked chests and skinnable corpses use OctoNode's 9th and 10th values (object type, lock id) and
-- OctoUnit's 6th to 8th (unit flags, dynamic flags, health). With an older mod they simply don't show.
OctoHarvest = {}
local G = OctoHarvest
G.VERSION = "0.5.0"
G.KINDS = { "herb", "mine", "wood", "fish", "skin", "chest", "lock" }
-- World finds: things anyone can pick up, no skill needed. Their own card in the window, with the zone they are found in.
G.FINDS = { "blood", "crystal", "soil", "plant", "clam", "bottle", "seed" }
G.FIND_ZONE = { blood = "Plaguelands", crystal = "Un'Goro Crater", soil = "Un'Goro Crater", plant = "Felwood",
  clam = "Coasts", bottle = "Stranglethorn", seed = "Several zones" }
G.KIND_NAME = { blood = "Blood of Heroes", crystal = "Power crystals", soil = "Un'Goro dirt piles",
  plant = "Cleansed plants", clam = "Giant clams", bottle = "Half-buried bottles", seed = "Garden seeds",
  herb = "Herbs", mine = "Mining", wood = "Survival trees", fish = "Fishing pools",
  skin = "Skinnable corpses", chest = "Chests", lock = "Locked chests" }
G.SKILL_NAME = { herb = "Herbalism", mine = "Mining", wood = "Survival", fish = "Fishing", skin = "Skinning",
  lock = "Lockpicking" }
G.KIND_ICON = { blood = "Interface\\Icons\\INV_Potion_33", crystal = "Interface\\Icons\\INV_Misc_Gem_Sapphire_03",
  soil = "Interface\\Icons\\INV_Misc_Dust_08", plant = "Interface\\Icons\\INV_Misc_Food_55",
  clam = "Interface\\Icons\\INV_Misc_Shell_01", bottle = "Interface\\Icons\\INV_Drink_06",
  seed = "Interface\\Icons\\INV_Misc_Bag_03",
  herb = "Interface\\Icons\\INV_Misc_Flower_02", mine = "Interface\\Icons\\INV_Ore_Copper_01",
  wood = "Interface\\Icons\\simple_wood_1", fish = "Interface\\Icons\\Trade_Fishing",
  skin = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", chest = "Interface\\Icons\\INV_Box_01",
  lock = "Interface\\Icons\\INV_Box_01" }
G.LOCK_BADGE = "Interface\\ChatFrame\\UI-ChatFrame-LockIcon"   -- the game's own padlock, on locked chests
G.HEIGHT = { herb = 0.7, mine = 1.1, wood = 2.2, chest = 0.9, lock = 0.9, fish = 0.4, skin = 0.6 }   -- pointer tip, yards up
local DEFAULTS = { herb = true, mine = true, wood = true, fish = true, skin = true, chest = true, lock = true,
  minimap = true, world = true, arrow = true, button = true }
for _, kind in ipairs(G.FINDS) do DEFAULTS[kind] = true end
local FISH_NODE = { "Fishing pool", "fish", 0, G.KIND_ICON.fish, 0 }      -- a fishing hole Data.lua has no name for
local LOCK_NODE = { "Locked chest", "lock", 0, G.KIND_ICON.lock, 0 }      -- a locked object Data.lua has no name for
local SKIN_NODE = { "Corpse", "skin", 0, G.KIND_ICON.skin, 0 }

G.live = {}        -- { node = OG_NODES row, x, y, z, ok = bool } for this moment
G.nlive = 0
G.skill = {}       -- kind -> rank on this character (nil = not learned)

function G.Say(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffe8b040[OctoHarvest]|r " .. msg) end
function G.Mod() return OctoNodes ~= nil and OctoNode ~= nil and OctoUnitPos ~= nil end
function G.On(key) return OctoHarvestDB and OctoHarvestDB[key] end

-- Is the minimap set to turn with you? The plain 1.12 game has no such setting, and there GetCVar stops with an error for
-- a name it doesn't know (ClassicAPI returns nothing instead). So the name is tried once, safely, and never asked again if
-- the game doesn't know it.
local turnKnown
function G.MapTurns()
  if turnKnown == nil then turnKnown = pcall(GetCVar, "rotateMinimap") and true or false end
  return turnKnown and GetCVar("rotateMinimap") == "1"
end

-- Professions. A collapsed header hides its lines from GetSkillLineInfo, so when anything is collapsed the ranks
-- saved for this character last time stay in use instead of reading as "not learned".
local function charKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?") end
function G.ReadSkills()
  local have, collapsed = {}, false
  for i = 1, GetNumSkillLines() do
    local name, header, expanded, rank = GetSkillLineInfo(i)
    if header and not expanded then collapsed = true end
    if name and not header then have[name] = rank end
  end
  local saved = OctoHarvestDB.skills[charKey()] or {}
  for kind, sname in pairs(G.SKILL_NAME) do
    if have[sname] then G.skill[kind] = have[sname]
    elseif collapsed then G.skill[kind] = saved[kind]
    else G.skill[kind] = nil end
  end
  local keep = {}
  for kind in pairs(G.SKILL_NAME) do keep[kind] = G.skill[kind] end
  OctoHarvestDB.skills[charKey()] = keep
end

-- Is this kind shown at all on this character?
function G.Wanted(kind)
  if not G.On(kind) then return false end
  if not G.SKILL_NAME[kind] then return true end   -- chests and world finds
  return G.skill[kind] ~= nil
end

-- Can you gather it now? need = the skill it takes (chests: none, their number is a level; pools and world finds: none).
function G.CanGather(kind, need)
  if kind == "fish" or not G.SKILL_NAME[kind] then return true end
  return (G.skill[kind] or 0) >= (need or 0)
end

-- a bit of a whole number (Lua 5.0 has no bit operators)
local function bit(v, b) return v and math.mod(math.floor(v / b), 2) == 1 end
G.bit = bit

-- Herb icons: the herb item's own icon from the game; Data.lua's path until the item is in the game's cache.
local iconCache = {}
function G.Icon(node)
  local c = iconCache[node]
  if c then return c end
  if node[5] and node[5] > 0 then
    local _, _, _, _, _, _, _, _, tex = GetItemInfo(node[5])
    if tex then iconCache[node] = tex; return tex end
    return node[4]
  end
  iconCache[node] = node[4]
  return node[4]
end

-- The live list, rebuilt 4 times a second (cheap: one walk over the objects the game holds).
local SCAN = 0.25
local wait = 0
local n

local function add(node, kind, need, name, x, y, z, icon)
  n = n + 1
  local e = G.live[n]
  if not e then e = {}; G.live[n] = e end
  e.node, e.kind, e.need, e.name, e.x, e.y, e.z = node, kind, need, name or node[1], x, y, z
  e.icon = icon or G.Icon(node)
  e.ok = G.CanGather(kind, need)
end

-- Which kind a game object is, and the skill it needs. A lock that needs Pick Lock (the game's Lock.dbc) makes any
-- chest a locked chest with that Lockpicking skill; a chest-like name with no such lock is not shown as locked.
function G.Classify(entry, otype, lockId)
  local idx = entry and OG_ENTRY[entry]
  local node = idx and OG_NODES[idx]
  if otype == 25 then return node or FISH_NODE, "fish", 0 end
  local pick = lockId and lockId > 0 and OG_LOCKPICK[lockId]
  if node then
    local kind = node[2]
    if pick and (kind == "chest" or kind == "lock") then return node, "lock", pick end
    if kind == "lock" then return nil end
    if kind == "fish" then return node, "fish", 0 end
    return node, kind, node[3]
  end
  if pick and otype == 3 then return LOCK_NODE, "lock", pick end
  return nil
end

-- Skinning skill a corpse of this level needs (vanilla rule: up to 10 = 1, 11-20 = (level - 10) x 10, then level x 5)
function G.SkinNeed(level)
  if not level or level < 1 then return 0 end
  if level <= 10 then return 1 end
  if level <= 20 then return (level - 10) * 10 end
  return level * 5
end

-- a corpse shows when it is yours to skin: the game marks it skinnable (its loot was taken), or it is
-- still your own loot and the game calls it a Beast or Dragonkin. Someone else's unlooted kill never shows. It goes
-- when the game removes the corpse. Name, level and type come from SuperWoW (a GUID works as a unit there).
local SKIN_TYPES = { Beast = true, Dragonkin = true }
local SKINNABLE, LOOTABLE = 67108864, 1      -- 0x04000000 and 0x1: plain Lua 5.0 can't read numbers written in hex
local function corpses()
  if not (OctoUnits and OctoUnit and G.Wanted("skin")) then return end
  for i = 1, OctoUnits() or 0 do
    local lo, hi, x, y, z, flags, dyn, hp = OctoUnit(i)
    if hp and hp <= 0 and x then
      local guid = hi and string.format("0x%08X%08X", hi, lo)
      local looted, mine = bit(flags, SKINNABLE), bit(dyn, LOOTABLE)
      local ctype = guid and UnitCreatureType and UnitCreatureType(guid)
      if looted or (mine and ctype and SKIN_TYPES[ctype]) then
        local name = guid and UnitName and UnitName(guid)
        local level = guid and UnitLevel and UnitLevel(guid)
        add(SKIN_NODE, "skin", G.SkinNeed(level), name or SKIN_NODE[1], x, y, z)
      end
    end
  end
end

function G.Scan()
  n = 0
  if G.Mod() then
    local count = OctoNodes() or 0
    for i = 1, count do
      local entry, x, y, z, _, _, _, _, otype, lockId = OctoNode(i)
      if i == 1 then G.modOld = otype == nil end   -- an older mod gives no object type: no pools, locks, corpses
      local node, kind, need = G.Classify(entry, otype, lockId)
      if node then
        if G.Wanted(kind) then add(node, kind, need, nil, x, y, z) end
      end
    end
    corpses()
  end
  for i = n + 1, G.nlive do G.live[i].node = nil end
  G.nlive = n
  if G.MinimapDirty then G.MinimapDirty() end
  if G.RefreshWindow then G.RefreshWindow() end
end

local f = CreateFrame("Frame")
f:RegisterEvent("VARIABLES_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("SKILL_LINES_CHANGED")
f:RegisterEvent("CHAT_MSG_SKILL")
local warned, greeted = false, false
f:SetScript("OnEvent", function()
  if event == "PLAYER_ENTERING_WORLD" and not greeted then
    greeted = true   -- once per login, not after every loading screen
    G.Say(G.VERSION .. " · type /oh to open")
  end
  if event == "VARIABLES_LOADED" then
    OctoHarvestDB = OctoHarvestDB or {}
    for k, v in pairs(DEFAULTS) do if OctoHarvestDB[k] == nil then OctoHarvestDB[k] = v end end
    OctoHarvestDB.skills = OctoHarvestDB.skills or {}
    return
  end
  if OctoHarvestDB then G.ReadSkills() end   -- skill changes: cheap (one pass over ~20 lines), no repaint here
end)
f:SetScript("OnUpdate", function()
  if not OctoHarvestDB then return end
  wait = wait - arg1
  if wait > 0 then return end
  wait = SCAN
  if not G.Mod() then
    if not warned and GetTime() > 15 then
      warned = true
      G.Say("the OctoCore mod is not loaded (mods/OctoCore.dll in dlls.txt, then restart the game). Nothing to show without it. See the install guide.")
    end
    return
  end
  G.Scan()
end)
