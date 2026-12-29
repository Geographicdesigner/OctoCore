-- OctoHarvest: minimap icons. Each live node shows its own icon (the herb, the ore, the wood) in a gold frame;
-- locked chests carry the game's padlock in the corner.
-- Above your skill: dimmed, no frame, the skill it needs in red. A node outside the minimap's edge (zoomed in) sits on
-- the edge, smaller and fainter, so it is never lost. Hover: name, the skill it needs, distance.
-- Placement: world x = north, world y = west; minimap up = north. Yards across the minimap come from the zoom level
-- (1.12 sizes, outdoor and indoor). With a square minimap (pfUI) the edge is a square, a circle otherwise.
local G = OctoHarvest
local SIZE = 16
local DIAM_OUT = { 466.6667, 400, 333.3333, 266.6667, 200, 133.3333 }
local DIAM_IN = { 300, 240, 180, 120, 80, 50 }
local ART = "Interface\\AddOns\\OctoHarvest\\art\\"
local pool, shown = {}, 0
local dirty = true
local lastX, lastY, lastZoom, lastW

local function radius()
  local z = Minimap:GetZoom()
  local zo, zi = tonumber(GetCVar("minimapZoom")), tonumber(GetCVar("minimapInsideZoom"))
  local t = DIAM_OUT
  if zo and zi and zo ~= zi and zi == z then t = DIAM_IN end
  return (t[z + 1] or t[1]) / 2
end

local function square()
  if GetMinimapShape and GetMinimapShape() == "SQUARE" then return true end
  return pfUI ~= nil
end

local function tipShow()
  local e = this.entry
  if not e or not e.node then return end
  local kind = e.kind
  GameTooltip:SetOwner(this, "ANCHOR_CURSOR")
  GameTooltip:AddLine(e.name, 1, 0.82, 0.25)
  if kind == "chest" then
    GameTooltip:AddDoubleLine("Chest level", e.need, 0.6, 0.6, 0.6, 1, 1, 1)
  elseif G.FIND_ZONE[kind] then
    GameTooltip:AddLine("World find", 0.6, 0.6, 0.6)
  elseif kind == "fish" then
    GameTooltip:AddLine("Fishing pool", 0.6, 0.6, 0.6)
  elseif kind == "skin" and (e.need or 0) <= 0 then
    GameTooltip:AddLine("Skinnable", 0.6, 0.6, 0.6)
  else
    local have = G.skill[kind] or 0
    local g = e.ok and 1 or 0.25
    GameTooltip:AddDoubleLine(G.SKILL_NAME[kind], e.need .. "  (you " .. have .. ")", 0.6, 0.6, 0.6, 1, g, g)
  end
  local px, py = OctoUnitPos("player")
  if px then
    local d = math.sqrt((e.x - px) * (e.x - px) + (e.y - py) * (e.y - py))
    GameTooltip:AddDoubleLine("Distance", math.floor(d + 0.5) .. " yd", 0.6, 0.6, 0.6, 1, 1, 1)
  end
  GameTooltip:Show()
end

local function newIcon()
  local b = CreateFrame("Button", nil, Minimap)
  b:SetWidth(SIZE); b:SetHeight(SIZE)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
  b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.frame = b:CreateTexture(nil, "OVERLAY")
  b.frame:SetAllPoints(b)
  b.frame:SetTexture(ART .. "border")
  b.lf = CreateFrame("Frame", nil, b)                -- locked chests: the game's padlock in the corner, above the frame
  b.lf:SetAllPoints(b)
  b.lock = b.lf:CreateTexture(nil, "OVERLAY")
  b.lock:SetTexture(G.LOCK_BADGE)
  b.lock:SetWidth(10); b.lock:SetHeight(10)
  b.lock:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -2)
  b.need = b:CreateFontString(nil, "OVERLAY")
  b.need:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE")
  b.need:SetPoint("BOTTOM", b, "BOTTOM", 0, -3)
  b.need:SetTextColor(1, 0.25, 0.25)
  b:SetScript("OnEnter", tipShow)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

function G.MinimapDirty() dirty = true end

local function place()
  local n = 0
  local px, py = OctoUnitPos("player")
  if px and G.On("minimap") and Minimap:IsVisible() then
    local half = Minimap:GetWidth() / 2
    local scale = half / radius()
    local sq = square()
    local level = Minimap:GetFrameLevel() + 5
    local rc, rs = 1, 0                    -- rotating minimap: the map turns with you, so the offsets turn too
    if G.MapTurns() and GetPlayerFacing then
      local a = GetPlayerFacing() or 0
      rc, rs = math.cos(-a), math.sin(-a)
    end
    for i = 1, G.nlive do
      local e = G.live[i]
      n = n + 1
      local b = pool[n]
      if not b then b = newIcon(); pool[n] = b end
      b.entry = e
      local ox, oy = -(e.y - py) * scale, (e.x - px) * scale
      ox, oy = ox * rc - oy * rs, ox * rs + oy * rc
      local size = SIZE
      local lim = half - SIZE / 2
      local out
      if sq then
        local m = math.max(math.abs(ox), math.abs(oy))
        if m > lim then out = lim / m end
      else
        local m = math.sqrt(ox * ox + oy * oy)
        if m > lim then out = lim / m end
      end
      if out then ox, oy, size = ox * out, oy * out, SIZE * 0.75 end
      b:SetWidth(size); b:SetHeight(size)
      b:ClearAllPoints()
      b:SetPoint("CENTER", Minimap, "CENTER", ox, oy)
      b:SetFrameLevel(level); b.lf:SetFrameLevel(level + 1)
      b.icon:SetTexture(e.icon)
      if e.kind == "lock" then b.lock:Show() else b.lock:Hide() end
      if e.ok then
        b.icon:SetVertexColor(1, 1, 1)
        b.frame:Show(); b.need:Hide()
        b:SetAlpha(out and 0.6 or 1)
      else
        b.icon:SetVertexColor(0.45, 0.45, 0.45)
        b.frame:Hide()
        b.need:SetText(e.need); b.need:Show()
        b:SetAlpha(out and 0.45 or 0.8)
      end
      b:Show()
    end
  end
  for i = n + 1, shown do pool[i]:Hide(); pool[i].entry = nil end
  shown = n
end

-- Redrawn when the list changes (4 times a second at most), when you move, zoom or the minimap is resized.
local f = CreateFrame("Frame")
f:SetScript("OnUpdate", function()
  if not OctoHarvestDB or not G.Mod() then return end
  local px, py = OctoUnitPos("player")
  local z, w = Minimap:GetZoom(), Minimap:GetWidth()
  local turning = G.MapTurns()
  if dirty or turning or px ~= lastX or py ~= lastY or z ~= lastZoom or w ~= lastW then
    dirty = false; lastX, lastY, lastZoom, lastW = px, py, z, w
    place()
  end
end)
