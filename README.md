# Weapon · Mark 45

My Neovim armor. Same keys on my desktop, Android tablet and servers.

## Clean install

Install Git, [Neovim 0.12+](https://github.com/neovim/neovim/releases) and ripgrep. On Termux, run `pkg install git neovim ripgrep` first.

Start in your home directory on Linux, macOS, Windows PowerShell or Termux. Keep the checkout there.

```sh
git clone https://github.com/thineshsubramani/weapon.git
cd weapon
nvim -l install.lua
nvim
```

The installer backs up your existing config to `nvim.before-weapon` and links [nvim/](nvim/) into place. First launch downloads the plugins. Install the runtimes you use on your PATH.

## My daily keys

| Keys | What I use them for |
| --- | --- |
| `Space r` | Save and run Go, Rust, Python or Bash in the same interactive shell |
| `Alt+h` / `Ctrl+q` | Toggle the horizontal terminal / jump between shell and code |
| `Space fm` | Format the file |
| `Space db` / `Space dc` | Toggle a breakpoint / start or continue debugging |
| `Space dgt` / `Space dgl` | Debug the current Go test / rerun the last one |
| `Alt+f` / `Alt+m` | Toggle Sheet in the sidebar / float |
| `jk` | Leave Insert on desktop |

On Termux, `Alt+h/j/k/l` are arrows. Use `Ctrl+q` for the terminal and `Esc` to leave Insert.

Run trusted files from an idle shell. Cargo picks the target automatically, including binaries, examples and tests.

For Go tools, run `:MasonInstall gopls delve` on desktop or `pkg install golang gopls delve` in Termux. With rustup, run `rustup component add rust-analyzer rust-src rustfmt`.

## Quick lookup

Press `Alt+f` for all topics. Type `help` to see them again or `go help` for Go keys. Try `go for cond struct`, `cmp go rust interface`, `bash loop` or `sre latency`.

- `Ctrl+u` clears the search. `Ctrl+d/b` scrolls. `Ctrl+Right/Left` changes pages.
- `Alt+t/y` cycles themes. `Alt+c` toggles syntax colors. `Esc` returns to code. Use `:SheetFocus` to resume a docked search.
- Try `:SheetTheme onyx-mint` or `:SheetLimit 5` for this session.

[Sheet CLI](https://github.com/thineshsubramani/sheet-cli) · Same references in your terminal. Optional for Neovim.

## Tune the armor

Edit the linked files in this checkout and restart Neovim. No reinstall needed.

| Change | File |
| --- | --- |
| Keys, editor options, theme | [mappings.lua](nvim/lua/mappings.lua) · [options.lua](nvim/lua/options.lua) · [chadrc.lua](nvim/lua/chadrc.lua) |
| Sheet width, card limit and colors | [sheet.lua](nvim/lua/plugins/sheet.lua) · edit `width`, `max_cards` and `theme` |
| Plugins, formatters and language servers | [plugins/init.lua](nvim/lua/plugins/init.lua) · [lspconfig.lua](nvim/lua/configs/lspconfig.lua) |
| Another `Space r` language | [runners.lua](nvim/lua/weapon/runners.lua) · add `lua = file_runner("lua"),` to the returned table |

## Update or undo

- **Weapon** — Run `git pull --ff-only` here, restart Neovim, then run `:Lazy restore`.
- **Sheet only** — Run `:SheetUpdate` and restart.
- **Undo** — Close Neovim. Run `nvim -l install.lua --undo` here to restore the previous config. Plugin data stays.

## Server without Neovim

From this folder with Docker and Make, point `PROJECT` and `FILE` at your code.

```sh
make build PROFILE=go
make smoke PROFILE=go
make edit PROFILE=go PROJECT=../my-api FILE=main.go
```

Profiles are `base`, `go`, `python` and `full` (default). Cargo is separate. Edits persist in the mounted project. Rebuild after plugin updates.
