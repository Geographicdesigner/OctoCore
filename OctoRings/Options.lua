-- OctoRings: settings window (/or). Three cards: Target, Around you, You. Each row: the ring's name, its colour
-- (click to pick another), its opacity (- and +) and an On/Off switch. Nearby mobs' rings use the target aggro ring's
-- colour and opacity; their row has the distance instead (typed, in yards). "Reset to default" puts back the colours,
-- opacity and distance (not the switches). Everything works at once, no reload.
local G = OctoRings
local UI = G.UI
local C = UI.C
local W, PAD, ROW, HEAD = 440, 16, 34, 36
local CARDS = { "Target", "Around you", "You" }
local win

-- small - / + button
local function stepButton(parent, sign, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth(18); b:SetHeight(20)
  b.t = UI.Text(b, "sansB", 16, C.muted)
  b.t:SetPoint("CENTER", b, "CENTER", 0, 1); b.t:SetJustifyH("CENTER"); b.t:SetText(sign)
  b:SetScript("OnEnter", function() this.t:SetTextColor(UI.hex(C.fg)) end)
  b:SetScript("OnLeave", function() this.t:SetTextColor(UI.hex(C.muted)) end)
  b:SetScript("OnClick", function() if win then UI.Raise(win) end; onClick() end)
  return b
end

-- "-  value  +" control; returns the frame, with :SetValueText(text)
local function stepper(parent, width, onStep)
  local s = CreateFrame("Frame", nil, parent)
  s:SetWidth(width); s:SetHeight(20)
  s.minus = stepButton(s, "-", function() onStep(-1) end)
  s.minus:SetPoint("LEFT", s, "LEFT", 0, 0)
  s.plus = stepButton(s, "+", function() onStep(1) end)
  s.plus:SetPoint("RIGHT", s, "RIGHT", 0, 0)
  s.v = UI.Text(s, "sans", 13, C.fg)
  s.v:SetJustifyH("CENTER")
  s.v:SetPoint("LEFT", s.minus, "RIGHT", 0, 0); s.v:SetPoint("RIGHT", s.plus, "LEFT", 0, 0)
  function s:SetValueText(t) self.v:SetText(t) end
  return s
end

local function pickColour(d)
  local L = G.Layer(d.key)
  local old = L.col
  local c = L.col or d.show
  ColorPickerFrame.hasOpacity = false
  ColorPickerFrame.opacityFunc = nil
  ColorPickerFrame.func = function()
    local r, g, b = ColorPickerFrame:GetColorRGB()
    L.col = { r, g, b }
    G.Changed(); G.RefreshWindow()
  end
  ColorPickerFrame.cancelFunc = function()
    L.col = old
    G.Changed(); G.RefreshWindow()
  end
  ColorPickerFrame:SetColorRGB(c[1], c[2], c[3])
  ColorPickerFrame:Hide()
  ShowUIPanel(ColorPickerFrame)
end

local function card(parent, title, y, rows)
  local c = CreateFrame("Frame", nil, parent)
  c:SetWidth(W - 2 * PAD); c:SetHeight(HEAD + rows * ROW + 6)
  c:SetPoint("TOPLEFT", parent, "TOPLEFT", PAD, y)
  UI.Box(c, { r = 10, fill = C.panel, line = C.line })
  local t = UI.Text(c, "sc", 15, C.fg)
  t:SetPoint("TOPLEFT", c, "TOPLEFT", 14, -10)
  t:SetText(title)
  return c
end

local function rowFrame(parent, i)
  local r = CreateFrame("Frame", nil, parent)
  r:SetWidth(W - 2 * PAD - 16); r:SetHeight(ROW)
  r:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, -HEAD - (i - 1) * ROW)
  if i > 1 then
    local l = r:CreateTexture(nil, "BORDER"); l:SetTexture("Interface\\Buttons\\WHITE8X8")
    l:SetVertexColor(UI.hex(C.rowline)); l:SetHeight(1)
    l:SetPoint("TOPLEFT", r, "TOPLEFT", 6, 0); l:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, 0)
  end
  return r
end

