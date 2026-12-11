-- the opening: rain in the night over the forest. The drops that fall
-- where the title is stay there, and it fills up drop by drop; lightning
-- shows the trees for an instant, the rain passes, dawn lights the sky
-- behind the canopy, the sun comes up and parrots cross it. Silent; any
-- key skips it.

local Title = include("lib/title")

local S = {}

S.DUR = 3.3
local WORD = "rainforest"
local SC = 2
local TY = 6                          -- the title's ascender line
local FALL = 160                      -- a drop's speed, px a second
local SLANT = 0.22                    -- the rain leans with the wind
local LAND0, LAND1 = 0.25, 1.5        -- the title's drops land between these
local FLASHES = { { 0.62, 0.67 }, { 0.73, 0.77 } }
local DRY0, DRY1 = 1.5, 2.1           -- the rain passes
local DAWN0, DAWN1 = 1.3, 2.6
local SUN0, SUN1 = 1.7, 3.1
local SUN_X = 90
local BIRDS0 = 1.85
local HORIZON = 48
local SUB0 = 2.35

local function ease(x) x = util.clamp(x, 0, 1); return 1 - (1 - x) ^ 3 end
local function smooth(x) x = util.clamp(x, 0, 1); return x * x * (3 - 2 * x) end
local function lv(x) return util.clamp(math.floor(x + 0.5), 0, 15) end

-- the same scatter every time
local function hash(i, k)
  local h = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
  return h - math.floor(h)
end

