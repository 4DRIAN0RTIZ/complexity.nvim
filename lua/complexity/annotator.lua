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

-- "7 · nloc 4 · params 1": the configured metrics; a leading CCN goes unlabeled.
local function format_metrics(item)
  local parts = {}

  for _, metric in ipairs(config.metrics or {}) do
    local value = item[metric]
    if type(value) == "number" then
      local label = (metric == "ccn" and #parts == 0) and "" or (metric .. " ")
      table.insert(parts, label .. value)
    end
  end

  if #parts == 0 then
    return tostring(item.ccn)
  end

  return table.concat(parts, " · ")
end

-- Latest run per buffer, so that an older, slower run cannot overwrite a newer one.
local latest_run = {}
local running = {}

local function stop_previous_run(buf)
  local process = running[buf]
  running[buf] = nil
  if process and not process:is_closing() then
    process:kill("sigkill")
  end
end

-- Lines of the file as lizard reads it, or nil when it cannot be read.
local function read_disk_lines(filepath)
  local ok, lines = pcall(vim.fn.readfile, filepath)
  if not ok then
    return nil
  end

  for index, line in ipairs(lines) do
    lines[index] = line:gsub("\r$", "")
  end

  return lines
end

-- Returns a function that translates a line of the file on disk into the current
-- buffer line, or nil when that line no longer exists (unsaved or mid-run edits).
local function line_mapper(buf, disk_lines)
  if not disk_lines then
    return function(line) return line end
  end

  local diff = vim.text and vim.text.diff or vim.diff
  local buffer_lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local hunks = diff(
    table.concat(disk_lines, "\n") .. "\n",
    table.concat(buffer_lines, "\n") .. "\n",
    { result_type = "indices" }
  )

  return function(line)
    local offset = 0

    for _, hunk in ipairs(hunks) do
      local start_a, count_a, start_b, count_b = unpack(hunk)

      if count_a == 0 then
        -- Pure insertion after line start_a.
        if line <= start_a then break end
        offset = offset + count_b
      elseif line >= start_a + count_a then
        offset = offset + count_b - count_a
      elseif line >= start_a then
        if count_b == 0 then return nil end
        return start_b + math.min(line - start_a, count_b - 1)
      else
        break
      end
    end

    return line + offset
  end
end

local function render(buf, results, err, disk_lines)
  if not results then
    notify(err or "Failed to run lizard", vim.log.levels.ERROR)
    return
  end

  if #results == 0 then
    notify("No complexity data found", vim.log.levels.INFO)
    return
  end

  vim.api.nvim_buf_clear_namespace(buf, ns_id, 0, -1)

  local to_buffer_line = line_mapper(buf, disk_lines)
  local line_count = vim.api.nvim_buf_line_count(buf)
  for _, item in ipairs(results) do
    local line = item.start_line and item.start_line > 0 and to_buffer_line(item.start_line)
    if line and line <= line_count then
      local hl = colors.get_color(item.ccn)
      vim.api.nvim_buf_set_extmark(buf, ns_id, line - 1, 0, {
        virt_text = {{ string.format("%s %s", config.virt_prefix, format_metrics(item)), hl }},
        virt_text_pos = config.virt_pos or "eol",
      })
    end
  end
end

-- Removes the annotations and cancels the run that would bring them back.
function M.clear()
  local buf = vim.api.nvim_get_current_buf()
  latest_run[buf] = (latest_run[buf] or 0) + 1
  stop_previous_run(buf)
  vim.api.nvim_buf_clear_namespace(buf, ns_id, 0, -1)
end

function M.toggle()
  local buf = vim.api.nvim_get_current_buf()
  local annotated = #vim.api.nvim_buf_get_extmarks(buf, ns_id, 0, -1, { limit = 1 }) > 0

  if annotated or running[buf] then
    M.clear()
  else
    M.annotate_functions()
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
  stop_previous_run(buf)

  local disk_lines = read_disk_lines(filepath)
  running[buf] = runner.run(filepath, function(results, err)
    if latest_run[buf] ~= run_id then
      return
    end

    running[buf] = nil
    if vim.api.nvim_buf_is_loaded(buf) then
      render(buf, results, err, disk_lines)
    end
  end)
end

return M
