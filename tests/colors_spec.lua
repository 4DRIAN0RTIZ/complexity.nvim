vim.opt.rtp:append(".")

local colors = require("complexity.colors")

local function assert_equal(actual, expected, message)
  assert(actual == expected, string.format("%s: expected %s, got %s", message, vim.inspect(expected), vim.inspect(actual)))
end

colors.setup()

assert_equal(colors.get_color(nil), "DefaultComplexity", "nil ccn")
assert_equal(colors.get_color("not-a-number"), "DefaultComplexity", "invalid ccn")
assert_equal(colors.get_color(10), "LowComplexity", "low threshold")
assert_equal(colors.get_color(11), "MediumComplexity", "medium lower bound")
assert_equal(colors.get_color(15), "MediumComplexity", "medium threshold")
assert_equal(colors.get_color(16), "HighComplexity", "high threshold")

print("colors_spec.lua: ok")
