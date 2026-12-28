-- complexity/init.lua

local config = require("complexity.config")
local colors = require("complexity.colors")
local annotator = require("complexity.annotator")

local M = {}
local defaults = vim.deepcopy(config)
local registered_command
local augroup = vim.api.nvim_create_augroup("ComplexityNvim", { clear = true })

---
-- Setup the complexity annotator plugin
-- @param user_opts table Optional overrides for default configuration
function M.setup(user_opts)
  -- Other modules hold a reference to the config table, so refill it in place.
  local options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), user_opts or {})
  for key in pairs(config) do
    config[key] = nil
  end
  for key, value in pairs(options) do
    config[key] = value
  end

  colors.setup()
  vim.api.nvim_clear_autocmds({ group = augroup })

  if registered_command then
    pcall(vim.api.nvim_del_user_command, registered_command)
  end
  registered_command = config.user_command or "ShowComplexity"

  vim.api.nvim_create_user_command(
    registered_command,
    function() annotator.annotate_functions() end,
    { force = true }
  )

  if config.autosave then
    vim.api.nvim_create_autocmd("BufWritePost", {
      group = augroup,
      pattern = config.autosave_patterns or "*.php",
      callback = function()
        annotator.annotate_functions()
      end,
    })
  end
end

return M
