vim.opt.rtp:append(".")

local runner = require("complexity.runner")

local function assert_equal(actual, expected, message)
  assert(actual == expected, string.format("%s: expected %s, got %s", message, vim.inspect(expected), vim.inspect(actual)))
end

-- Captured from `lizard --csv` 1.26.2, which prints no header row.
local rows = runner.parse_output({
  '4,2,17,1,4,"simple@2-5@/tmp/sample.php","/tmp/sample.php","simple","simple $a",2,5',
  '4,3,21,2,4,"Foo::bar@8-11@/tmp/sample.php","/tmp/sample.php","Foo::bar","Foo::bar $a $b",8,11',
})

assert_equal(#rows, 2, "row count")
assert_equal(rows[1].ccn, 2, "first ccn")
assert_equal(rows[1].name, "simple", "first function name")
assert_equal(rows[1].start_line, 2, "first start line")
assert_equal(rows[2].ccn, 3, "second ccn")
assert_equal(rows[2].name, "Foo::bar", "second function name")
assert_equal(rows[2].start_line, 8, "second start line")

assert_equal(rows[2].nloc, 4, "nloc")
assert_equal(rows[2].tokens, 21, "tokens")
assert_equal(rows[2].params, 2, "params")
assert_equal(rows[2].length, 4, "length")

-- `-V` adds a header row; noise, CRLF and quoted commas must not break parsing.
local noisy = runner.parse_output({
  "NLOC,CCN,token,PARAM,length,location,file,function,long_name,start,end",
  "lizard warning",
  "",
  '1,4,9,0,1,"a,b@8-9@/tmp/x.php","/tmp/x.php","a,b","a,b ( )",8,9\r',
})

assert_equal(#noisy, 1, "ignores non-data lines")
assert_equal(noisy[1].name, "a,b", "quoted comma in function name")
assert_equal(noisy[1].start_line, 8, "row with CRLF")

print("runner_spec.lua: ok")
