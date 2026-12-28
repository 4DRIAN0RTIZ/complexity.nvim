-- lua/complexity/annotator.lua

local config = require("complexity.config")
local colors = require("complexity.colors")
local runner = require("complexity.runner")

local M = {}
local ns_id = vim.api.nvim_create_namespace("lizard_ccn")

local function notify(message, level)
  if config.notify == false then
    return
  end

  vim.notify("[complexity.nvim] " .. message, level or vim.log.levels.INFO)
end

-- Latest run per buffer, so that an older, slower run cannot overwrite a newer one.
local latest_run = {}

local function render(buf, results, err)
  if not results then
    notify(err or "Failed to run lizard", vim.log.levels.ERROR)
    return
  end

  if #results == 0 then
    notify("No complexity data found", vim.log.levels.INFO)
    return
  end

  vim.api.nvim_buf_clear_namespace(buf, ns_id, 0, -1)

  local line_count = vim.api.nvim_buf_line_count(buf)
  for _, item in ipairs(results) do
    -- The buffer may have shrunk while lizard was running.
    if item.start_line and item.start_line > 0 and item.start_line <= line_count then
      local hl = colors.get_color(item.ccn)
      vim.api.nvim_buf_set_extmark(buf, ns_id, item.start_line - 1, 0, {
        virt_text = {{ string.format("%s %s", config.virt_prefix, item.ccn), hl }},
        virt_text_pos = config.virt_pos or "eol",
      })
    end
  end
end

function M.annotate_functions()
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_clear_namespace(buf, ns_id, 0, -1)

  local filepath = vim.api.nvim_buf_get_name(buf)
  if filepath == "" then
    notify("Current buffer has no file path", vim.log.levels.WARN)
    return
  end

  local run_id = (latest_run[buf] or 0) + 1
  latest_run[buf] = run_id

  runner.run(filepath, function(results, err)
    if latest_run[buf] == run_id and vim.api.nvim_buf_is_loaded(buf) then
      render(buf, results, err)
    end
  end)
end

return M
