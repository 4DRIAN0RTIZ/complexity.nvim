-- lua/complexity/runner.lua
local config = require("complexity.config")

local M = {}

local function trim(value)
  return (value:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function split_csv_line(line)
  local fields = {}
  local field = {}
  local in_quotes = false
  local i = 1

  while i <= #line do
    local char = line:sub(i, i)
    local next_char = line:sub(i + 1, i + 1)

    if char == '"' then
      if in_quotes and next_char == '"' then
        table.insert(field, '"')
        i = i + 1
      else
        in_quotes = not in_quotes
      end
    elseif char == "," and not in_quotes then
      table.insert(fields, table.concat(field))
      field = {}
    else
      table.insert(field, char)
    end

    i = i + 1
  end

  table.insert(fields, table.concat(field))
  for index, value in ipairs(fields) do
    fields[index] = trim(value)
  end

  return fields
end

-- `lizard --csv` prints no header row (only -V adds one), so columns are read by position:
-- nloc, ccn, token, param, length, location, file, function, long_name, start, end
local COLUMN = { ccn = 2, location = 6, name = 8, start_line = 10 }

function M.parse_output(lines)
  local results = {}

  for _, line in ipairs(lines or {}) do
    local fields = split_csv_line(line)
    local ccn = tonumber(fields[COLUMN.ccn])
    local start_line = tonumber(fields[COLUMN.start_line])

    if ccn and start_line then
      table.insert(results, {
        ccn = ccn,
        name = fields[COLUMN.name],
        start_line = start_line,
        location = fields[COLUMN.location],
      })
    end
  end

  return results
end

-- Runs lizard without blocking; callback(results, err) is called on the main loop.
function M.run(filepath, callback)
  if not filepath or filepath == "" then
    return callback(nil, "Current buffer has no file path")
  end

  local lizard_cmd = config.lizard_cmd or "lizard"
  if vim.fn.executable(lizard_cmd) == 0 then
    return callback(nil, string.format("%s executable not found", lizard_cmd))
  end

  local on_exit = vim.schedule_wrap(function(result)
    if result.code ~= 0 or result.signal ~= 0 then
      local message = trim((result.stderr or "") .. (result.stdout or ""))
      if message == "" then
        message = string.format("%s failed (exit code %d, signal %d)", lizard_cmd, result.code, result.signal)
      end
      return callback(nil, message)
    end

    callback(M.parse_output(vim.split(result.stdout or "", "\n")), nil)
  end)

  -- vim.system raises when the process cannot be spawned (e.g. a broken shebang).
  local ok, err = pcall(vim.system, { lizard_cmd, "--csv", filepath }, { text = true }, on_exit)
  if not ok then
    callback(nil, tostring(err))
  end
end

return M
