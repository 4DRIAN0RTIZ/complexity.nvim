-- lua/complexity/colors.lua
local config = require("complexity.config")
local M = {}

function M.setup()
  vim.api.nvim_set_hl(0, "LowComplexity", { link = "DiagnosticOk", default = true })
  vim.api.nvim_set_hl(0, "MediumComplexity", { link = "DiagnosticWarn", default = true })
  vim.api.nvim_set_hl(0, "HighComplexity", { link = "DiagnosticError", default = true })
  vim.api.nvim_set_hl(0, "DefaultComplexity", { link = "Comment", default = true })
end

function M.get_color(ccn)
  local num = tonumber(ccn)
  if not num then
    return "DefaultComplexity"
  elseif num <= config.thresholds.low then
    return "LowComplexity"
  elseif num <= config.thresholds.medium then
    return "MediumComplexity"
  else
    return "HighComplexity"
  end
end

return M
