# Good Weapons

My Neovim setup. Same keys on my desktop, tablet and servers.

## New machine

Get Git, [Neovim 0.12+](https://github.com/neovim/neovim/releases) and ripgrep.
On Windows, use PowerShell. On Android, clone inside Termux home.

```sh
# Termux only
pkg install git neovim ripgrep
```

```sh
git clone https://github.com/thineshsubramani/weapon.git
cd weapon
nvim -l install.lua
nvim
```

First launch needs internet. The installer backs up your config as `nvim.before-weapon`
and links [nvim/](nvim/) to the right place. Windows uses a directory junction.
Keep the checkout where it is.

- Update from this folder with `git pull --ff-only`. Run `:Lazy restore` if the plugin pins changed.
- Undo with `nvim -l install.lua --undo`. This restores the config and leaves plugin data alone.

## Sheet lookup

[Sheet settings](nvim/lua/plugins/sheet.lua) live in one Lazy plugin spec. Remove any older hand-written Sheet entry from lua/plugins/init.lua to avoid duplicate mappings. No CLI is required.

Use Alt+F for the right sidebar or Alt+M for the floating lookup. Enter `go for cond struct` or `rust borrow`. Esc returns to editing and keeps a dock open. Use `:SheetFocus` to resume typing and Alt+C in search to toggle syntax colors. Set `cards = false` for a transparent split. Float transparency uses `blend`.

Set `max_cards` in the Sheet settings for the persistent page size. Use `:SheetLimit 5` for the current session. Ctrl+Right and Ctrl+Left page through results in the prompt. Try `linux net`, `linux proc`, `linux sys`, or `linux io iostat`.

- Run `:SheetUpdate` for only the plugin and bundled data. Restart Neovim after Lazy finishes. This updates the local state lock and leaves the Git template alone.
- For the version pinned by Weapon, pull Weapon, restart Neovim and run `:Lazy restore cheatsheet` after the lock template refreshes. Offline images need a rebuild.
- To publish a new shared pin, change only the cheatsheet commit in nvim/lazy-lock.json and run the smoke checks.

## What I use

| Keys | Action |
| --- | --- |
| `Ctrl+q` | Jump between code and shell |
| `Space r` | Run the current Go, Python, Bash or Rust file |
| `Space fm` | Format |
| `Space db` / `Space dc` | Breakpoint / continue |
| `Space dgt` / `Space dgl` | Debug Go test / last test |
| `jk` | Leave Insert on desktop |
| `Alt+h/j/k/l` | Arrows in Neovim on Termux. Use Esc to leave Insert |

Install the runtime you need. For Go, add `gopls` and `dlv`. Use `:MasonInstall gopls delve`
on desktop or `pkg install golang gopls delve` in Termux. Restart Neovim after adding tools.
[Language servers](nvim/lua/configs/lspconfig.lua) start when the binary is available.

## Server with Docker

No Neovim on the host? Build once, then mount the project.

```sh
make build PROFILE=go
make smoke PROFILE=go
make edit PROFILE=go PROJECT=../my-api FILE=main.go
```

| Profile | Included |
| --- | --- |
| `base` | Neovim, plugins, Git, ripgrep, fd, Zsh |
| `go` | Base + Go, gopls, Delve |
| `python` | Base + Python, venv, pylsp |
| `full` (default) | Go + Python + Node, TypeScript, HTML and CSS servers |

From any project on Linux, no Makefile needed.

```sh
docker run --rm -it --user "$(id -u):$(id -g)" -v "$PWD:/workspace" weapon:go main.go
```

Only the mounted folder persists. Edits go straight to the host.
Use `make shell` for Zsh. For an offline server, transfer the matching architecture
with `docker save -o weapon.tar weapon:go` and `docker load -i weapon.tar`.
Project dependencies may still need a network.

## Adding more

One folder per tool. Neovim lives in [nvim/](nvim/). Bash and Zsh can get their own
folders later. The installer only links Neovim.

## Interactive file runner

Space r saves and runs the current Go, Python, Bash or Rust file in NvChad's horizontal Alt+h shell. The shell opens on demand, reappears when hidden, and remains interactive. Ctrl+q switches focus between code and this shell. The Termux arrow mappings are unchanged. Use Ctrl+q there to reach the shared terminal.

Run from an idle prompt. On Linux the runner checks the foreground process group to avoid typing into an active program. Finish that job or interrupt it in the terminal before running again. On Bash and Zsh each command runs in the file's directory (the package root for Cargo) in a subshell. Older output scrolls into history and the new command starts at the top of the pane. Long output scrolls normally. The Sheet sidebar defaults to 35 columns.


### Space r routing

| Current file | Command |
| --- | --- |
| test.go | go run test.go |
| app.py | python3 app.py (Python fallback on Windows) |
| build.sh or a Bash shebang | bash ./build.sh (no executable bit needed) |
| src/main.rs | cargo run, with --bin for a multi-binary package |
| src/bin/feed.rs | cargo run --bin feed |
| src/bin/worker/main.rs | cargo run --bin worker |
| examples/demo.rs | cargo run --example demo |
| tests/api.rs | cargo test --test api |

Install the relevant tools on PATH. Rust needs a Cargo project and uses asynchronous cargo metadata to resolve workspace members and custom target names. Shared modules use default-run, a sole binary or a picker. Library-only packages report that no binary exists. Bash is used for both sh and bash filetypes. Run only trusted projects. The offline image does not bundle Cargo.

To add a simple interpreter, add an entry such as `lua = file_runner("lua")` in [runners.lua](nvim/lua/weapon/runners.lua) and restart. Keys are Neovim filetypes. For a project-aware runner, call `done(directory, argv)` or `done(nil, message)`. Pass unquoted arguments. FileType registration, saving, quoting and Alt+h terminal reuse are shared.
