vim.opt.rtp:append(".")

local complexity = require("complexity")

complexity.setup({
  user_command = "TestComplexity",
  autosave = true,
  autosave_patterns = { "*.lua" },
})

complexity.setup({
  user_command = "TestComplexity",
  autosave = false,
})

local autocmds = vim.api.nvim_get_autocmds({ group = "ComplexityNvim" })
assert(#autocmds == 0, "setup should remove stale autosave autocmds")

print("init_spec.lua: ok")
