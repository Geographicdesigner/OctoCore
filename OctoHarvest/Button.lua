-- OctoHarvest: minimap button: round, 32 x 32, the game's minimap border, the
-- Herbalism icon. Click opens or closes the window; drag moves it around the minimap (the angle is saved).
-- Named OctoHarvestMinimapButton and a child of Minimap, so button collectors pick it up. Display > Minimap button
-- hides it; /oh still opens the window.
local G = OctoHarvest

local b = CreateFrame("Button", "OctoHarvestMinimapButton", Minimap)
b:SetWidth(32); b:SetHeight(32)
b:SetFrameStrata("MEDIUM")
b:SetFrameLevel(8)
b:RegisterForClicks("LeftButtonUp")
b:RegisterForDrag("LeftButton")

b.icon = b:CreateTexture(nil, "BACKGROUND")
b.icon:SetWidth(20); b.icon:SetHeight(20)
b.icon:SetTexture("Interface\\Icons\\Trade_Herbalism")
b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
b.icon:SetPoint("CENTER", b, "CENTER", 0, 1)
b.border = b:CreateTexture(nil, "OVERLAY")
b.border:SetWidth(54); b.border:SetHeight(54)
b.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
b.border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
b.hl = b:CreateTexture(nil, "HIGHLIGHT")
b.hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
b.hl:SetBlendMode("ADD")
b.hl:SetAllPoints(b)

local function place()
  local a = math.rad(OctoHarvestDB and OctoHarvestDB.mm or 225)
  local r = (Minimap:GetWidth() or 140) / 2 + 5
  b:ClearAllPoints()
  b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

function G.ButtonApply()
  if OctoHarvestDB and OctoHarvestDB.button then place(); b:Show() else b:Hide() end
end

b:SetScript("OnEnter", function()
  GameTooltip:SetOwner(this, "ANCHOR_LEFT")
  GameTooltip:SetText("OctoHarvest", 1, 1, 1)
  GameTooltip:AddLine("Click to open. Drag to move.", 0.59, 0.63, 0.71)
  GameTooltip:Show()
end)
b:SetScript("OnLeave", function() GameTooltip:Hide() end)
b:SetScript("OnMouseDown", function() this.icon:SetPoint("CENTER", this, "CENTER", 0, 0) end)
b:SetScript("OnMouseUp", function() this.icon:SetPoint("CENTER", this, "CENTER", 0, 1) end)
b:SetScript("OnClick", function() G.ToggleWindow() end)
b:SetScript("OnDragStart", function()
  this:SetScript("OnUpdate", function()
    local mx, my = GetCursorPosition()
    local s = Minimap:GetEffectiveScale()
    local cx, cy = Minimap:GetCenter()
    if not cx then return end
    OctoHarvestDB.mm = math.floor(math.deg(math.atan2(my / s - cy, mx / s - cx)) + 0.5)
    place()
  end)
end)
b:SetScript("OnDragStop", function() this:SetScript("OnUpdate", nil) end)

b:Hide()
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function() G.ButtonApply() end)
