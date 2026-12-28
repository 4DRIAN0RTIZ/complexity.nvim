vim.opt.rtp:append(".")

local config = require("complexity.config")
local annotator = require("complexity.annotator")

local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")

-- Fake lizard: sleeps, then reports one function; fails for files named *fail*.
local fake = dir .. "/lizard"
vim.fn.writefile({
  "#!/bin/sh",
  'case "$2" in *race*) if mkdir "$0.first" 2>/dev/null; then sleep 0.6; n=1; else sleep 0.1; n=9; fi',
  [[  echo "4,$n,17,1,4,\"f@2-3@x\",\"x\",\"f\",\"f ( )\",2,3"; exit 0;; esac]],
  -- Ignores SIGTERM, so only SIGKILL stops it.
  [[case "$2" in *hang*) trap "" TERM; echo $$ >> "$0.pids"; exec sleep 5;; esac]],
  -- Wrapper whose child keeps stdout open after the wrapper is killed.
  'case "$2" in *wrapper*) sleep 3 & wait;; esac',
  "sleep 0.3",
  'case "$2" in *silent*) exit 3;; *killed*) kill -9 $$;; esac',
  'case "$2" in *fail*) echo boom >&2; exit 1;; esac',
  [[extra=; [ "$3" = -ENS ] && extra=,5]],
  [[echo '4,7,17,1,4,"f@2-3@x","x","f","f ( )",2,3'"$extra"]],
}, fake)
vim.fn.setfperm(fake, "rwxr-xr-x")
config.lizard_cmd = fake

local messages = {}
vim.notify = function(message)
  table.insert(messages, message)
end

local function open(name)
  local path = dir .. "/" .. name
  vim.fn.writefile({ "a", "b", "c" }, path)
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  return vim.api.nvim_get_current_buf()
end

local function marks(buf)
  local ns = vim.api.nvim_get_namespaces().lizard_ccn
  return vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, {})
end

