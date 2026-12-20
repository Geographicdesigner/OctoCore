-- OctoRings. Combat rings on the ground: your target's attack range and aggro range, the aggro range of hostile
-- mobs near you, an arrow showing where each enemy looks, your own facing arrow, and an outline round lootable corpses.
-- The OctoCore mod (mods/OctoCore.dll) draws them with the game's own ground decal; the pictures are in
-- Data/patch-R.mpq. This add-on works out the sizes and tells the mod what to draw. /or opens the settings.
--
-- Attack range, centre to centre: max(5, your combat reach + its combat reach + 4/3). The ring is drawn where your
-- body's edge has to be: that range minus your own body radius.
-- Aggro range: the classic rule is 20 yd at the same level, 1 yd less per level you are above the mob, 1 more per
-- level below, kept within 5 to 45. "??" mobs count as 3 levels above you. Mobs of level 60 and up, and "??" mobs,
-- get the full rule plus 3 yd, to stay on the safe side. Mobs from level 10 to 59 get 0.9 of the rule, which is
-- where they were seen to aggro. Mobs below level 10 get half the rule plus the mob's body radius.
OctoRings = {}
local G = OctoRings
G.VERSION = "0.2.2"

local FRAC = 491 / 511.5   -- attack art: its main circle as a share of half the picture
local AFRAC = 440 / 512    -- aggro art
local FFRAC = 490 / 512    -- your arrow's art: the tip
local FACING_R = 2         -- your arrow's tip, yards in front of you
local ENEMY_MIN = 2.5      -- enemy arrow circle: the mob's combat reach + 1 yd, at least this
local MOB_ALPHA = 0.5      -- nearby mobs' rings and arrows: half as strong as your target's
local MOB_EVERY = 0.25     -- seconds between scans of the mobs around you
local MOB_MAX = 32
local OUTLINE_WIDTH = 0.04 -- loot outline, yards
local LIFT = 0.5           -- rings lifted this far toward the camera in depth only, so floors don't cover them

-- The layers in the settings window. idx = the mod's layer number; show = the picture's own colour (the swatch's
-- colour until another is picked).
G.LAYERS = {
  { key = "attack", name = "Attack range",               card = 1, idx = 0, show = { 1.00, 0.55, 0.00 } },
  { key = "aggro",  name = "Aggro range",                card = 1, idx = 1, show = { 0.88, 0.06, 0.06 } },
  { key = "near",   name = "Aggro range of nearby mobs", card = 2, idx = 2, follows = "aggro" },
  { key = "facers", name = "Where enemies look",         card = 2, idx = 3, show = { 0.41, 0.96, 1.00 } },
  { key = "mine",   name = "Your facing arrow",          card = 3, idx = 4, show = { 1.00, 0.02, 0.91 } },
  { key = "loot",   name = "Outline on lootable corpses", card = 3,          show = { 1.00, 0.90, 0.00 } },
}
G.NEAR_DEFAULT, G.NEAR_MAX = 10, 30

