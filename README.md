# monkeytype.nvim

Practice typing in a floating Neovim window. Practice words, literary passages and code entirely offline. This independent plugin has no affiliation with Monkeytype.

## Demo

[![Watch a typing test with a mint caret, live WPM and accuracy charts](docs/typing.png)](docs/demos/typing.mp4)

[Watch the full test](docs/demos/typing.mp4) (15 seconds, silent). Follow the caret as three typos are corrected with Backspace, then compare speed and accuracy on the results screen.

[See how uncorrected mistakes are scored](docs/demos/errors.mp4) (15 seconds, silent). This run ends with one wrong, one extra and one missing character.

[Quick start](#quick-start) · [Controls](#controls) · [Configuration](#configuration) · [Practice sources](#practice-sources) · [Scoring](#scoring) · [Troubleshooting](#troubleshooting) · [Development](#development)

## Quick start

Use Neovim 0.10 or later. Install `vimlinuz/monkeytype.nvim` with your plugin manager or, on Unix with the default data directory, run

```sh
git clone https://github.com/vimlinuz/monkeytype.nvim.git ~/.local/share/nvim/site/pack/local/start/monkeytype.nvim
```

Restart Neovim and run **`:Monkeytype`**. Start typing the first word. The first non-space character starts a 30-second test. Press Space between words, Tab to restart or Esc to close. No setup or external runtime dependencies are required.

To try a checkout without installing it, run this from the repository root with Nix and flakes enabled. This skips personal configuration and disables score history.

```sh
nix develop -c nvim --clean -i NONE --cmd 'set rtp^=. termguicolors' +"lua require('monkeytype').setup({history=false})" +Monkeytype
```

### Lua API

`:Monkeytype` takes no arguments. Its Lua equivalent is `require("monkeytype").open()`. Opening again while a test window exists does nothing. Leaving the buffer closes the test.

Call `require("monkeytype").setup(opts)` in your Lua configuration after the plugin is available. Each call merges the options table with built-in defaults, replacing previous settings for **future windows**. Call `setup()` to restore defaults. Keyboard changes last only until you close the window.

For a short drill with a key binding, use

```lua
local typing = require("monkeytype")
typing.setup({ mode = "words", words = 10 })
vim.keymap.set("n", "<leader>mt", typing.open, { desc = "Typing practice" })
```

For custom text with instant caret movement, no saved scores and only an accuracy chart on the results screen, use

```lua
require("monkeytype").setup({
  mode = "custom",
  text = "Pack 3 maps, a notebook and a pencil.",
  theme = "paper",
  smooth = false,
  history = false,
  graphs = { live = false, wpm = false },
})
```

## Controls

Choose options before typing or from results. Changing an option starts a fresh prompt. During a run the timer continues even if you stop typing.

| Key          | Action                                                                                     |
| ------------ | ------------------------------------------------------------------------------------------ |
| Left / Right | Cycle backward / forward through modes                                                     |
| Up / Down    | Cycle time or word presets, passage length or programming language                         |
| F2           | Enter whole seconds, a word count or a custom passage in the corresponding mode            |
| F3 / F7      | Cycle dictionary / toggle adaptive practice in time and words                              |
| F5 / F6      | Toggle punctuation / numbers for generated prompts                                         |
| Space        | Submit a nonempty word, including mistakes. Repeated spaces are ignored                    |
| Ctrl-W       | Delete a partial word or, after Space, the preceding word. Punctuation deletes separately. |
| Backspace    | Remove a character or return to the previous word from an empty word                       |
| Enter        | Submit like Space, finish a started zen run or retry the same prompt from results          |
| Tab          | Discard the run and start fresh with the current options                                   |
| F4           | Toggle local history before typing or after finishing, if enabled                          |
| Esc / Ctrl-C | Close the window                                                                           |

### Modes

- **time** generates more words as you go. The countdown ends at the configured duration. Presets are 15, 30, 60 and 120 seconds.
- **words** generates a fixed number of words. Presets are 10, 25, 50 and 100.
- **quote** draws a passage from short (8–20 words, 103 passages), medium (21–50, 100) or long (51–100, 100).
- **code** picks one of eight single-line snippets per language. Type punctuation literally, including brackets and quotes. Snippets are practice text and never run.
- **custom** uses your configured text or the single line entered with F2. Whitespace between words collapses to one separator. Preserve case and punctuation when typing.
- **zen** has no target or time limit. Type freely and press Enter to finish. All typed characters count as matching.

Words, code, quote and custom finish automatically on a matching final word. Submit a mismatched final word with Space or Enter. After a non-preset count or duration, either preset arrow selects the first preset. Empty or invalid F2 input leaves the setting unchanged but resets the prompt.

## Configuration

All keys are optional. For example, to show graphs only on results, use

```lua
require("monkeytype").setup({ graphs = { live = false } })
```

| Key               | Type           | Default                  | Accepted values and effect                                                                             |
| ----------------- | -------------- | ------------------------ | ------------------------------------------------------------------------------------------------------ |
| `mode`            | string         | `"time"`                 | `"time"`, `"words"`, `"code"`, `"quote"`, `"custom"` or `"zen"`                                        |
| `dictionary`      | string         | `"en1k"`                 | `"en1k"`, `"en5k"`, `"en10k"`, `"es"`, `"fr"`, `"de"` or `"local"` for time and words                  |
| `recent`          | integer        | `10`                     | Avoid the last 0–100 generated words. Zero allows repeats                                              |
| `adaptive`        | boolean        | `false`                  | Favor missed words in time and words                                                                   |
| `word_list`       | string         | `nil`                    | Path required for the local dictionary                                                                 |
| `quote_length`    | string         | `"short"`                | `"short"`, `"medium"` or `"long"` in quote mode                                                        |
| `language`        | string         | `"lua"`                  | `"lua"`, `"rust"`, `"python"` or `"nix"` in code mode                                                  |
| `time`            | integer        | `30`                     | 1–10000 seconds in time mode                                                                           |
| `words`           | integer        | `25`                     | 1–10000 words in words mode                                                                            |
| `text`            | string         | `"Bring your own words"` | Custom passage with at least one non-whitespace character                                              |
| `punctuation`     | boolean        | off (unset)              | Append a random comma, period, exclamation mark or question mark to about one in four generated tokens |
| `numbers`         | boolean        | off (unset)              | Replace about one in five generated words with an integer from 1 to 999                                |
| `theme`           | string or list | `"night"`                | `"night"`, `"paper"` or a [seven-color palette](#colors-and-caret)                                     |
| `history`         | boolean        | `true`                   | Save completed runs and enable F4                                                                      |
| `fullscreen`      | boolean        | `true`                   | Fill the editor above the command line with a borderless practice window                               |
| `smooth`          | boolean        | `true`                   | Fade the previous caret cell on adjacent steps                                                         |
| `graphs`          | table          | All four keys enabled    | Supply any subset of the following booleans                                                            |
| `graphs.live`     | boolean        | `true`                   | Show charts while typing                                                                               |
| `graphs.results`  | boolean        | `true`                   | Show charts after finishing                                                                            |
| `graphs.wpm`      | boolean        | `true`                   | Plot words per minute on enabled screens                                                               |
| `graphs.accuracy` | boolean        | `true`                   | Plot accuracy percentage on enabled screens                                                            |

Setup checks time, words and text even outside their corresponding modes. Numbers and punctuation apply only to time and words. They are independent, so a number can also carry punctuation.

### Practice sources

Use F3 in time or words mode to cycle through English (1,000, 5,000 or 10,000 distinct words), Spanish (77), French (77), German (79) and your configured local list. The English tiers include the smaller tiers and follow word frequency in five public-domain novels. Ranks determine membership. Selection within a tier is random. Expect literary vocabulary and names. See [sources and licensing](data/README.md).

```lua
require("monkeytype").setup({
  mode = "words", words = 50, dictionary = "en5k",
  recent = 15, adaptive = true, history = false,
})
```

Recent-word avoidance checks base tokens before added punctuation. The window shrinks to at most the pool size minus one. A single-entry list repeats safely. Random number replacements can repeat. Time mode starts with 60 targets and appends one per accepted separator.

F7 toggles adaptive practice in time and words. Each missed target contributes once per position, even if corrected. The plugin remembers up to 100 missed base words per dictionary in the current window, excluding numeric tokens. When generating a new target, half the draws try those misses first. Repeated misses carry more weight and the recent-word rule still applies. Tab generates fresh practice. Enter on results keeps the old prompt. Turning adaptation off suspends learning and weighting. Closing the window clears the counters. No adaptive data goes to disk.

For a personal list, create a UTF-8 file with one token per line, for example `niño`, `café` and `Straße` on separate lines. Then use

```lua
require("monkeytype").setup({
  mode = "words", dictionary = "local",
  word_list = "~/practice.txt",
})
```

Setup reads the file once, even if starting in another dictionary. Run setup again to reload. Relative paths use Neovim's working directory. Blank lines and exact duplicates are ignored. Use a regular file up to 1 MiB with 1–10,000 distinct entries of 1–64 single-cell characters each. Supported ranges are printable ASCII without spaces, U+00C0–024F and U+0370–052F. Use precomposed accents. Invalid files raise an error and leave the previous setup in place.

To switch exercises, choose one of these independent examples.

```lua
require("monkeytype").setup({ mode = "code", language = "rust" })
```

```lua
require("monkeytype").setup({ mode = "quote", quote_length = "long" })
```

### Graph visibility

Each omitted graph key defaults to `true`. Set either screen key to `false` to hide charts on that screen, or both to hide them everywhere. The metric switches apply to both screens. Two metrics appear side by side, one uses the full width, and disabling both hides all charts. A screen without charts shows numeric WPM and accuracy and frees space for text or a compact summary. With one live chart only that metric is shown during typing. Results always include both numbers. Visibility does not affect scoring or history.

### Colors and caret

The dark night palette uses white for matching letters, pink for wrong letters, shaded pink for extras and underlined gold for skipped letters. The mint cell marks the next character. Paper is a light alternative. For custom colors, supply seven `#RRGGBB` strings in this order. This example reproduces night.

```lua
require("monkeytype").setup({
  theme = {
    "#151b26", -- background
    "#738398", -- upcoming text and hints
    "#e2edf4", -- correct text
    "#69dfc5", -- accent, caret background and WPM
    "#ff8596", -- mistakes
    "#613544", -- extra character background
    "#ffc878", -- missing letters and accuracy
  },
})
```

`:Monkeytype` opens fullscreen by default, even without setup. The borderless window follows editor resizes and keeps text and graphs centered within 100 columns. Use `require("monkeytype").setup({ fullscreen = false })` for a centered window with a rounded border and up to 88 columns by 21 rows of content. Esc returns to your existing layout.

The caret moves immediately in whole terminal cells. Eligible adjacent steps fade the previous cell over about 54 ms. New input cancels the fade. Wrapping and resizing snap into place. Set `smooth = false` to remove the trail.

## Scoring

![Results from the typing demo](docs/results.png)

- **WPM** counts retained matching characters, including those in partially correct words, plus one separator after each fully matched word you advance past. Five characters equal one word.
- **Raw WPM** counts all accepted characters and word submissions, including corrected mistakes. Both speeds use at least one second of elapsed time.
- **Accuracy** is the percentage of accepted inputs without mistakes. Each wrong or extra character and each early submission of a short word counts as one mistake. Backspace and Ctrl-W remove text without erasing previous attempts from accuracy or raw speed.
- **Wrong, extra and missing** describe the final text. Missing counts skipped letters in submitted words. An unfinished word at timeout adds no missing letters. Correcting every typo can leave zero errors with accuracy below 100%.
- **Consistency** measures raw speed stability. It uses one-second samples and a final partial interval with input. The score is `100 × max(0, 1 − standard deviation / mean)`. A zero mean scores zero.

Charts show cumulative values from left to right in half-second buckets. WPM scales from zero to the highest sampled speed (minimum upper bound 1), accuracy from 0 to 100%. Long runs are resampled to fit. Results expand the timeline across the available width. Chart samples stay in memory for the current run.

### Local history

Each completed test appends a JSON line to `vim.fn.stdpath("data") .. "/monkeytype.jsonl"` with local date and time, mode, elapsed seconds, scores and error counts. Neither passage nor typed text is stored. F4 reads the last eight lines, newest first. The file grows beyond eight entries. Setting `history = false` disables reads and writes and leaves existing entries intact.

## Troubleshooting

- **Unknown command** — Check `:echo exists(':Monkeytype')` (expect 2). Ensure your plugin manager loads the plugin or registers the command for lazy loading. Restart after installing a start package.
- **Clipped window or hints** — Resize to at least 40 columns by 15 rows. Try 60 by 22 or larger for more hints. Narrow layouts can omit the F4 hint even when history is available.
- **Unclear colors or broken bars** — Enable `:set termguicolors` in a true-color terminal and use a font with Unicode block characters.
- **Keys do not register** — Stay in Normal mode. The test uses buffer-local mappings for printable ASCII and accented letters from built-in dictionaries and additional characters from local lists and custom text. Complex graphemes, IMEs and pasted input are unsupported. Check whether your terminal intercepts function keys.
- **History write failed** — Inspect `:echo stdpath('data')` and check directory and file permissions, or disable history. The result is still visible.

## Development

```sh
nix develop -c skills install --frozen-lockfile
nix develop -c nvim --clean --headless --cmd 'set rtp^=.' -c 'runtime plugin/monkeytype.lua' -l tests/run.lua
nix develop -c luacheck lua plugin tests
nix develop -c statix check .
nix develop -c deadnix --fail .
nix fmt
nix flake check
```

The flake checks include Luacheck for Neovim Lua and tests, Statix for Nix diagnostics and deadnix for unused Nix bindings. Run the individual commands above for faster feedback.

The first command restores the optional project skills from their lock. Check local skill edits before restoring. Treefmt runs nixfmt, StyLua and Prettier for Nix, Lua and Markdown. Generated locks, downloaded skills, vendor files, environment files, build outputs and PNG captures are excluded. The license is plain text and there are no extensionless scripts. Screenshots and video are rendered from tmux terminal captures. The terminal’s hardware cursor is absent from those captures.
