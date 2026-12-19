-- OctoHarvest: the window's look. Colours, fonts (Alegreya, OFL licence in art\ui\fonts) and rounded boxes:
-- every shape is a white texture tinted with SetVertexColor, corners from small pictures.
-- A font or corner picture that fails to load falls back to the game font or square corners, never a broken frame.
local G = OctoHarvest
local UI = {}
G.UI = UI
local DIR = "Interface\\AddOns\\OctoHarvest\\art\\ui\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function hex(h)
  return tonumber(string.sub(h, 1, 2), 16) / 255, tonumber(string.sub(h, 3, 4), 16) / 255, tonumber(string.sub(h, 5, 6), 16) / 255
end
UI.hex = hex
UI.C = { bg = "0c111b", panel = "131a28", line = "26304a", rowline = "1b2336", fg = "e4e8f1", muted = "97a0b5",
  epic = "b77cf0", gone = "5f6880", white = "ffffff", ok = "7cc487", bad = "de8a98" }
UI.FONT = { sc = DIR .. "fonts\\AlegreyaSC-Bold.ttf", sans = DIR .. "fonts\\AlegreyaSans-Regular.ttf",
  sansB = DIR .. "fonts\\AlegreyaSans-Bold.ttf" }

function UI.Text(parent, font, size, color)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  if not fs:SetFont(UI.FONT[font] or UI.FONT.sans, size) then fs:SetFont("Fonts\\FRIZQT__.TTF", size) end
  fs:SetTextColor(hex(color or UI.C.fg))
  fs:SetJustifyH("LEFT")
  fs:SetShadowOffset(0, 0)
  fs:SetHeight(math.ceil(size) + 4)    -- font size + 4, so no letter is cut
  return fs
end

local function tex(f, layer, color)
  local t = f:CreateTexture(nil, layer)
  t:SetTexture(WHITE)
  t:SetVertexColor(hex(color))
  return t
end
local P2 = { [8] = 16, [10] = 32, [12] = 32 }
local function corner(f, layer, file, r, q, color)
  local t = f:CreateTexture(nil, layer)
  if not t:SetTexture(DIR .. file) then t:Hide(); return nil end
  local p = P2[r] or 32
  local a, b = r / p, 2 * r / p
  if q == "TL" then t:SetTexCoord(0, a, 0, a) elseif q == "TR" then t:SetTexCoord(a, b, 0, a)
  elseif q == "BL" then t:SetTexCoord(0, a, a, b) else t:SetTexCoord(a, b, a, b) end
  t:SetWidth(r); t:SetHeight(r)
  local pt = q == "TL" and "TOPLEFT" or q == "TR" and "TOPRIGHT" or q == "BL" and "BOTTOMLEFT" or "BOTTOMRIGHT"
  t:SetPoint(pt, f, pt, 0, 0)
  t:SetVertexColor(hex(color))
  return t
end