-- the canopy's edge against the sky, every two pixels, from round crowns
local function edge(trees)
  local out = {}
  for x = 0, 128, 2 do
    local y = 64
    for _, c in ipairs(trees) do
      local d = x - c[1]
      if math.abs(d) < c[3] then y = math.min(y, c[2] - math.sqrt(c[3] * c[3] - d * d)) end
    end
    out[#out + 1] = y
  end
  return out
end

local cells, x0, near, far
local function layout()
  if cells then return end
  cells = Title.cell_list(WORD, SC)
  x0 = math.floor(64 - Title.cells(WORD) * SC / 2)
  for n, c in ipairs(cells) do c.t = LAND0 + hash(n, 1) * (LAND1 - LAND0) end
  -- near crowns, and one tall tree rising above them; far ones behind
  local trees = { { 24, 37, 10 } }
  for i = 0, 10 do
    trees[#trees + 1] = { i * 13 - 3 + hash(i, 4) * 8, 47 + hash(i, 5) * 5, 8 + hash(i, 6) * 6 }
  end
  near = edge(trees)
  trees = {}
  for i = 0, 13 do
    trees[#trees + 1] = { i * 10 + hash(i, 7) * 6, 42 + hash(i, 8) * 3, 5 + hash(i, 9) * 4 }
  end
  far = edge(trees)
end

local function silhouette(tops)
  screen.move(0, 64)
  for i, y in ipairs(tops) do screen.line((i - 1) * 2, y) end
  screen.line(128, 64)
  screen.close()
  screen.fill()
end

-- how much a lightning flash lights the sky
local function flash(t)
  for _, f in ipairs(FLASHES) do
    if t >= f[1] and t < f[2] then return 1 end
  end
  return 0
end

-- a palm above the canopy: its trunk and its fronds, black on the sky
local function palm(t)
  local x, y = 109, 35
  screen.level(0)
  screen.line_width(2)
  screen.move(113, 50)
  screen.curve(112, 44, 110, 39, x, y)
  screen.stroke()
  screen.line_width(1)
  for k, a in ipairs({ -2.9, -2.35, -1.75, -1.15, -0.55, 0.05 }) do
    local sway = math.sin(t * 1.3 + k) * 0.05
    local c, s = math.cos(a + sway), math.sin(a + sway)
    screen.move(x, y)
    screen.curve(x + c * 4, y + s * 4, x + c * 8, y + s * 8 + 1, x + c * 10, y + s * 10 + 4)
    screen.stroke()
  end
end

local function bird(x, y, flap)
  screen.move(x - 3, y - 2 * flap - 0.5)
  screen.line(x, y)
  screen.line(x + 3, y - 2 * flap - 0.5)
  screen.stroke()
  -- the long tail of a parrot, behind it
  screen.move(x, y)
  screen.line(x - 4, y + 1)
  screen.stroke()
end

function S.draw(t)
  layout()
  screen.clear()
  screen.aa(0)
  screen.line_width(1)
  local fade = util.clamp((S.DUR - t) / 0.4, 0, 1)
  local dawn = smooth((t - DAWN0) / (DAWN1 - DAWN0))
  local fl = flash(t)
  local wet = 1 - smooth((t - DRY0) / (DRY1 - DRY0))
  -- the sky: lit from below at dawn, all at once by a flash
  for y = 0, HORIZON, 4 do
    local l = math.max(dawn * (1 + 6 * (y / HORIZON) ^ 1.5), fl * (8 - y / 8))
    if l >= 0.5 then
      screen.level(lv(l * fade))
      screen.rect(0, y, 128, 4)
      screen.fill()
    end
  end
  -- the sun, coming up behind the trees
  if t > SUN0 then
    local u = smooth((t - SUN0) / (SUN1 - SUN0))
    local y = 52 - 18 * u
    screen.level(lv((5 + 4 * u) * fade))
    screen.move(SUN_X + 7, y)
    screen.circle(SUN_X, y, 7)
    screen.fill()
    screen.level(lv(15 * fade))
    screen.move(SUN_X + 4, y)
    screen.circle(SUN_X, y, 4)
    screen.fill()
  end
  -- the canopy: the far trees grey with the light, the near ones black
  screen.level(lv((2.5 * dawn + 3 * fl) * fade))
  silhouette(far)
  screen.level(0)
  silhouette(near)
  palm(t)
  -- parrots crossing at first light
  if t > BIRDS0 then
    screen.level(0)
    for k = 0, 2 do
      local a = t - BIRDS0 - k * 0.1
      local x = -8 + a * 105 - k * 4
      if x > -8 and x < 136 then
        bird(x, 28.5 + k * 1.2 + math.sin(a * 3 + k), math.sin(t * 20 + k * 2))
      end
    end
  end
  -- the rain, in front of all of it, passing: fewer and fewer drops (a
  -- dimmed one would be darker than the dawn behind it)
  for i = 1, 40 do
    if hash(i, 6) < wet then
      local x = hash(i, 2) * 150 - 15
      local y = (hash(i, 3) * 80 + t * FALL * (0.75 + 0.5 * hash(i, 4))) % 80 - 10
      local len = 3 + hash(i, 5) * 3
      screen.level(lv((3 + 5 * hash(i, 7)) * fade))
      screen.move(x + y * SLANT, y)
      screen.line(x + (y - len) * SLANT, y - len)
      screen.stroke()
    end
  end
  -- the title: its drops fall in with the rain, and stay
  for n, c in ipairs(cells) do
    local tx, ty = x0 + c[1], TY + c[2]
    local a = t - c.t
    if a < 0 then
      local y = ty + a * FALL
      if y > -6 then
        local x = tx + a * FALL * SLANT
        screen.level(lv(9 * fade))
        screen.move(x + 0.5, y)
        screen.line(x + 0.5 - 4 * SLANT, y - 4)
        screen.stroke()
      end
    else
      if a < 0.1 then
        -- a splash as it lands
        screen.level(lv(8 * fade))
        screen.rect(tx - 1, ty + SC - 1 - math.floor(a * 20), 1, 1)
        screen.rect(tx + SC, ty + SC - 1 - math.floor(a * 20), 1, 1)
        screen.fill()
      end
      screen.level(lv(15 * fade))
      screen.rect(tx, ty, SC, SC)
      screen.fill()
    end
  end
  -- the line under it
  if t > SUB0 then
    screen.font_face(1)
    screen.font_size(8)
    screen.level(lv(util.clamp((t - SUB0) / 0.35, 0, 1) * 10 * fade))
    screen.move(64, 63)
    screen.text_center("alive, from dawn to night")
  end
end

return S