-- Does not block, and annotates the buffer that requested it.
local first = open("ok file.txt")
annotator.annotate_functions()
assert(#marks(first) == 0, "annotate_functions must return before lizard finishes")
local other = open("other.txt")
assert(vim.wait(3000, function() return #marks(first) == 1 end), "requesting buffer not annotated")
assert(#marks(other) == 0, "current buffer must not be annotated")

-- With overlapping runs the latest wins, even if the older one finishes last.
local race = open("race.txt")
annotator.annotate_functions()
vim.wait(100)
annotator.annotate_functions()
vim.wait(1200)
local found = vim.api.nvim_buf_get_extmarks(race, vim.api.nvim_get_namespaces().lizard_ccn, 0, -1, { details = true })
assert(#found == 1, "expected one mark, got " .. #found)
assert(found[1][4].virt_text[1][1]:match("9$"), "stale run overwrote the latest: " .. found[1][4].virt_text[1][1])

-- Lizard reports lines of the file on disk; marks must follow the buffer.
local function rows(buf)
  return vim.tbl_map(function(mark) return mark[2] end, marks(buf))
end

local function annotate_with(name, before, during)
  local buf = open(name)
  if before then before(buf) end
  annotator.annotate_functions()
  if during then during(buf) end
  vim.wait(800)
  return vim.inspect(rows(buf))
end

local function insert_above(buf)
  vim.api.nvim_buf_set_lines(buf, 0, 0, false, { "x", "y", "z" })
end

local got = annotate_with("during.txt", nil, insert_above)
assert(got == vim.inspect({ 4 }), "edit during run: " .. got)

got = annotate_with("unsaved.txt", insert_above, nil)
assert(got == vim.inspect({ 4 }), "unsaved edit before run: " .. got)

got = annotate_with("deleted.txt", nil, function(buf)
  vim.api.nvim_buf_set_lines(buf, 1, 2, false, {})
end)
assert(got == vim.inspect({}), "deleted function line: " .. got)

got = annotate_with("renamed.txt", nil, function(buf)
  vim.api.nvim_buf_set_lines(buf, 1, 2, false, { "changed" })
end)
assert(got == vim.inspect({ 1 }), "edited function line: " .. got)

local dos = dir .. "/dos.txt"
vim.fn.writefile({ "a\r", "b\r", "c\r" }, dos)
vim.cmd("edit " .. vim.fn.fnameescape(dos))
assert(vim.bo.fileformat == "dos", "expected a dos buffer")
annotator.annotate_functions()
vim.wait(800)
got = vim.inspect(rows(vim.api.nvim_get_current_buf()))
assert(got == vim.inspect({ 1 }), "dos line endings: " .. got)

-- The annotation shows the configured metrics, in order.
local function text_with(name, metrics)
  config.metrics = metrics
  local buf = open(name)
  annotator.annotate_functions()
  assert(vim.wait(2000, function() return #marks(buf) == 1 end), name .. ": not annotated")
  local ns = vim.api.nvim_get_namespaces().lizard_ccn
  local details = vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true })[1][4]
  return (details.virt_text[1][1]:sub(#config.virt_prefix + 2))
end

local default_metrics = vim.deepcopy(config.metrics)
local function expect_text(name, metrics, expected)
  local actual = text_with(name, metrics)
  assert(actual == expected, string.format("%s: expected %q, got %q", name, expected, actual))
end

expect_text("m1.txt", default_metrics, "7")
expect_text("m2.txt", { "ccn", "nloc", "params" }, "7 · nloc 4 · params 1")
expect_text("m3.txt", { "length", "ccn", "tokens" }, "length 4 · ccn 7 · tokens 17")
expect_text("m4.txt", { "bogus", "params" }, "params 1")
expect_text("m5.txt", {}, "7")
expect_text("m6.txt", { "ccn", "nesting" }, "7 · nesting 5")
config.metrics = default_metrics

-- Failures are reported.
open("fail.txt")
annotator.annotate_functions()
assert(vim.wait(3000, function() return #messages == 1 end), "no error notification")
assert(messages[1]:find("boom", 1, true), "stderr missing: " .. messages[1])

-- Silent failures, signals and spawn errors are reported too.
local function expect_error(name, pattern)
  messages = {}
  open(name)
  annotator.annotate_functions()
  assert(vim.wait(3000, function() return #messages == 1 end), name .. ": no error notification")
  assert(messages[1]:find(pattern), name .. ": unexpected message " .. messages[1])
end

expect_error("silent.txt", "exit code 3")
expect_error("killed.txt", "signal 9")

local broken = dir .. "/broken"
vim.fn.writefile({ "#!/nonexistent/interpreter" }, broken)
vim.fn.setfperm(broken, "rwxr-xr-x")
config.lizard_cmd = broken
expect_error("spawn.txt", "ENOENT")
config.lizard_cmd = fake

-- A hung lizard is stopped and reported.
config.timeout_ms = 200
vim.fn.delete(fake .. ".pids")
expect_error("hang timeout.txt", "timed out after 200 ms")
local hung = tonumber(vim.fn.readfile(fake .. ".pids")[1])
assert(vim.wait(1000, function() return vim.uv.kill(hung, 0) ~= 0 end), "hung lizard survived the timeout")

local started = vim.uv.now()
expect_error("wrapper.txt", "timed out after 200 ms")
vim.uv.update_time()
assert(vim.uv.now() - started < 1500, "timeout waited for the wrapper's child")
vim.wait(3200)
assert(#messages == 1, "late exit must stay silent: " .. vim.inspect(messages))

-- A newer run kills the one it replaces.
config.timeout_ms = 10000
vim.fn.delete(fake .. ".pids")
local function pids()
  return vim.fn.filereadable(fake .. ".pids") == 1 and vim.fn.readfile(fake .. ".pids") or {}
end

messages = {}
open("hang replaced.txt")
annotator.annotate_functions()
assert(vim.wait(2000, function() return #pids() == 1 end), "first run did not start")
annotator.annotate_functions()
local first_pid = tonumber(pids()[1])
assert(vim.wait(2000, function() return vim.uv.kill(first_pid, 0) ~= 0 end), "replaced run still alive")
assert(#messages == 0, "replaced run must stay silent: " .. vim.inspect(messages))
assert(vim.wait(2000, function() return #pids() == 2 end), "second run did not start")
vim.uv.kill(tonumber(pids()[2]), 9)
vim.wait(300)

-- Wiping the buffer mid-run is harmless.
local gone = open("gone.txt")
annotator.annotate_functions()
vim.cmd("bwipeout! " .. gone)
vim.v.errmsg = ""
vim.wait(1000)
assert(vim.v.errmsg == "", vim.v.errmsg)

vim.fn.delete(dir, "rf")
print("annotator_spec.lua: ok")
