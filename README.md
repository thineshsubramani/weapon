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

## What I use

| Keys | Action |
| --- | --- |
| `Ctrl+q` | Jump between code and shell |
| `Space r` | Run the current Go or Python file |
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
