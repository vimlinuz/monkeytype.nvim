# monkeytype.nvim

Practice typing in a floating Neovim window. The word list and short passages are original, and tests run offline. This independent plugin has no affiliation with Monkeytype.

## Demo

[![Watch a typing test with a mint caret, live WPM and accuracy charts](docs/typing.png)](docs/demos/typing.mp4)

[Watch the full test](docs/demos/typing.mp4) (15 seconds, silent). Follow the caret as three typos are corrected with Backspace, then compare speed and accuracy on the results screen.

[See how uncorrected mistakes are scored](docs/demos/errors.mp4) (15 seconds, silent). This run ends with one wrong, one extra and one missing character.

## Try it

Use Neovim 0.10 or later. From the repository root, run

```sh
nix develop -c nvim --clean -i NONE --cmd 'set rtp^=. termguicolors' +"lua require('monkeytype').setup({history=false})" +Monkeytype
```

This preview disables history. For a permanent installation, place this checkout in your Neovim package directory (for example, `~/.local/share/nvim/site/pack/local/start/monkeytype.nvim`). Run `:Monkeytype`. No setup or runtime dependencies are required beyond Neovim.

## Controls

| Key          | Action                                                            |
| ------------ | ----------------------------------------------------------------- |
| Left / Right | Choose time, words, quote, custom or zen                          |
| Up / Down    | Cycle 15 / 30 / 60 / 120 seconds or 10 / 25 / 50 / 100 words      |
| F2           | Enter a duration or count (1–10000), or enter a custom passage    |
| F5 / F6      | Toggle punctuation / numbers for generated words                  |
| Space        | Submit the current word, including any mistakes                   |
| Backspace    | Undo one character, even across a word boundary                   |
| Enter        | Submit a word, finish zen, or retry the same test from results    |
| Tab          | Start fresh with the current settings                             |
| F4           | Show or hide the last eight runs before typing or after finishing |
| Esc          | Close                                                             |

Choose settings before typing. The clock starts on the first printable non-space character. The final matching word finishes automatically. Use Enter to submit a final word with errors. Zen accepts free typing. Custom text collapses whitespace between words. Input uses buffer-local Normal mode mappings for printable ASCII and additional characters in the custom passage. Complex graphemes, IMEs and pasted input are unsupported. The compact layout needs 40 columns and 15 rows. Use at least 60 columns and 22 rows for all hints.

In the night palette, white means correct, pink means wrong, shaded pink marks extra characters, and underlined gold marks skipped letters. The mint cell tracks the next character.

![Results from the same terminal session](docs/results.png)

WPM counts retained correct characters and separators after matching words at five characters per word. Raw speed counts all typing including corrected mistakes and submitted spaces. Accuracy counts wrong keys and premature word submissions against all typing. The error totals describe the final text. Consistency is 100 times one minus the coefficient of variation of sampled raw speeds, floored at zero. Consistency uses one-second raw speed samples and a final partial interval with input. WPM and raw WPM use a minimum duration of one second.

The mint chart shows cumulative WPM from zero to the highest sampled WPM. Gold shows cumulative accuracy from 0 to 100%. Read both from left to right. Each half-second bucket updates as you type. Long runs are resampled to fit, and results expand the timeline to the available width. Chart data stays in memory for the current run.

## Optional configuration

```lua
require("monkeytype").setup({
  mode = "time",
  time = 30,
  words = 25,
  text = "Bring your own words",
  punctuation = false,
  numbers = false,
  history = true,
  smooth = true,
  graphs = { live = true, results = true, wpm = true, accuracy = true },
  theme = "night",
})
```

All four graph settings default to `true`, including omitted keys. Use `live` and `results` to control each screen. The `wpm` and `accuracy` switches apply to both screens. A single chart uses the full width. With both charts hidden, you get more lines of typing and a compact results summary. Scores and history are unchanged.

To show charts only after finishing, use

```lua
require("monkeytype").setup({ graphs = { live = false } })
```

The caret moves immediately in whole terminal cells. The previous cell fades for about 54 ms on adjacent steps. New input cancels the fade, and wrapping and resizing snap into place. Set `smooth = false` for instant movement without a trail.

Use `"paper"` for a light theme or pass seven hex colors in order for background, muted text, correct text, accent, mistakes, extra background and missing letters. History appends scores and timestamps to `vim.fn.stdpath("data") .. "/monkeytype.jsonl"`. It excludes typed text. Set `history = false` to disable it.

## Development

```sh
nix develop -c skills install --frozen-lockfile
nix develop -c nvim --clean --headless --cmd 'set rtp^=.' -c 'runtime plugin/monkeytype.lua' -l tests/run.lua
nix fmt
nix flake check
```

The first command restores the optional project skills from their lock. Check local skill edits before restoring. Treefmt runs nixfmt, StyLua and Prettier for Nix, Lua and Markdown. Generated locks, downloaded skills, vendor files, environment files, build outputs and PNG captures are excluded. The license is plain text and there are no extensionless scripts. Screenshots and video are rendered from tmux terminal captures. The terminal’s hardware cursor is absent from those captures.
