-- complexity/init.lua

local config = require("complexity.config")
local colors = require("complexity.colors")
local annotator = require("complexity.annotator")

local M = {}
local defaults = vim.deepcopy(config)
local registered_commands = {}
local augroup = vim.api.nvim_create_augroup("ComplexityNvim", { clear = true })

M.annotate = annotator.annotate_functions
M.clear = annotator.clear
M.toggle = annotator.toggle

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

  for _, name in ipairs(registered_commands) do
    pcall(vim.api.nvim_del_user_command, name)
  end
  registered_commands = {}

  local function register(name, action)
    vim.api.nvim_create_user_command(name, function() action() end, { force = true })
    table.insert(registered_commands, name)
  end

  -- The annotate command comes first: a clashing or invalid name in the others
  -- must not replace it nor abort the rest of setup().
  register(config.user_command or "ShowComplexity", M.annotate)

  local extras = {
    { config.clear_command or "ClearComplexity", M.clear },
    { config.toggle_command or "ToggleComplexity", M.toggle },
  }
  for _, extra in ipairs(extras) do
    local name, action = extra[1], extra[2]
    local ok = not vim.tbl_contains(registered_commands, name) and pcall(register, name, action)
    if not ok and config.notify ~= false then
      vim.notify(
        string.format("[complexity.nvim] command %q is invalid or already used", name),
        vim.log.levels.WARN
      )
    end
  end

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
