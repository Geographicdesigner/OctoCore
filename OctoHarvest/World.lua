-- OctoHarvest: a pointer over each node you can gather, in the world: the node's icon in a gold frame with a point
-- under it, aimed at the node. Nearer = bigger (44 px up close, 14 px far). Right next to it, it fades so it never
-- covers what you are picking. Drawn on the screen layer: shows over things in front.
-- OctoCam() gives the camera (position, 3x3 matrix, field of view, aspect, near); the forward row is found from where
-- the camera looks (at you), and the game's own projection turns a world point into screen pixels. It is kept, so
-- pointers stay steady; it is looked for again only if another row points at you clearly better, twice in a row (it could be
-- found wrong on arrival by zeppelin, and the pointers then followed the camera's tilt).
local G = OctoHarvest
local ART = "Interface\\AddOns\\OctoHarvest\\art\\pin"
local TIP = 88 / 128                     -- the pointer's tip in the picture (from the top)
local RADIANS = math.abs(math.sin(math.pi / 2) - 1) < 1e-6
local function tan(x) if RADIANS then return math.tan(x) end return math.tan(math.deg(x)) end

local f = CreateFrame("Frame", nil, WorldFrame)
f:SetFrameStrata("BACKGROUND")
f:SetAllPoints(WorldFrame)
local pool, shown = {}, 0

-- ---- camera ----
local lay
local tick, miss = 0, 0
local m = {}
local function vec(col, i)
  if col then return m[i], m[i + 3], m[i + 6] end
  local k = (i - 1) * 3
  return m[k + 1], m[k + 2], m[k + 3]
end
local C = {}   -- camera this frame: x y z, forward F, right R, up U, tn, W, H, near
local function camera()
  local fov, asp
  C.x, C.y, C.z, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], fov, asp, C.near = OctoCam()
  if not C.x then return false end
  tick = tick + 1
  if lay and math.mod(tick, 15) == 0 then   -- every 15 frames: is another row clearly better than the kept one?
    local px, py, pz = OctoUnitPos("player")
    if px then
      local dx, dy, dz = px - C.x, py - C.y, pz + 1.5 - C.z
      local d = math.sqrt(dx * dx + dy * dy + dz * dz)
      if d >= 2 then
        local x, y, z = vec(lay.col, lay.i)
        local kept, best = lay.sign * (x * dx + y * dy + z * dz) / d, -2
        for k = 0, 1 do
          for i = 1, 3 do
            x, y, z = vec(k == 1, i)
            local dot = math.abs(x * dx + y * dy + z * dz) / d
            if dot > best then best = dot end
          end
        end
        if best - kept > 0.15 then miss = miss + 1 else miss = 0 end
        if miss >= 2 then lay, miss = nil, 0 end   -- found again just below
      end
    end
  end
  if not lay then
    local px, py, pz = OctoUnitPos("player")
    if not px then return false end
    local dx, dy, dz = px - C.x, py - C.y, pz + 1.5 - C.z
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    if d < 2 then return false end   -- first person: wait for a normal camera
    local best, bl = 0.9, nil
    for _, col in ipairs({ false, true }) do
      for i = 1, 3 do
        local x, y, z = vec(col, i)
        local dot = (x * dx + y * dy + z * dz) / d
        if dot > best then best, bl = dot, { col = col, i = i, sign = 1 } end
        if -dot > best then best, bl = -dot, { col = col, i = i, sign = -1 } end
      end
    end
    if not bl then return false end
    lay = bl
  end
  local Fx, Fy, Fz = vec(lay.col, lay.i)
  Fx, Fy, Fz = Fx * lay.sign, Fy * lay.sign, Fz * lay.sign
  local rl = math.sqrt(Fx * Fx + Fy * Fy)
  if rl < 1e-4 then return false end
  C.Fx, C.Fy, C.Fz = Fx, Fy, Fz
  C.Rx, C.Ry = Fy / rl, -Fx / rl                                   -- right = forward x up (no roll)
  C.Ux, C.Uy, C.Uz = C.Ry * Fz, -C.Rx * Fz, C.Rx * Fy - C.Ry * Fx    -- up = right x forward
  C.W, C.H = f:GetWidth(), f:GetHeight()
  if not asp or asp < 0.5 or asp > 4 then asp = C.W / C.H end
  if not fov or fov < 0.3 or fov > 3.2 then return false end
  C.tn = tan(0.5 * fov / math.sqrt(1 + asp * asp))
  C.near = (C.near and C.near > 0) and C.near or 0.2
  return true
