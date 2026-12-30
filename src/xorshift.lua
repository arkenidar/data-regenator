-- xorshift.lua -- recover an xor-shift generator from its output sequence by
-- solving for the GF(2)-linear map M (x_{i+1} = M * x_i). This is the "smart
-- proof": a derivation via linear algebra, not an enumeration.

-- ---- 8-bit ops (pure Lua 5.1) ----
local function band(a, b)
  local r, bit = 0, 1
  a, b = a % 256, b % 256
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + bit end
    a = math.floor(a / 2); b = math.floor(b / 2); bit = bit * 2
  end
  return r
end
local function bxor(a, b)
  local r, bit = 0, 1
  a, b = a % 256, b % 256
  while a > 0 or b > 0 do
    if (a % 2 == 1) ~= (b % 2 == 1) then r = r + bit end
    a = math.floor(a / 2); b = math.floor(b / 2); bit = bit * 2
  end
  return r
end
local function bshl(a, n) return (a * 2 ^ n) % 256 end
local function bshr(a, n) return math.floor(a / 2 ^ n) end
local function getbit(x, j) return math.floor(x / 2 ^ j) % 2 end

-- the xor-shift step:  x -> x ^ (x<<a) ^ (x>>b) ^ (x<<c)   (8-bit)
local function xor_shift(x, a, b, c)
  x = bxor(x, bshl(x, a))
  x = bxor(x, bshr(x, b))
  x = bxor(x, bshl(x, c))
  return x
end

-- ---- GF(2) linear algebra ----
local function popcount(x)
  local c = 0
  while x > 0 do c = c + x % 2; x = math.floor(x / 2) end
  return c
end

-- M * x, where M is 8 rows (bytes), x is a byte
local function matvec(M, x)
  local r = 0
  for i = 0, 7 do
    if popcount(band(M[i], x)) % 2 == 1 then r = r + 2 ^ i end
  end
  return r
end

-- invert an 8x8 matrix (rows given as bytes); nil if singular
local function gf2_invert(rows)
  local n = 8
  local aug = {}
  for r = 0, n - 1 do
    aug[r] = {}
    for c = 0, n - 1 do aug[r][c] = getbit(rows[r], c) end
    for c = 0, n - 1 do aug[r][n + c] = (r == c) and 1 or 0 end
  end
  for col = 0, n - 1 do
    local pivot = -1
    for r = col, n - 1 do
      if aug[r][col] == 1 then pivot = r; break end
    end
    if pivot < 0 then return nil end
    if pivot ~= col then aug[col], aug[pivot] = aug[pivot], aug[col] end
    for r = 0, n - 1 do
      if r ~= col and aug[r][col] == 1 then
        for c = 0, 2 * n - 1 do aug[r][c] = (aug[r][c] + aug[col][c]) % 2 end
      end
    end
  end
  local inv = {}
  for r = 0, n - 1 do
    local row = 0
    for c = 0, n - 1 do row = row + aug[r][n + c] * 2 ^ c end
    inv[r] = row
  end
  return inv
end

-- recover M such that M * x_i = x_{i+1} for all i (columns x_0..x_7 must be
-- linearly independent). Returns M as 8 rows, or nil if singular.
local function recover_map(seq)
  local A = {}
  for r = 0, 7 do
    local row = 0
    for c = 0, 7 do row = row + getbit(seq[c + 1], r) * 2 ^ c end
    A[r] = row
  end
  local Ainv = gf2_invert(A)
  if not Ainv then return nil end
  local M = {}
  for r = 0, 7 do
    local row = 0
    for j = 0, 7 do
      local s = 0
      for c = 0, 7 do
        s = (s + getbit(seq[c + 2], r) * getbit(Ainv[c], j)) % 2
      end
      row = row + s * 2 ^ j
    end
    M[r] = row
  end
  return M
end

-- ---- demo ----
local seed, a, b, c = 42, 1, 7, 3
local N = 32

local seq = {}
local s = seed
for i = 1, N do s = xor_shift(s, a, b, c); seq[i] = s end

print("true generator:   seed=" .. seed .. "  shifts=(" .. a .. "," .. b .. "," .. c .. ")")
print("sequence (first 16 of " .. N .. " bytes): " .. table.concat(seq, " ", 1, 16) .. " ...")
print()

local M = recover_map(seq)
if not M then
  print("recovery failed: x_0..x_7 not linearly independent (try another seed)")
  return
end

local ok = true
for i = 1, N - 1 do
  if matvec(M, seq[i]) ~= seq[i + 1] then ok = false; break end
end
print("1) recovered linear map M (solved, not enumerated):")
print("   M * x_i == x_{i+1} for all " .. (N - 1) .. " transitions: " .. tostring(ok))
print()

local fa, fb, fc
for ta = 1, 7 do
  for tb = 1, 7 do
    for tc = 1, 7 do
      local match = true
      for j = 0, 7 do
        if xor_shift(2 ^ j, ta, tb, tc) ~= matvec(M, 2 ^ j) then match = false; break end
      end
      if match then fa, fb, fc = ta, tb, tc; break end
    end
    if fa then break end
  end
  if fa then break end
end

if fa then
  print("2) recovered shifts: (" .. fa .. "," .. fb .. "," .. fc .. ")  [matched against the map]")
else
  print("2) shifts not recovered (M is not a standard 3-shift xorshift)")
end

local Minv = gf2_invert(M)
local rseed = Minv and matvec(Minv, seq[1])
print("3) recovered seed:   " .. tostring(rseed) .. "  (true seed was " .. seed .. ")")
print()

-- regenerate with the recovered generator and confirm end-to-end
local s2 = rseed
local match = (fa ~= nil) and (rseed ~= nil)
if match then
  for i = 1, N do
    s2 = xor_shift(s2, fa, fb, fc)
    if s2 ~= seq[i] then match = false; break end
  end
end
print("end-to-end: recovered generator reproduces the full sequence: " .. tostring(match))