-- a box to type the distance in (whole yards, 0 to NEAR_MAX); Enter or clicking away saves it, Escape undoes
local function distanceBox(parent)
  local b = CreateFrame("EditBox", nil, parent)
  b:SetWidth(40); b:SetHeight(22)
  b:SetAutoFocus(false); b:SetNumeric(true); b:SetMaxLetters(2)
  b.editing = false
  if not b:SetFont(UI.FONT.sans, 13) then b:SetFont("Fonts\\FRIZQT__.TTF", 13) end
  b:SetTextColor(UI.hex(C.fg)); b:SetJustifyH("CENTER"); b:SetTextInsets(4, 4, 0, 0)
  b.box = UI.Box(b, { r = 8, fill = C.bg, line = C.line })
  local function save()
    local v = tonumber(b:GetText())
    if v then
      if v > G.NEAR_MAX then v = G.NEAR_MAX end
      OctoGearRingsDB = OctoGearRingsDB or {}
      OctoGearRingsDB.near = v
      G.Changed()
    end
    b:SetText(G.Near())
  end
  b:SetScript("OnEditFocusGained", function() UI.Raise(win); b.editing = true; b.box:SetLine(C.epic); b:HighlightText() end)
  b:SetScript("OnEditFocusLost", function() b.editing = false; b.box:SetLine(C.line); save() end)
  b:SetScript("OnEnterPressed", function() b:ClearFocus() end)
  b:SetScript("OnEscapePressed", function() b:SetText(G.Near()); b:ClearFocus() end)
  return b
end

local function layerRow(parent, i, d)
  local r = rowFrame(parent, i)
  r.kind = "layer"; r.d = d
  r.label = UI.Text(r, "sans", 14, C.fg)
  r.label:SetPoint("LEFT", r, "LEFT", 8, 0)
  r.label:SetText(d.name)
  r.sw = UI.Switch(r, function(on)
    UI.Raise(win)
    G.Layer(d.key).on = on and true or false
    G.Changed(); G.RefreshWindow()
  end)
  r.sw:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  if d.follows then   -- same colour and opacity as the ring it follows; its own setting is the distance
    r.yd = distanceBox(r)
    r.yd:SetPoint("RIGHT", r.sw, "LEFT", -14 - 24, 0)
    local u = UI.Text(r, "sans", 13, C.muted)
    u:SetPoint("LEFT", r.yd, "RIGHT", 6, 0); u:SetText("yd")
    return r
  end
  if d.idx then
    r.op = stepper(r, 76, function(dir)
      local L = G.Layer(d.key)
      local a = math.floor((L.a or 1) * 10 + 0.5) + dir
      if a < 1 then a = 1 elseif a > 10 then a = 10 end
      L.a = a / 10
      G.Changed(); G.RefreshWindow()
    end)
    r.op:SetPoint("RIGHT", r.sw, "LEFT", -14, 0)
  end
  r.colour = CreateFrame("Button", nil, r)
  r.colour:SetWidth(20); r.colour:SetHeight(20)
  r.colour:SetPoint("RIGHT", r, "RIGHT", -6 - 36 - 14 - 76 - 14, 0)
  r.swatch = r.colour:CreateTexture(nil, "ARTWORK")
  r.swatch:SetTexture("Interface\\Buttons\\WHITE8X8")
  r.swatch:SetPoint("TOPLEFT", r.colour, "TOPLEFT", 2, -2); r.swatch:SetPoint("BOTTOMRIGHT", r.colour, "BOTTOMRIGHT", -2, 2)
  r.edge = UI.Box(r.colour, { r = 0, line = C.line })
  r.colour:SetScript("OnEnter", function() r.edge:SetLine(C.fg) end)
  r.colour:SetScript("OnLeave", function() r.edge:SetLine(C.line) end)
  r.colour:SetScript("OnClick", function() UI.Raise(win); pickColour(d) end)
  return r
end

function G.RefreshWindow()
  if not win or not win:IsShown() then return end
  local all = not (OctoGearRingsDB and OctoGearRingsDB.off)
  win.all:SetPicked(all)
  for _, r in ipairs(win.rows) do
    if r.kind == "layer" then
      local L = G.Layer(r.d.key)
      r.sw:SetPicked(L.on)
      if r.d.follows then
        if not r.yd.editing then r.yd:SetText(G.Near()) end
      else
        local c = L.col or r.d.show
        r.swatch:SetVertexColor(c[1], c[2], c[3])
        if r.d.idx then r.op:SetValueText(math.floor((L.a or 1) * 100 + 0.5) .. "%") end
      end
      local a = (all and L.on) and 1 or 0.45
      r.label:SetAlpha(a)
    end
  end
  if not G.Mod() then
    win.status:SetText("|cffde8a98OctoCore mod not loaded:|r |cff97a0b5restart the game after installing it|r")
  elseif not G.ModNew() then
    win.status:SetText("|cff7cc487Mod loaded|r  |cff97a0b5Colours and opacity need the newer OctoCore mod|r")
  else
    win.status:SetText("|cff7cc487Mod loaded|r")
  end
