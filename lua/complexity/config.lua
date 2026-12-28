-- complexity/config.lua

local M = {
  thresholds = {
    low = 10,     -- CCN <= low is considered low complexity
    medium = 15,  -- CCN > low and <= medium is medium complexity
    -- CCN > medium is high complexity
  },

  -- Lizard executable
  lizard_cmd = "lizard", -- command or absolute path used to run lizard

  timeout_ms = 10000, -- stop lizard after this many milliseconds (0 disables)

  -- Notifications
  notify = true, -- show vim.notify messages for errors and empty results

  -- Extmark settings
  metrics = { "ccn" },      -- shown in order: "ccn", "nloc", "params", "tokens", "length", "nesting"
  virt_prefix = "⮕ Complexity:",   -- text prefix for virtual text
  virt_pos = "eol",         -- extmark position ("eol" or "overlay")

  -- User commands registered by setup()
  user_command = "ShowComplexity",
  clear_command = "ClearComplexity",
  toggle_command = "ToggleComplexity",

  -- Auto-run on save
  autosave = false,           -- set true to annotate on BufWritePost
  autosave_patterns = { "*.php" }, -- file patterns to trigger autosave
}

return M