function G.Say(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffe8b040[OctoRings]|r " .. msg) end

function G.Layer(key)
  OctoGearRingsDB = OctoGearRingsDB or {}
  OctoGearRingsDB.layers = OctoGearRingsDB.layers or {}
  local L = OctoGearRingsDB.layers[key]
  if not L then L = { on = true, a = 1 }; OctoGearRingsDB.layers[key] = L end
  return L
end
local function layerOn(key)
  if OctoGearRingsDB and OctoGearRingsDB.off then return false end
  return G.Layer(key).on
end
function G.Near() return (OctoGearRingsDB and OctoGearRingsDB.near) or G.NEAR_DEFAULT end
function G.Mod() return OctoRingSet ~= nil end
function G.ModNew() return OctoRingStyle ~= nil end

local function field(u, f)
  if not GetUnitField then return nil end
  local ok, v = pcall(GetUnitField, u, f)
  if ok then return tonumber(v) end
end

local function attackRange()
  if not layerOn("attack") then return 0 end
  if not UnitExists("target") or UnitIsDeadOrGhost("target") or not UnitCanAttack("player", "target") then return 0 end
  local a, b = field("player", "combatReach"), field("target", "combatReach")
  if not a or not b then return 0 end
  return math.max(5, a + b + 4 / 3) - (field("player", "boundingRadius") or 0)
end

local function aggroRadius(u)
  local pl, tl = UnitLevel("player"), UnitLevel(u)
  if not pl or not tl then return nil end
  local high = tl < 0 or tl >= 60
  if tl < 0 then tl = pl + 3 end
  local rule = math.max(5, math.min(45, 20 + tl - pl))
  if high then return rule + 3 end
  if tl >= 10 then return 0.9 * rule end
  return 0.5 * rule + (field(u, "boundingRadius") or 0)
end
G.AggroRadius, G.AttackRange, G.Field = aggroRadius, attackRange, field

local function aggroRange()
  if not layerOn("aggro") then return 0 end
  if not UnitExists("target") or UnitIsDeadOrGhost("target") or UnitIsPlayer("target") then return 0 end
  local re = UnitReaction("target", "player")
  if not re or re > 3 then return 0 end
  return aggroRadius("target") or 0
end

-- SuperWoW unit tokens are GUID strings. The mod gives a GUID as two 32-bit numbers, written here as hex; the letter
-- case is checked once against your own GUID.
local guidCase, guidWarned
local function hex8(n) return string.format("%04X%04X", math.floor(n / 65536), math.mod(n, 65536)) end
local function guidOf(lo, hi)
  local g = "0x" .. hex8(hi) .. hex8(lo)
  if guidCase == "lower" then return string.lower(g) end
  return g
end
local function checkGuidCase(lo, hi)
  local _, mine = UnitExists("player")
  if type(mine) ~= "string" then return false end
  local g = "0x" .. hex8(hi) .. hex8(lo)
  if mine == g then guidCase = "upper" elseif mine == string.lower(g) then guidCase = "lower" else return false end
  return true
end

local function mobList()
  if not OctoUnits or not OctoUnit or not OctoUnitPos then return nil end
  local nearOn, facersOn = layerOn("near"), layerOn("facers")
  if not nearOn and not facersOn then return nil end
  local px, py = OctoUnitPos("player")
  if not px then return nil end
  local n = OctoUnits() or 0
  if not guidCase then
    for i = 1, n do
      local lo, hi, x, y = OctoUnit(i)
      if lo and (x - px) * (x - px) + (y - py) * (y - py) < 0.01 then
        if not checkGuidCase(lo, hi) and not guidWarned then
          guidWarned = true
          G.Say("rings round nearby mobs are off: SuperWoW was not found.")
        end
      end
    end
    if not guidCase then return nil end
  end
  local _, tg = UnitExists("target")
  local margin = G.Near()
  local list, cnt, flist, fcnt = {}, 0, {}, 0
  for i = 1, n do
    local lo, hi, x, y = OctoUnit(i)
    if lo then
      local g = guidOf(lo, hi)
      if UnitExists(g) and not UnitIsDeadOrGhost(g) and not UnitIsPlayer(g) and not UnitPlayerControlled(g) then
        local re = UnitReaction(g, "player")
        if re and re <= 3 then
          local d2 = (x - px) * (x - px) + (y - py) * (y - py)
          local A = aggroRadius(g)
          local near = A and d2 <= (A + margin) * (A + margin)
          if nearOn and g ~= tg and near and cnt < MOB_MAX then
            table.insert(list, lo); table.insert(list, hi); table.insert(list, A)
            cnt = cnt + 1
          end
          if facersOn and fcnt < MOB_MAX and (g == tg or near) then
            table.insert(flist, lo); table.insert(flist, hi)
            table.insert(flist, math.max(ENEMY_MIN, (field(g, "combatReach") or 1.5) + 1))
            table.insert(flist, g == tg and 1 or MOB_ALPHA)
            fcnt = fcnt + 1
          end
        end
      end
    end
  end
  return list, flist
end

local sentR, sentA, sentF, sentL, sentLift, styleDirty
local mobKey, facerKey, mobNext = "", "", 0
local warnedMod, warnedNampower

-- after any change in the window: send everything again on the next frame
function G.Changed()
  sentR, sentA, sentF, sentL = nil, nil, nil, nil
  mobKey, facerKey, mobNext = nil, nil, 0   -- nil, not "": an empty list must still be sent, to clear what is drawn
  styleDirty = true
end

local function sendMobs(list, flist)
  local key = list and table.concat(list, ",") or ""
  if key ~= mobKey then
    mobKey = key
    if not list or table.getn(list) == 0 then OctoRingMobs() else OctoRingMobs(MOB_ALPHA, unpack(list)) end
  end
  if not OctoRingFacers then return end
  key = flist and table.concat(flist, ",") or ""
  if key ~= facerKey then
    facerKey = key
    if not flist or table.getn(flist) == 0 then OctoRingFacers() else OctoRingFacers(unpack(flist)) end
  end
end

local function sendStyles()
  for i = 1, table.getn(G.LAYERS) do
    local d = G.LAYERS[i]
    if d.idx then
      local L = G.Layer(d.follows or d.key)   -- nearby mobs' rings take the target aggro ring's colour and opacity
      if L.col then OctoRingStyle(d.idx, L.col[1], L.col[2], L.col[3], L.a or 1, 1)
      else OctoRingStyle(d.idx, 1, 1, 1, L.a or 1, 0) end
    end
  end
end

local f = CreateFrame("Frame")
local greeted = false
f:RegisterEvent("VARIABLES_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function()
  if event == "PLAYER_ENTERING_WORLD" then
    if not greeted then
      greeted = true   -- once per login, in the same place as the other Octo add-ons' lines
      G.Say(G.VERSION .. " · type /or to open")
    end
    return
  end
  OctoGearRingsDB = OctoGearRingsDB or {}
  -- switches saved by the older version carry over once
  if not OctoGearRingsDB.layers then
    G.Layer("mine").on = not OctoGearRingsDB.facingOff
    G.Layer("facers").on = not OctoGearRingsDB.enemyOff
    G.Layer("loot").on = not OctoGearRingsDB.lootOff
  end
  G.Changed()
end)
f:SetScript("OnUpdate", function()
  if not OctoRingSet then
    if not warnedMod and GetTime() > 10 then
      warnedMod = true
      G.Say("the OctoCore mod is not loaded. Put OctoCore.dll in mods, add the line mods/OctoCore.dll to dlls.txt, then restart the game.")
    end
    return
  end
  if not GetUnitField and not warnedNampower then
    warnedNampower = true
    G.Say("Nampower was not found: the attack and aggro rings need it for the sizes.")
  end
  local r, a = attackRange(), aggroRange()
  if r ~= sentR or a ~= sentA then OctoRingSet(r, FRAC, a, AFRAC); sentR = r; sentA = a end
  if OctoRingFacing then
    local fr = layerOn("mine") and FACING_R or 0
    if fr ~= sentF then OctoRingFacing(fr, FFRAC); sentF = fr end
  end
  if OctoRingLift and not sentLift then OctoRingLift(LIFT); sentLift = true end
  if OctoRingLoot then
    local on = layerOn("loot")
    if on ~= sentL then
      if on then
        local c = G.Layer("loot").col or G.LAYERS[6].show
        OctoRingLoot(c[1], c[2], c[3], 2)
        if OctoRingOutline then OctoRingOutline(OUTLINE_WIDTH) end
      else
        OctoRingLoot()
      end
      sentL = on
    end
  end
  if styleDirty and OctoRingStyle then styleDirty = false; sendStyles() end
  if OctoRingMobs and GetTime() >= mobNext then
    mobNext = GetTime() + MOB_EVERY
    sendMobs(mobList())
  end
end)