end

local function project(x, y, z)   -- world point -> f's coordinates (from bottom left), nil when behind the camera
  local dx, dy, dz = x - C.x, y - C.y, z - C.z
  local zf = dx * C.Fx + dy * C.Fy + dz * C.Fz
  if zf < C.near then return nil end
  local xr = dx * C.Rx + dy * C.Ry
  local yu = dx * C.Ux + dy * C.Uy + dz * C.Uz
  return (xr / (zf * (C.W / C.H) * C.tn) + 1) * 0.5 * C.W, (yu / (zf * C.tn) + 1) * 0.5 * C.H
end

-- ---- pointers ----
local function newPin()
  local p = CreateFrame("Frame", nil, f)
  p.icon = p:CreateTexture(nil, "ARTWORK")
  p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  p.pin = p:CreateTexture(nil, "OVERLAY")
  p.pin:SetTexture(ART)
  p.pin:SetAllPoints(p)
  p.lf = CreateFrame("Frame", nil, p)        -- locked chests: the game's padlock on the frame's corner, above it
  p.lf:SetAllPoints(p)
  p.lock = p.lf:CreateTexture(nil, "OVERLAY")
  p.lock:SetTexture(G.LOCK_BADGE)
  return p
end

local order = {}
local function byFar(a, b) return a.d > b.d end   -- far first, so near pointers lie on top

local function draw()
  local n = 0
  if G.On("world") and G.nlive > 0 and camera() then
    local px, py, pz = OctoUnitPos("player")
    if px then
      for i = 1, G.nlive do
        local e = G.live[i]
        if e.ok then
          n = n + 1
          local dx, dy, dz = e.x - px, e.y - py, e.z - pz
          e.d = math.sqrt(dx * dx + dy * dy + dz * dz)
          order[n] = e
        end
      end
      for i = n + 1, table.getn(order) do order[i] = nil end
      table.sort(order, byFar)
    end
  end
  local used = 0
  local base = f:GetFrameLevel() + 1
  for i = 1, n do
    local e = order[i]
    local sx, sy = project(e.x, e.y, e.z + (G.HEIGHT[e.kind] or 0.8))
    if sx and sx > -60 and sx < C.W + 60 and sy > -60 and sy < C.H + 120 then
      used = used + 1
      local p = pool[used]
      if not p then p = newPin(); pool[used] = p end
      local plate = math.max(14, math.min(44, 110 / math.sqrt(math.max(e.d, 1))))
      local w = plate * 64 / 52                     -- the frame spans 52 of the picture's 64 px
      local h = w * 2
      p:SetWidth(w); p:SetHeight(h)
      p:ClearAllPoints()
      p:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", sx - w / 2, sy - (1 - TIP) * h)
      p:SetFrameLevel(base + 2 * i); p.lf:SetFrameLevel(base + 2 * i + 1)
      p.icon:ClearAllPoints()
      p.icon:SetPoint("TOPLEFT", p, "TOPLEFT", w * 10 / 64, -h * 8 / 128)
      p.icon:SetPoint("BOTTOMRIGHT", p, "TOPLEFT", w * 54 / 64, -h * 52 / 128)
      p.icon:SetTexture(e.icon)
      if e.kind == "lock" then
        p.lock:SetWidth(w * 0.32); p.lock:SetHeight(w * 0.32)
        p.lock:ClearAllPoints(); p.lock:SetPoint("CENTER", p, "TOPLEFT", w * 50 / 64, -h * 48 / 128)
        p.lock:Show()
      else p.lock:Hide() end
      local a = 1
      if e.d < 4 then a = 0.35 + 0.65 * math.max(0, (e.d - 2) / 2) end
      p:SetAlpha(a)
      p:Show()
    end
  end
  for i = used + 1, shown do pool[i]:Hide() end
  shown = used
end

f:SetScript("OnUpdate", function()
  if not OctoHarvestDB or not G.Mod() or not OctoCam then
    if shown > 0 then for i = 1, shown do pool[i]:Hide() end; shown = 0 end
    return
  end
  draw()
end)