-- a rounded box on frame f: o = { r = 8/10/12, fill = hex, line = hex }. Returns :SetFill / :SetLine.
function UI.Box(f, o)
  local r = o.r or 0
  local h = { fills = {}, lines = {} }
  local ef = f
  if o.line then
    ef = CreateFrame("Frame", nil, f); ef:SetAllPoints(f)
    ef:SetFrameLevel((f:GetFrameLevel() or 1) + 2)
  end
  local cf, cl, round = {}, {}, r > 0
  if round then
    for _, q in ipairs({ "TL", "TR", "BL", "BR" }) do
      if o.fill then local t = corner(f, "BACKGROUND", "fill" .. r .. ".tga", r, q, o.fill); if t then cf[q] = t else round = false end end
      if o.line then local t = corner(ef, "OVERLAY", "ring" .. r .. ".tga", r, q, o.line); if t then cl[q] = t else round = false end end
    end
    if not round then
      for _, t in pairs(cf) do t:Hide() end; for _, t in pairs(cl) do t:Hide() end
      cf, cl = {}, {}
    end
  end
  local R = round and r or 0
  if o.fill then
    local c = tex(f, "BACKGROUND", o.fill); c:SetPoint("TOPLEFT", f, "TOPLEFT", R, 0); c:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -R, 0)
    table.insert(h.fills, c)
    if R > 0 then
      local l = tex(f, "BACKGROUND", o.fill); l:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -R); l:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, R); l:SetWidth(R)
      local rr = tex(f, "BACKGROUND", o.fill); rr:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -R); rr:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, R); rr:SetWidth(R)
      table.insert(h.fills, l); table.insert(h.fills, rr)
    end
    for _, t in pairs(cf) do table.insert(h.fills, t) end
  end
  if o.line then
    -- 1 px edge: a 3 px strip with the line in its middle row, so a scaled window never drops the row
    local function edge(side)
      local horiz = side == "T" or side == "B"
      local t = ef:CreateTexture(nil, "OVERLAY")
      local strip = t:SetTexture(DIR .. (horiz and "edgeh.tga" or "edgev.tga"))
      if not strip then t:SetTexture(WHITE) end
      t:SetVertexColor(hex(o.line))
      local th, d = strip and 3 or 1, strip and 1 or 0
      if strip then if horiz then t:SetTexCoord(0, 1, 0, 0.375) else t:SetTexCoord(0, 0.375, 0, 1) end end
      if side == "T" then t:SetPoint("TOPLEFT", ef, "TOPLEFT", R, d); t:SetPoint("TOPRIGHT", ef, "TOPRIGHT", -R, d); t:SetHeight(th)
      elseif side == "B" then t:SetPoint("BOTTOMLEFT", ef, "BOTTOMLEFT", R, -d); t:SetPoint("BOTTOMRIGHT", ef, "BOTTOMRIGHT", -R, -d); t:SetHeight(th)
      elseif side == "L" then t:SetPoint("TOPLEFT", ef, "TOPLEFT", -d, -R); t:SetPoint("BOTTOMLEFT", ef, "BOTTOMLEFT", -d, R); t:SetWidth(th)
      else t:SetPoint("TOPRIGHT", ef, "TOPRIGHT", d, -R); t:SetPoint("BOTTOMRIGHT", ef, "BOTTOMRIGHT", d, R); t:SetWidth(th) end
      table.insert(h.lines, t)
    end
    edge("T"); edge("B"); edge("L"); edge("R")
    for _, t in pairs(cl) do table.insert(h.lines, t) end
  end
  function h:SetFill(c) for _, t in ipairs(self.fills) do t:SetVertexColor(hex(c)) end end
  function h:SetLine(c) for _, t in ipairs(self.lines) do t:SetVertexColor(hex(c)) end end
  return h
end

-- Bring an OctoCore window to the front, whole. All OctoCore windows (OctoHarvest, OctoRings) share the DIALOG layer;
-- inside a layer the game draws by frame level, so two open windows used to mix their parts (one window's switches
-- showing through the other's background). Every window registers in the shared OctoCoreWindows list; the one opened
-- or clicked is moved, with all its parts, above every other open one. Parts keep their order inside the window.
local function levels(f, out)
  out[f] = f:GetFrameLevel() or 1
  local kids = { f:GetChildren() }
  for i = 1, table.getn(kids) do levels(kids[i], out) end
  return out
end
local function moveTo(f, base)
  local old = levels(f, {})
  local d = base - old[f]
  local top = base
  f:SetFrameLevel(base)                              -- the window first, then each part at its own place
  for part, l in pairs(old) do
    if part ~= f then part:SetFrameLevel(l + d) end
    if l + d > top then top = l + d end
  end
  return top
end
function UI.Raise(win)
  OctoCoreWindows = OctoCoreWindows or {}
  local known = false
  for i = 1, table.getn(OctoCoreWindows) do if OctoCoreWindows[i] == win then known = true end end
  if not known then tinsert(OctoCoreWindows, win) end
  local level = 10
  for i = 1, table.getn(OctoCoreWindows) do
    local w = OctoCoreWindows[i]
    if w ~= win and w:IsShown() then level = moveTo(w, level) + 1 end
  end
  moveTo(win, level)
end

-- 36 x 20 On/Off switch: purple pill with the knob right when on, grey with the knob left when off
function UI.Switch(parent, onClick)
  local t = CreateFrame("Button", nil, parent)
  t:SetWidth(36); t:SetHeight(20)
  t.onF = CreateFrame("Frame", nil, t); t.onF:SetAllPoints(t); UI.Box(t.onF, { r = 10, fill = UI.C.epic })
  t.offF = CreateFrame("Frame", nil, t); t.offF:SetAllPoints(t); UI.Box(t.offF, { r = 10, fill = UI.C.line })
  t.knob = CreateFrame("Frame", nil, t); t.knob:SetWidth(16); t.knob:SetHeight(16)
  t.knob:SetFrameLevel((t:GetFrameLevel() or 1) + 4)
  UI.Box(t.knob, { r = 8, fill = UI.C.white })
  function t:SetPicked(on)
    self.on = on and true or false
    if self.on then self.onF:Show(); self.offF:Hide() else self.onF:Hide(); self.offF:Show() end
    self.knob:ClearAllPoints()
    if self.on then self.knob:SetPoint("RIGHT", t, "RIGHT", -2, 0) else self.knob:SetPoint("LEFT", t, "LEFT", 2, 0) end
  end
  t:SetScript("OnClick", function() if onClick then onClick(not this.on) end end)
  t:SetPicked(false)
  return t
end
