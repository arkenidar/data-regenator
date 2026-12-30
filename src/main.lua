-- main.lua -- demo: the general synthesizer discovers countdown loops.

local synth = require("synth")

-- The "count" machine: one accumulator + arithmetic + control flow + emit.
local machine = {}

local instructions = {}
for v = 0, 8 do instructions[#instructions + 1] = {"set", v} end
instructions[#instructions + 1] = {"dec"}
instructions[#instructions + 1] = {"emit"}
for k = -4, -1 do instructions[#instructions + 1] = {"jnz", k} end
instructions[#instructions + 1] = {"halt"}
machine.instructions = instructions

function machine.run(program, target, stepBound)
  local d, pc, steps = 0, 1, 0
  local out, outLen = {}, 0
  local tlen = #target
  while pc >= 1 and pc <= #program do
    steps = steps + 1
    if steps > stepBound then return nil end
    local ins = program[pc]
    local op = ins[1]
    if op == "set" then
      d = ins[2]; pc = pc + 1
    elseif op == "dec" then
      d = (d - 1) % 256; pc = pc + 1
    elseif op == "emit" then
      outLen = outLen + 1
      if outLen > tlen then return nil end
      if target:byte(outLen) ~= d then return nil end
      out[outLen] = string.char(d)
      pc = pc + 1
    elseif op == "jnz" then
      if d ~= 0 then pc = pc + ins[2] else pc = pc + 1 end
    elseif op == "halt" then
      break
    else
      return nil
    end
  end
  return table.concat(out)
end

local function describe(program)
  local parts = {}
  for _, ins in ipairs(program) do
    if #ins == 2 then parts[#parts + 1] = ins[1] .. " " .. ins[2]
    else parts[#parts + 1] = ins[1] end
  end
  return table.concat(parts, "; ")
end

local function bytes(str)
  local t = {}
  for i = 1, #str do t[i] = tostring(str:byte(i)) end
  return table.concat(t, " ")
end

local function demo(target)
  local n = #target
  print(string.format("target (%d bytes): %s", n, bytes(target)))
  local t0 = os.clock()
  local program = synth.synthesize(machine, target, { sizeBound = 8 })
  local dt = os.clock() - t0
  if program then
    local unrolled = 2 * n  -- naive "set v; emit" per byte
    print(string.format("  reduced: %d -> %d instructions  (%s)",
      unrolled, #program, describe(program)))
    local out = machine.run(program, target, 100000)
    print("  verifies (lossless): " .. tostring(out == target))
    print(string.format("  search time: %.3f s", dt))
  else
    print(string.format("  not found within size bound (time %.3f s)", dt))
  end
  print()
end

demo(string.char(7, 6, 5, 4, 3, 2, 1, 0))
demo(string.char(3, 2, 1, 0))
demo(string.char(5, 4, 3, 2, 1, 0))
