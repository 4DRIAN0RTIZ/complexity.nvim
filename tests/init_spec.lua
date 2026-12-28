vim.opt.rtp:append(".")

local complexity = require("complexity")
local config = require("complexity.config")

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")

local fake = dir .. "/lizard"
vim.fn.writefile({
  "#!/bin/sh",
  [[echo '4,7,17,1,4,"f@2-3@x","x","f","f ( )",2,3']],
}, fake)
vim.fn.setfperm(fake, "rwxr-xr-x")

local function autocmds()
  return vim.api.nvim_get_autocmds({ group = "ComplexityNvim" })
end

complexity.setup({
  user_command = "OldComplexity",
  autosave = true,
  autosave_patterns = { "*.txt" },
  virt_prefix = "custom",
  thresholds = { low = 1 },
  lizard_cmd = fake,
})
assert(#autocmds() == 1, "autosave autocmd not registered")
assert(vim.fn.exists(":OldComplexity") == 2, "command not registered")

-- :wa annotates every written buffer, not just the current one.
local buffers = {}
for _, name in ipairs({ "one.txt", "two.txt" }) do
  vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/" .. name))
  vim.bo.bufhidden = "hide"
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c" })
  table.insert(buffers, vim.api.nvim_get_current_buf())
end
vim.o.hidden = true
vim.cmd("wall")
local ns = vim.api.nvim_get_namespaces().lizard_ccn
for _, buf in ipairs(buffers) do
  assert(vim.wait(2000, function()
    return #vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {}) == 1
  end), "written buffer not annotated: " .. vim.api.nvim_buf_get_name(buf))
end

-- Clear removes the marks, cancels a pending run; toggle switches both ways.
local buf = vim.api.nvim_get_current_buf()
local function count()
  return #vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {})
end
local function annotated()
  return vim.wait(2000, function() return count() == 1 end)
end

assert(count() == 1, "expected the buffer to start annotated")
vim.cmd("ClearComplexity")
assert(count() == 0, "ClearComplexity left marks")

vim.cmd("ToggleComplexity")
assert(annotated(), "toggle did not annotate")
vim.cmd("ToggleComplexity")
assert(count() == 0, "toggle did not clear")

vim.cmd("OldComplexity")
vim.cmd("ClearComplexity")
vim.wait(500)
assert(count() == 0, "cancelled run still annotated")

vim.cmd("OldComplexity")
vim.cmd("ToggleComplexity")
vim.wait(500)
assert(count() == 0, "toggle during a run must cancel it")

complexity.toggle()
assert(annotated(), "toggle() after a cancel did not annotate")
complexity.clear()
assert(count() == 0, "clear() left marks")

complexity.setup({ clear_command = "Wipe", toggle_command = "Flip" })
assert(vim.fn.exists(":Wipe") == 2 and vim.fn.exists(":Flip") == 2, "custom command names")
assert(vim.fn.exists(":ClearComplexity") == 0, "old clear command still registered")

-- A user_command that takes a default name keeps annotating; bad names do not abort setup().
local notices = {}
local notify = vim.notify
vim.notify = function(message)
  table.insert(notices, message)
end

complexity.setup({ user_command = "ToggleComplexity", lizard_cmd = fake })
vim.cmd("ToggleComplexity")
assert(annotated(), "user_command did not annotate")
vim.cmd("ToggleComplexity")
vim.wait(500)
assert(count() == 1, "user_command was replaced by toggle")
assert(#notices == 1 and notices[1]:find("ToggleComplexity", 1, true), vim.inspect(notices))

complexity.setup({ clear_command = "lower", autosave = true })
assert(#notices == 2 and notices[2]:find("lower", 1, true), vim.inspect(notices))
assert(vim.fn.exists(":ToggleComplexity") == 2, "toggle missing after an invalid clear_command")
assert(#autocmds() == 1, "autosave missing after an invalid clear_command")
vim.notify = notify

-- Each setup() starts from the defaults and replaces what the previous one registered.
complexity.setup({ user_command = "TestComplexity" })
assert(#autocmds() == 0, "setup should remove stale autosave autocmds")
assert(vim.fn.exists(":TestComplexity") == 2, "new command not registered")
assert(vim.fn.exists(":OldComplexity") == 0, "old command still registered")
assert(config.autosave == false, "autosave kept from a previous setup")
assert(config.virt_prefix ~= "custom", "virt_prefix kept from a previous setup")
assert(config.thresholds.low == 10, "thresholds kept from a previous setup")
assert(config.lizard_cmd == "lizard", "lizard_cmd kept from a previous setup")

vim.fn.delete(dir, "rf")
print("init_spec.lua: ok")
