-- OctoHarvest: settings window (/oh or the minimap button). Three cards: Gathering (one row per kind: its icon, name, your skill, a switch),
-- World finds beside it (the same rows, with the zone instead of a skill) and Display under both (minimap icons, world pointers, player arrow, minimap button). Every switch works at once, no reload.
--   /oh          open or close the window
local G = OctoHarvest
local UI = G.UI
local C = UI.C
local PAD, ROW, GAP = 16, 34, 12
local CW = 348                 -- one card
local W = 2 * PAD + 2 * CW + GAP
local win

local DISPLAY = {
  { key = "minimap", label = "Icons on the minimap" },
  { key = "world", label = "Pointers in the world" },
  { key = "arrow", label = "Sharper player arrow" },
  { key = "button", label = "Minimap button" },
}

local function rowNote(key)
  if G.FIND_ZONE[key] then return G.FIND_ZONE[key], C.muted end
  local sname = G.SKILL_NAME[key]
  if not sname then return "Everyone", C.muted end
  local r = G.skill[key]
  if r then return sname .. " " .. r, C.muted end
  return "No " .. sname, C.gone
end

local function apply(key)
  if key == "arrow" and G.ArrowApply then G.ArrowApply() end
  if key == "button" and G.ButtonApply then G.ButtonApply() end
  G.Scan()
end

local function card(parent, title, x, y, w, rows)
  local c = CreateFrame("Frame", nil, parent)
  c:SetWidth(w); c:SetHeight(36 + rows * ROW + 6)
  c:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  UI.Box(c, { r = 10, fill = C.panel, line = C.line })
  local t = UI.Text(c, "sc", 15, C.fg)
  t:SetPoint("TOPLEFT", c, "TOPLEFT", 14, -10)
  t:SetText(title)
  return c
end

local function row(parent, i, key, label, icon, col)   -- col: 0 left, 1 right (cards over the whole width)
  local r = CreateFrame("Frame", nil, parent)
  r:SetWidth(CW - 16); r:SetHeight(ROW)
  r:SetPoint("TOPLEFT", parent, "TOPLEFT", 8 + (col or 0) * (CW + GAP), -36 - (i - 1) * ROW)
  if i > 1 then
    local l = r:CreateTexture(nil, "BORDER"); l:SetTexture("Interface\\Buttons\\WHITE8X8")
    l:SetVertexColor(UI.hex(C.rowline)); l:SetHeight(1)
    l:SetPoint("TOPLEFT", r, "TOPLEFT", 6, 0); l:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, 0)
  end
  local x = 8
  if icon then
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetWidth(20); r.icon:SetHeight(20)
    r.icon:SetPoint("LEFT", r, "LEFT", 8, 0)
    r.icon:SetTexture(icon); r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if key == "lock" then
      local lf = CreateFrame("Frame", nil, r); lf:SetAllPoints(r); lf:SetFrameLevel(r:GetFrameLevel() + 1)
      local b = lf:CreateTexture(nil, "OVERLAY"); b:SetTexture(G.LOCK_BADGE)
      b:SetWidth(11); b:SetHeight(11); b:SetPoint("BOTTOMRIGHT", r.icon, "BOTTOMRIGHT", 4, -3)
    end
    x = 38
  end
  r.label = UI.Text(r, "sans", 14, C.fg)
  r.label:SetPoint("LEFT", r, "LEFT", x, 0)
  r.label:SetText(label)
  r.sw = UI.Switch(r, function(on)
    OctoHarvestDB[key] = on and true or false
    UI.Raise(win)
    apply(key)
    G.RefreshWindow()
  end)
  r.sw:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  r.note = UI.Text(r, "sans", 13, C.muted)
  r.note:SetJustifyH("RIGHT")
  r.note:SetPoint("RIGHT", r.sw, "LEFT", -12, 0)
  r.key = key
  return r
end

