-- synth.lua -- a general, non-ad-hoc program synthesizer.
--
-- Given a machine and a target output, find the shortest program that produces
-- exactly that output. Equivalent-behavior program reduction where the only
-- behavior that matters is: produce the same output file.
--
-- A "machine" is a table with:
--   machine.instructions : array of instruction specifiers (the search space)
--   machine.run(program, target, stepBound) : string | nil
--       returns the program's output while it is still a prefix of `target`,
--       or nil to prune (diverged, too long, or exceeded stepBound).
--
-- opts.sizeBound : max instructions to try (default 8)
-- opts.stepBound : max execution steps per candidate (default 20*|target| + 50)

local synth = {}

function synth.synthesize(machine, target, opts)
  opts = opts or {}
  local sizeBound = opts.sizeBound or 8
  local stepBound = opts.stepBound or (20 * #target + 50)

  local function dfs(program, depth, maxDepth)
    local out = machine.run(program, target, stepBound)
    if out == nil then return nil end          -- pruned: output diverged
    if out == target then                       -- success
      local result = {}
      for i = 1, depth do result[i] = program[i] end
      return result
    end
    if depth >= maxDepth then return nil end
    for _, ins in ipairs(machine.instructions) do
      program[depth + 1] = ins
      local r = dfs(program, depth + 1, maxDepth)
      if r then return r end
    end
    program[depth + 1] = nil
    return nil
  end

  for size = 1, sizeBound do
    local r = dfs({}, 0, size)
    if r then return r end
  end
  return nil
end

return synth
