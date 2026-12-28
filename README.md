# Complexity.nvim

![Complexity.nvim](./assets/banner.png)

A Neovim plugin to annotate cyclomatic complexity (CCN) of your Lua/PHP/JS/etc. functions inline, color-coded by level:

- **Low Complexity** (CCN ≤ 10) — `LowComplexity`
- **Medium Complexity** (11 ≤ CCN ≤ 15) — `MediumComplexity`
- **High Complexity** (CCN > 15) — `HighComplexity`

## Features

- Runs [`lizard`](https://github.com/terryyin/lizard) and parses its CSV output.
- Displays CCN as virtual text at each function start line.
- Theme-friendly highlight groups linked to Neovim diagnostics by default.
- Optional auto-run on save or via `:ShowComplexity` user command.
- Configurable thresholds, command, notifications, virtual text, file patterns, and command name.

## Requirements

Neovim 0.10 or newer.

Install `lizard` somewhere Neovim can execute it:

```bash
pip install lizard
```

If `lizard` is not on `$PATH`, set `lizard_cmd` to its absolute path.

## Installation

Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use({
  "4DRIAN0RTIZ/complexity.nvim",
  run = "pip install lizard",
  config = function()
    require("complexity").setup({})
  end,
})
```

## Usage

```vim
:ShowComplexity    " annotate the current buffer
:ClearComplexity   " remove the annotations
:ToggleComplexity  " switch between both
```

The same actions are available as `require("complexity").annotate()`, `.clear()` and `.toggle()`. With `autosave`, the next save annotates again.

## Configuration

```lua
require("complexity").setup({
  thresholds = {
    low = 10, -- CCN <= low is considered low complexity
    medium = 15, -- CCN > low and <= medium is medium complexity
    -- CCN > medium is high complexity
  },

  lizard_cmd = "lizard", -- command or absolute path used to run lizard
  timeout_ms = 10000, -- stop lizard after this many milliseconds (0 disables)
  notify = true, -- show vim.notify messages for errors and empty results

  virt_prefix = "⮕ Complexity:", -- text prefix for virtual text
  virt_pos = "eol", -- extmark position ("eol" or "overlay")

  user_command = "ShowComplexity", -- command registered by setup()
  clear_command = "ClearComplexity", -- remove the annotations
  toggle_command = "ToggleComplexity", -- show or remove them
  autosave = false, -- set true to annotate on BufWritePost
  autosave_patterns = { "*.php" }, -- file patterns to trigger autosave
})
```

| Option              | Default                     | Description                                            |
| ------------------- | --------------------------- | ------------------------------------------------------ |
| `thresholds`        | `{ low = 10, medium = 15 }` | CCN thresholds for complexity levels.                  |
| `lizard_cmd`        | `"lizard"`                 | Command or absolute path used to run lizard.           |
| `timeout_ms`        | `10000`                     | Stop lizard after this many milliseconds.              |
| `notify`            | `true`                      | Show notifications for errors and empty results.       |
| `virt_prefix`       | `"⮕ Complexity:"`          | Text prefix for virtual text.                          |
| `virt_pos`          | `"eol"`                    | Position of the virtual text (`"eol"` or `"overlay"`). |
| `user_command`      | `"ShowComplexity"`         | Command registered by `setup()`.                       |
| `clear_command`     | `"ClearComplexity"`        | Command that removes the annotations.                  |
| `toggle_command`    | `"ToggleComplexity"`       | Command that shows or removes the annotations.         |
| `autosave`          | `false`                     | Automatically annotate on save.                        |
| `autosave_patterns` | `{ "*.php" }`              | File patterns to trigger autosave.                     |

## Highlights

The plugin defines these highlight groups with theme-friendly defaults:

- `LowComplexity` → `DiagnosticOk`
- `MediumComplexity` → `DiagnosticWarn`
- `HighComplexity` → `DiagnosticError`
- `DefaultComplexity` → `Comment`

Override them after `setup()` if you want custom colors.

## Development

Minimal parser/highlight checks can be run with Neovim:

```bash
nvim --headless --clean -u NONE -c 'set rtp+=.' \
  -c 'luafile tests/runner_spec.lua' \
  -c 'luafile tests/colors_spec.lua' \
  -c 'luafile tests/init_spec.lua' \
  -c 'luafile tests/annotator_spec.lua' -c 'qa'
```

## Contributing

1. Fork the repository
2. Create a new branch (`git checkout -b feature/your-feature`)
3. Make your changes
4. Commit your changes (`git commit -m 'Add some feature'`)
5. Push to the branch (`git push origin feature/your-feature`)
6. Create a new Pull Request
7. Wait for review and feedback

## License

This project is licensed under the GNU General Public License v3.0. See the [LICENSE](./LICENSE.txt) file for details.