function G.RefreshWindow()
  if not win or not win:IsShown() then return end
  for _, r in ipairs(win.rows) do
    r.sw:SetPicked(OctoHarvestDB[r.key])
    if r.isKind then
      local text, col = rowNote(r.key)
      r.note:SetText(text); r.note:SetTextColor(UI.hex(col))
      local have = (not G.SKILL_NAME[r.key]) or G.skill[r.key]
      local a = have and 1 or 0.45
      r.label:SetAlpha(a); r.icon:SetAlpha(a)
    elseif r.key == "arrow" then
      if G.ArrowReady then r.note:SetText("") else r.note:SetText("Needs patch-R"); r.note:SetTextColor(UI.hex(C.gone)) end
    end
  end
  local lines = 1
  if G.Mod() then
    local s = "|cff7cc487Mod loaded|r  |cff97a0b5" .. G.nlive .. " shown now|r"
    if G.modOld then s = s .. "\n|cff97a0b5Pools, locked chests and corpses need the newer OctoCore mod|r"; lines = 2 end
    win.status:SetText(s)
  else
    win.status:SetText("|cffde8a98OctoCore mod not loaded:|r |cff97a0b5restart the game after installing it|r")
  end
  -- the status takes the height of its lines; the hint sits above it and the window grows, so they never overlap
  win.status:SetHeight(17 * lines)
  win.hint:ClearAllPoints()
  win.hint:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD + 2, 13 + 17 * lines)
  win:SetHeight(win.baseH + 17 * (lines - 1))
end

local function build()
  local nk = math.max(table.getn(G.KINDS), table.getn(G.FINDS))
  local hG, hD = 36 + nk * ROW + 6, 36 + math.ceil(table.getn(DISPLAY) / 2) * ROW + 6
  win = CreateFrame("Frame", "OctoHarvestWindow", UIParent)
  win.baseH = 48 + hG + GAP + hD + 52
  win:SetWidth(W); win:SetHeight(win.baseH)
  win:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
  win:SetFrameStrata("DIALOG")
  win:EnableMouse(true); win:SetMovable(true)
  win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", function() this:StartMoving() end)
  win:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
  win:SetClampedToScreen(true)
  tinsert(UISpecialFrames, "OctoHarvestWindow")   -- Escape closes it
  UI.Box(win, { r = 12, fill = C.bg, line = C.line })

  local title = UI.Text(win, "sc", 18, C.fg)
  title:SetPoint("TOPLEFT", win, "TOPLEFT", PAD + 2, -14)
  title:SetText("OctoHarvest")
  local ver = UI.Text(win, "sans", 13, C.muted)
  ver:SetPoint("LEFT", title, "RIGHT", 8, -1)
  ver:SetText(G.VERSION)
  local close = CreateFrame("Button", nil, win)
  close:SetWidth(24); close:SetHeight(24)
  close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, -10)
  close.x = UI.Text(close, "sansB", 18, C.muted)
  close.x:SetPoint("CENTER", close, "CENTER", 0, 1); close.x:SetText("x")
  close:SetScript("OnEnter", function() this.x:SetTextColor(UI.hex(C.fg)) end)
  close:SetScript("OnLeave", function() this.x:SetTextColor(UI.hex(C.muted)) end)
  close:SetScript("OnClick", function() win:Hide() end)

  win.rows = {}
  local cg = card(win, "Gathering", PAD, -48, CW, nk)
  for i, kind in ipairs(G.KINDS) do
    local r = row(cg, i, kind, G.KIND_NAME[kind], G.KIND_ICON[kind])
    r.isKind = true
    tinsert(win.rows, r)
  end
  local cf = card(win, "World finds", PAD + CW + GAP, -48, CW, nk)
  for i, kind in ipairs(G.FINDS) do
    local r = row(cf, i, kind, G.KIND_NAME[kind], G.KIND_ICON[kind])
    r.isKind = true
    tinsert(win.rows, r)
  end
  local cd = card(win, "Display", PAD, -48 - hG - GAP, W - 2 * PAD, math.ceil(table.getn(DISPLAY) / 2))
  for i, d in ipairs(DISPLAY) do
    tinsert(win.rows, row(cd, math.ceil(i / 2), d.key, d.label, nil, math.mod(i + 1, 2)))
  end

  win.hint = UI.Text(win, "sans", 13, C.muted)
  win.hint:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD + 2, 30)
  win.hint:SetText("Gathering shows only with its skill. Chests and world finds: everyone.")
  win.status = UI.Text(win, "sans", 13, C.muted)
  win.status:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD + 2, 10)
  win.status:SetHeight(17); win.status:SetJustifyV("BOTTOM")
  win:SetScript("OnShow", function() UI.Raise(win); G.RefreshWindow() end)
  win:SetScript("OnMouseDown", function() UI.Raise(win) end)   -- a click brings it in front of the other OctoCore window
  win:Hide()   -- a new frame starts shown; hidden here so the first /oh opens it instead of closing it
end

function G.ToggleWindow()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end

SLASH_OCTOHARVEST1 = "/oh"
SLASH_OCTOHARVEST2 = "/octoharvest"
SlashCmdList["OCTOHARVEST"] = function(msg)
  G.ToggleWindow()
end
