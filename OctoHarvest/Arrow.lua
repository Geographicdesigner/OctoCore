-- OctoHarvest: a sharper player arrow on the minimap, drawn above the node icons (the game draws its own arrow under
-- every add-on frame, so it can't be raised). The picture is the game's own player arrow redrawn smooth at 256 px
-- (OctoPlayerArrow.blp in OctoCore's Data/patch-R.mpq); the game's arrow is
-- switched to a see-through model from the same patch (OctoBlank) and this one drawn instead, turned with
-- GetPlayerFacing (ClassicAPI). Without patch-R, or without GetPlayerFacing, the game's own arrow stays.
-- The arrow that points to a city or place is the game's own and is not touched.
local G = OctoHarvest
local SIZE = 30                            -- frame size; the arrow itself is about 21 px tall
local K = 0.70710678                       -- 1/sqrt(2): the turned square always stays inside the picture
local GAME_ARROW = "Interface\\Minimap\\MinimapArrow.mdx"                -- the game's player arrow

local frame = CreateFrame("Frame", nil, Minimap)
frame:SetWidth(SIZE); frame:SetHeight(SIZE)
frame:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
local tex = frame:CreateTexture(nil, "OVERLAY")
tex:SetAllPoints(frame)
local havePicture = tex:SetTexture("Interface\\Minimap\\OctoPlayerArrow") and true or false   -- nil: no patch-R
G.ArrowReady = havePicture   -- the window says when patch-R is missing
frame:Hide()
local active = false                       -- our arrow replaces the game's right now
local lastA

local function turn(a)                     -- a: radians, counter-clockwise from north (as GetPlayerFacing)
  local c, s = math.cos(a) * K, math.sin(a) * K
  -- screen corner (x, y up) -> picture point 0.5 + R(-a)(x, y); picture t runs down
  local function st(x, y) return 0.5 + c * x + s * y, 0.5 - (-s * x + c * y) end
  local ulx, uly = st(-0.5, 0.5)
  local llx, lly = st(-0.5, -0.5)
  local urx, ury = st(0.5, 0.5)
  local lrx, lry = st(0.5, -0.5)
  tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

function G.ArrowApply()
  local want = G.On("arrow") and GetPlayerFacing ~= nil and havePicture
  if want then
    active = pcall(Minimap.SetPlayerModel, Minimap, "Interface\\Minimap\\OctoBlank.mdx")
  else
    pcall(Minimap.SetPlayerModel, Minimap, GAME_ARROW)
    active = false
  end
  if active then frame:Show() else frame:Hide() end
  lastA = nil
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function()
  if not OctoHarvestDB then return end
  G.ArrowApply()
end)

frame:SetScript("OnUpdate", function()
  frame:SetFrameLevel(Minimap:GetFrameLevel() + 9)     -- above the node icons (+5)
  local a = 0
  if GetCVar("rotateMinimap") ~= "1" then a = GetPlayerFacing() or 0 end
  if a ~= lastA then lastA = a; turn(a) end
end)
