-- main.lua -- demos: the general synthesizer across machines and targets.

local synth = require("synth")
local machines = require("machines")

local function describe(program)
  local parts = {}
  for _, ins in ipairs(program) do
    local t = {}
    for i = 1, #ins do t[i] = tostring(ins[i]) end
    parts[#parts + 1] = table.concat(t, " ")
  end
  return table.concat(parts, "; ")
end

local function bytes(str)
  local t = {}
  for i = 1, #str do t[i] = tostring(str:byte(i)) end
  return table.concat(t, " ")
end

local function demo(label, machine, target, sizeBound)
  print("== " .. label .. " ==")
  print("  target (" .. #target .. " bytes): " .. bytes(target))
  local t0 = os.clock()
  local program = synth.synthesize(machine, target, { sizeBound = sizeBound })
  local dt = os.clock() - t0
  if program then
    print("  found (" .. #program .. " instr): " .. describe(program))
    local out = machine.run(program, target, 1000000)
    print("  verifies (lossless): " .. tostring(out == target))
    print(string.format("  time: %.3f s", dt))
  else
    print(string.format("  not found within size bound %d (time %.3f s)", sizeBound, dt))
  end
  print()
end

-- step 2: ascending count
local asc8 = string.char(0, 1, 2, 3, 4, 5, 6, 7)
demo("ascending 0..7", machines.countup(8, 4), asc8, 6)

-- step 3: larger targets
local desc16 = string.char(15,14,13,12,11,10,9,8,7,6,5,4,3,2,1,0)
demo("descending 15..0 (larger)", machines.countdown(16, 4), desc16, 6)
local asc16 = string.char(0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15)
demo("ascending 0..15 (larger)", machines.countup(16, 4), asc16, 6)

-- step 4: xorshift machine (bit manipulation)
local xs = machines.xorshift({1, 2, 3, 4}, {1, 2, 3})
print("== xorshift machine (bit ops) ==")
local gen = {{"set",1},{"xorl",1},{"xorr",2},{"xorl",3},{"emit"}}
local genout = xs.run(gen, nil, 1000)
print("  hand-written generator '" .. describe(gen) .. "' produces byte: " .. bytes(genout))
demo("xorshift: find a program for [" .. bytes(genout) .. "]", xs, genout, 8)