end

local function build()
  local n = { 0, 0, 0 }
  for _, d in ipairs(G.LAYERS) do n[d.card] = n[d.card] + 1 end
  local y, ys = -84, {}
  for k = 1, 3 do ys[k] = y; y = y - (HEAD + n[k] * ROW + 6) - 12 end
  win = CreateFrame("Frame", "OctoRingsWindow", UIParent)
  win:SetWidth(W); win:SetHeight(-y + 40)
  win:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
  win:SetFrameStrata("DIALOG")
  win:EnableMouse(true); win:SetMovable(true)
  win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", function() this:StartMoving() end)
  win:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
  win:SetClampedToScreen(true)
  tinsert(UISpecialFrames, "OctoRingsWindow")   -- Escape closes it
  UI.Box(win, { r = 12, fill = C.bg, line = C.line })

  local title = UI.Text(win, "sc", 18, C.fg)
  title:SetPoint("TOPLEFT", win, "TOPLEFT", PAD + 2, -14)
  title:SetText("OctoRings")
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

  -- master switch
  local allLabel = UI.Text(win, "sans", 14, C.fg)
  allLabel:SetPoint("TOPLEFT", win, "TOPLEFT", PAD + 2, -52)
  allLabel:SetText("Show all rings and arrows")
  win.all = UI.Switch(win, function(on)
    UI.Raise(win)
    OctoGearRingsDB = OctoGearRingsDB or {}
    OctoGearRingsDB.off = not on
    G.Changed(); G.RefreshWindow()
  end)
  win.all:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD - 14, -50)

  win.rows = {}
  local cards = {}
  for k = 1, 3 do cards[k] = card(win, CARDS[k], ys[k], n[k]) end
  -- column labels on the first card's title line
  local heads = { { "OPACITY", -6 - 36 - 14 - 38 }, { "COLOUR", -6 - 36 - 14 - 76 - 14 - 10 } }
  for _, h in ipairs(heads) do
    local t = UI.Text(cards[1], "sansB", 12, C.muted)
    t:SetJustifyH("CENTER"); t:SetWidth(70)
    t:SetPoint("CENTER", cards[1], "TOPRIGHT", h[2] - 8, -20)
    t:SetText(h[1])
  end
  local count = { 0, 0, 0 }
  for _, d in ipairs(G.LAYERS) do
    count[d.card] = count[d.card] + 1
    tinsert(win.rows, layerRow(cards[d.card], count[d.card], d))
  end

  local reset = CreateFrame("Button", nil, win)
  reset:SetWidth(108); reset:SetHeight(24)
  reset:SetPoint("TOPRIGHT", win, "TOPRIGHT", -40, -12)
  UI.Box(reset, { r = 8, fill = C.panel, line = C.epic })
  reset.t = UI.Text(reset, "sans", 12.5, C.epic)
  reset.t:SetPoint("CENTER", reset, "CENTER", 0, 0); reset.t:SetJustifyH("CENTER")
  reset.t:SetText("Reset to default")
  reset:SetScript("OnClick", function()
    UI.Raise(win)
    for _, d in ipairs(G.LAYERS) do local L = G.Layer(d.key); L.col = nil; L.a = 1 end
    OctoGearRingsDB = OctoGearRingsDB or {}
    OctoGearRingsDB.near = nil
    G.Changed(); G.RefreshWindow()
  end)

  local hint = UI.Text(win, "sans", 13, C.muted)
  hint:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD + 2, 30)
  hint:SetText("Nearby mobs show within this many yards of their aggro range (0 to 30).")
  win.status = UI.Text(win, "sans", 13, C.muted)
  win.status:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", PAD + 2, 10)
  win:SetScript("OnShow", function() UI.Raise(win); G.RefreshWindow() end)
  win:SetScript("OnMouseDown", function() UI.Raise(win) end)   -- a click brings it in front of the other OctoCore window
  win:Hide()
end

function G.ToggleWindow()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end

SLASH_OCTORINGS1 = "/or"
SLASH_OCTORINGS2 = "/octorings"
SlashCmdList["OCTORINGS"] = function(msg)
  G.ToggleWindow()
end
