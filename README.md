# Weapon · Mark 46

My Neovim armor, Bash and Zsh. I install the [tools](requirements.yaml) myself. Weapon links the configs.

*Note: This isn't intended for public use just yet it's a promising, premature Neovim plugin I built with the help of AI (more of an accidental invention, really). I might officially release it once I've put it through some solid daily testing. Feel free reach out!*

## Install

Clone somewhere permanent, outside the config folders. On Termux use your home directory.

```sh
git clone https://github.com/thineshsubramani/weapon.git
cd weapon
./install.sh --dry-run all
./install.sh all
```

Pick just what you want with `./install.sh bash zsh`, `./install.sh nvim` or `./install.sh all --exclude zsh`. Neovim needs 0.12+, Git and internet on first launch.

Windows 11 (Neovim only) — `.\install.ps1 nvim` links a directory junction. Undo with `.\install.ps1 -Rollback`. The original `nvim -l install.lua` and `--undo` still work.

- **Update** — `git pull --ff-only`, reopen the shell or editor. Use `:Lazy restore` for changed pins.
- **Check** — `./install.sh --status`
- **Undo** — `./install.sh --rollback zsh` or `./install.sh --rollback all`. Keep the neighboring `.before-weapon` backups and `.weapon-state` files until then.

## Neovim profiles

Close Neovim before switching. The former beta is now the default. Existing links keep working until you switch.

```sh
./install.sh nvim             # Default (nvim-beta/)
./install.sh --mobile nvim    # Termux tablet (nvim-mobile/)
LEGACY=1 ./install.sh nvim    # Previous config (nvim/)
./install.sh --doctor         # Check the active profile
```

Use `make install` or `make install LEGACY=1`. On Windows use `.\install.ps1` or `.\install.ps1 -Legacy`. Profiles keep separate plugins and theme caches. First launch needs internet. `--rollback nvim` restores the original pre-Weapon config.

### Termux tablet

Run `./install.sh --mobile` in the checkout and open Neovim once online. Switch back with `./install.sh nvim`. Desktop and Docker stay on their existing profiles.

- `Alt+h/j/k/l` moves like arrows, including in the terminal. `Space h` opens the shell, `Space H` toggles it and `Ctrl+q` jumps back.
- `Alt+f/m` opens Sheet with six suggestions. `Alt+c` toggles code colors. Code completion is manual with `Ctrl+Space`. Use `R` in the tree to refresh.
- If scrolling leaves gaps in adjacent panes, launch with `TERM=screen-256color nvim` in local Termux. This avoids the slower redraw fallback. Keep your global TERM unchanged.

## Terminal icons

Fonts are opt-in. Run `./install.sh fonts` or `./install.sh all fonts` on the terminal device with Git and curl. `all` alone skips fonts.

- Fedora / Ubuntu — select **JetBrainsMonoNL Nerd Font Mono** in your terminal profile.
- Termux — run in Termux itself. Weapon backs up your font and reloads settings.
- UserLAnd / SSH / Docker — use the client’s font. If it cannot load fonts, try `WEAPON_TEXT_ICONS=1 nvim` for text labels on common file types.

Check with `./install.sh --status fonts`. Restore with `./install.sh --rollback fonts`.

## Customizing Command

[Bash](.bashrc) loads my original config first. [Zsh](.zshrc) uses Oh My Zsh if installed, the clean theme, Git, autosuggestions and syntax highlighting. Override settings in `~/.zshrc.settings`. Put personal tweaks in `~/.bashrc.local` or `~/.zshrc.local`.

- [Shared aliases](shell/aliases.sh) — `gop`, `rup`, `bap`, `ep`, `np` open projects. `s` runs [Sheet CLI](https://github.com/thineshsubramani/sheet-cli).
- [Keys](nvim-beta/lua/mappings.lua) — `Space r` runs, `Space h` opens the same shell, `Ctrl+q` jumps back. Add languages in [runners.lua](nvim-beta/lua/weapon/runners.lua).
- [Sheet](nvim-beta/lua/plugins/sheet.lua) — `Alt+f` sidebar, `Alt+m` float. Try `sheet commands`, `sheet keys` or `cmp go rust struct`.
- New shell config? Add a file under `shell/` and source it beside the aliases. Keep secrets outside Git.

## Docker

Every image includes Neovim and pinned plugins. Default is Bash without Go. Pick `zsh` for the configured shell or `go`, `rust`, `go-rust`, `python` or `full` (Go, Python and Node.js). Rust includes `rustc`, Cargo and a native linker. `go+rust` also selects `go-rust`.

```sh
make build smoke
make build smoke PROFILE=zsh
make build smoke PROFILE=rust
make build smoke shell PROFILE=go-rust
make build smoke PROFILE=ALL   # alias for full
make edit PROFILE=zsh PROJECT=../my-api FILE=main.go
make shell PROFILE=zsh
```

Use `make build smoke shell PROFILE=go-rust` for the default editor. Add `LEGACY=1` to each command for `weapon:go-rust-legacy`. Docker leaves host links alone.

Start in Bash or Zsh and run `nvim` when ready. Only `make edit` opens the editor directly. Mount a writable project to keep changes after exit. Without a mount, `/workspace` is temporary.

```sh
docker run --rm -it --user "$(id -u):$(id -g)" \
  --mount "type=bind,src=$PWD,dst=/workspace" weapon:zsh
```

For inspection, add `,readonly` after `/workspace`. Publish with `make push PROFILE=zsh` after signing in to GHCR.
