# Complexity.nvim

![Complexity.nvim](./assets/banner.png)

A Neovim plugin to annotate cyclomatic complexity (CCN) of your Lua/PHP/JS/etc. functions inline, color-coded by level:

- **Low Complexity** (CCN ≤ 10) — `LowComplexity`
- **Medium Complexity** (11 ≤ CCN ≤ 15) — `MediumComplexity`
- **High Complexity** (CCN > 15) — `HighComplexity`

## Features

- Runs [`lizard`](https://github.com/terryyin/lizard) asynchronously, so the editor never blocks.
- Shows CCN as virtual text at each function start line, optionally with code lines, parameters, tokens, length and nesting depth.
- Keeps annotations on their functions when you edit while lizard runs or have unsaved changes.
- Commands to show, clear and toggle the annotations, with optional auto-run on save.
- Stops hung runs after a configurable timeout.
- Theme-friendly highlight groups linked to Neovim diagnostics by default.

## Requirements

Neovim 0.10 or newer.

Install `lizard` somewhere Neovim can execute it:

```bash
pipx install lizard   # or: uv tool install lizard
```

Many Linux distributions block a system-wide `pip install`, so prefer `pipx` or `uv`. If `lizard` is not on `$PATH`, set `lizard_cmd` to its absolute path.

## Installation

Using [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "4DRIAN0RTIZ/complexity.nvim",
  opts = {},
}
```

Using [packer.nvim](https://github.com/wbthomason/packer.nvim):

```lua
use({
  "4DRIAN0RTIZ/complexity.nvim",
  config = function()
    require("complexity").setup({})
  end,
})
```

The commands exist only after `setup()` runs.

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

  metrics = { "ccn" }, -- shown in order: "ccn", "nloc", "params", "tokens", "length", "nesting"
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
| `metrics`           | `{ "ccn" }`                | Values shown per function; colors always follow CCN.   |
| `virt_prefix`       | `"⮕ Complexity:"`          | Text prefix for virtual text.                          |
| `virt_pos`          | `"eol"`                    | Position of the virtual text (`"eol"` or `"overlay"`). |
| `user_command`      | `"ShowComplexity"`         | Command registered by `setup()`.                       |
| `clear_command`     | `"ClearComplexity"`        | Command that removes the annotations.                  |
| `toggle_command`    | `"ToggleComplexity"`       | Command that shows or removes the annotations.         |
| `autosave`          | `false`                     | Automatically annotate on save.                        |
| `autosave_patterns` | `{ "*.php" }`              | File patterns to trigger autosave.                     |

### Metrics

| Metric    | Meaning                                                   |
| --------- | --------------------------------------------------------- |
| `ccn`     | Cyclomatic complexity: number of independent paths.       |
| `nloc`    | Lines of code, without comments and blank lines.          |
| `params`  | Number of parameters.                                     |
| `tokens`  | Number of tokens.                                         |
| `length`  | Total lines of the function.                              |
| `nesting` | Maximum nesting depth (runs lizard with `-ENS`).          |

With `metrics = { "ccn", "nloc", "nesting" }` a function shows:

```text
⮕ Complexity: 8 · nloc 29 · nesting 7
```

## Limitations

- Lizard reads the file on disk: functions you have not saved yet are not annotated.
- If `lizard_cmd` is a wrapper script, its child process can survive a timeout; make the script `exec` lizard.
- `ClearComplexity` and `ToggleComplexity` replace commands with the same name from other plugins; rename them with `clear_command` and `toggle_command`.

## Highlights

The plugin defines these highlight groups with theme-friendly defaults:

- `LowComplexity` → `DiagnosticOk`
- `MediumComplexity` → `DiagnosticWarn`
- `HighComplexity` → `DiagnosticError`
- `DefaultComplexity` → `Comment`

Override them after `setup()` if you want custom colors.

## Development

Run the headless specs from the repository root (needs `make` and Neovim; `lizard` is not required):

```bash
make test
```

It stops at the first failing spec and exits with a non-zero status.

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
