-- machines.lua -- example machines for the general synthesizer.
-- Each machine is a table { instructions = {...}, run = function }.
-- One generic interpreter (`run`) serves all machines; a machine is just a
-- choice of instruction space (the "language" parameter).

local M = {}

-- bit ops (pure Lua 5.1, 8-bit) -- used by the xorshift machine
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

-- generic interpreter: accumulator + arithmetic/bit ops + control flow + emit
local function run(program, target, stepBound)
  local d, pc, steps = 0, 1, 0
  local out, outLen = {}, 0
  local tlen = target and #target or 0
  while pc >= 1 and pc <= #program do
    steps = steps + 1
    if steps > stepBound then return nil end
    local ins = program[pc]
    local op = ins[1]
    if op == "set" then
      d = ins[2] % 256; pc = pc + 1
    elseif op == "inc" then
      d = (d + 1) % 256; pc = pc + 1
    elseif op == "dec" then
      d = (d - 1) % 256; pc = pc + 1
    elseif op == "emit" then
      outLen = outLen + 1
      if target and outLen > tlen then return nil end
      if target and target:byte(outLen) ~= d then return nil end
      out[outLen] = string.char(d); pc = pc + 1
    elseif op == "jnz" then
      if d ~= 0 then pc = pc + ins[2] else pc = pc + 1 end
    elseif op == "jlt" then
      if d < ins[2] then pc = pc + ins[3] else pc = pc + 1 end
    elseif op == "xorl" then
      d = bxor(d, bshl(d, ins[2])); pc = pc + 1
    elseif op == "xorr" then
      d = bxor(d, bshr(d, ins[2])); pc = pc + 1
    elseif op == "halt" then
      break
    else
      return nil
    end
  end
  return table.concat(out)
end

-- countdown machine: set/dec/emit/jnz/halt
--   finds "set N; dec; emit; jnz -2" for target N-1, ..., 0
function M.countdown(maxVal, maxBack)
  local ins = {}
  for v = 0, maxVal do ins[#ins + 1] = {"set", v} end
  ins[#ins + 1] = {"dec"}
  ins[#ins + 1] = {"emit"}
  for k = -maxBack, -1 do ins[#ins + 1] = {"jnz", k} end
  ins[#ins + 1] = {"halt"}
  return { instructions = ins, run = run }
end

-- countup machine: emit/inc/jlt/halt
--   finds "emit; inc; jlt N+1 -2" for target 0, ..., N
function M.countup(maxVal, maxBack)
  local ins = {}
  ins[#ins + 1] = {"emit"}
  ins[#ins + 1] = {"inc"}
  for v = 1, maxVal + 1 do
    for k = -maxBack, -1 do
      ins[#ins + 1] = {"jlt", v, k}
    end
  end
  ins[#ins + 1] = {"halt"}
  return { instructions = ins, run = run }
end

-- xorshift machine: set/xorl/xorr/emit/halt (bit manipulation; no loop in v1)
function M.xorshift(seeds, shifts)
  local ins = {}
  for _, s in ipairs(seeds) do ins[#ins + 1] = {"set", s} end
  for _, a in ipairs(shifts) do ins[#ins + 1] = {"xorl", a} end
  for _, b in ipairs(shifts) do ins[#ins + 1] = {"xorr", b} end
  ins[#ins + 1] = {"emit"}
  ins[#ins + 1] = {"halt"}
  return { instructions = ins, run = run }
end

return M
