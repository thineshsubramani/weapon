# syntax=docker/dockerfile:1
ARG PROFILE=base
FROM debian:trixie-slim AS seed
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git ripgrep fd-find unzip \
    && rm -rf /var/lib/apt/lists/* \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd

# Upstream Neovim 0.12.3, independent of the distro package version.
# Detect the target Debian userspace even when the builder supplies no platform args.
RUN set -eu; arch="$(dpkg --print-architecture)"; case "$arch" in \
      amd64) cpu=x86_64; sum=c441b547142860bf01bcce39e36cbed185c41112813e15443b16e5237750724d ;; \
      arm64) cpu=arm64; sum=e055af73fa9c72b37456da8d204fa5c09850bc07e80e9176fe3b87d4afb7a3fc ;; \
      *) echo "Unsupported architecture: $arch" >&2; exit 1 ;; \
    esac; \
    curl --retry 3 -fsSL "https://github.com/neovim/neovim/releases/download/v0.12.3/nvim-linux-$cpu.tar.gz" -o /tmp/nvim.tgz; \
    echo "$sum  /tmp/nvim.tgz" | sha256sum -c -; \
    tar -xzf /tmp/nvim.tgz --strip-components=1 -C /usr/local; rm /tmp/nvim.tgz

ENV XDG_CONFIG_HOME=/opt/weapon HOME=/tmp/weapon SHELL=/bin/bash GIT_TERMINAL_PROMPT=0
ARG NVIM_CONFIG=nvim-beta
COPY ${NVIM_CONFIG}/ /opt/weapon/nvim/
COPY tests/smoke.lua /opt/weapon/smoke.lua
COPY scripts/container.sh /usr/local/bin/weapon
# First boot resolves the checked-in pins. Keep both plugins and compiled highlights.
RUN chmod 755 /usr/local/bin/weapon && nvim --headless -n -i NONE '+lua dofile("/opt/weapon/smoke.lua")' '+qa!' \
    && mv "$HOME/.local/share/nvim" /opt/weapon/seed \
    && find /opt/weapon/seed -name .git -type d -prune -exec rm -rf '{}' + \
    && rm -rf "$HOME"

# Small offline editor. No compiler, plugin history or package downloader.
FROM debian:trixie-slim AS base
RUN apt-get update && apt-get install -y --no-install-recommends ripgrep fd-find libstdc++6 \
    && rm -rf /var/lib/apt/lists/* && ln -s /usr/bin/fdfind /usr/bin/fd
COPY --from=seed /usr/local/ /usr/local/
COPY --from=seed /opt/weapon/ /opt/weapon/
COPY .bashrc /opt/weapon/.bashrc
COPY shell/ /opt/weapon/shell/
ENV XDG_CONFIG_HOME=/opt/weapon HOME=/tmp/weapon SHELL=/bin/bash WEAPON_OFFLINE=1
# Empty scratch directory for arbitrary --user IDs. Bind mounts retain host permissions.
WORKDIR /workspace
RUN chmod 1777 /workspace
USER 1000:1000
ENTRYPOINT ["/usr/local/bin/weapon"]

FROM base AS tools
USER root
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates curl unzip \
    && rm -rf /var/lib/apt/lists/*
USER 1000:1000

# Only this optional stage downloads Oh My Zsh and its two external plugins.
FROM seed AS zsh-seed
RUN set -eu; \
    fetch() { git init -q "$3"; git -C "$3" fetch -q --depth=1 "https://github.com/$1.git" "$2"; \
      git -C "$3" checkout -q --detach "$2"; rm -rf "$3/.git"; }; \
    fetch ohmyzsh/ohmyzsh 85eb471f60886ff4344dc7ede65b247640ccb287 /omz; \
    fetch zsh-users/zsh-autosuggestions 85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5 /omz/custom/plugins/zsh-autosuggestions; \
    fetch zsh-users/zsh-syntax-highlighting 018091c7374aaa1ff5dd352e9c180fbe3dcdab28 /omz/custom/plugins/zsh-syntax-highlighting

FROM tools AS zsh
USER root
RUN apt-get update && apt-get install -y --no-install-recommends zsh \
    && rm -rf /var/lib/apt/lists/*
COPY --from=zsh-seed /omz/ /opt/weapon/omz/
COPY .zshrc /opt/weapon/.zshrc
ENV SHELL=/bin/zsh ZSH_CACHE_DIR=/tmp/weapon/.cache/oh-my-zsh
USER 1000:1000

# Copy the actual compiler and Cargo, without writable rustup proxies or downloads at startup.
FROM rust:1.100.1-slim-trixie AS rustdist
RUN mv "$(rustc --print sysroot)" /opt/rust && chmod -R go-w /opt/rust

FROM tools AS rust
USER root
RUN apt-get update && apt-get install -y --no-install-recommends gcc libc6-dev \
    && rm -rf /var/lib/apt/lists/*
COPY --from=rustdist /opt/rust/ /opt/rust/
ENV CARGO_HOME=${HOME}/.cargo PATH="/opt/rust/bin:${HOME}/.cargo/bin:${PATH}"
USER 1000:1000

FROM golang:1.26.6-trixie AS gobuild
# Retry interrupted module downloads over HTTP/1.1 with checksum verification intact.
RUN set -eu; \
    for tool in golang.org/x/tools/gopls@v0.22.0 github.com/go-delve/delve/cmd/dlv@v1.26.0; do \
      go install "$tool" || ( \
        export GODEBUG=http2client=0; \
        sleep 2; go install "$tool" || { sleep 4; go install "$tool"; }; \
      ) || exit 1; \
    done; \
    go clean -cache -modcache

FROM tools AS go
COPY --from=gobuild /usr/local/go /usr/local/go
COPY --from=gobuild /go/bin/ /usr/local/bin/
ENV PATH="/usr/local/go/bin:${PATH}"

FROM rust AS go-rust
COPY --from=gobuild /usr/local/go /usr/local/go
COPY --from=gobuild /go/bin/ /usr/local/bin/
ENV PATH="/usr/local/go/bin:${PATH}"

FROM tools AS python
USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-venv python3-pylsp \
    && rm -rf /var/lib/apt/lists/*
USER 1000:1000

FROM python AS full
USER root
RUN apt-get update && apt-get install -y --no-install-recommends nodejs npm \
    && npm install -g --no-audit --no-fund vscode-langservers-extracted@4.10.0 typescript@5 typescript-language-server@4 \
    && npm cache clean --force && rm -rf /var/lib/apt/lists/* "$HOME"
COPY --from=gobuild /usr/local/go /usr/local/go
COPY --from=gobuild /go/bin/ /usr/local/bin/
ENV PATH="/usr/local/go/bin:${PATH}"
USER 1000:1000

# Plain docker build defaults to the editor, not the full toolchain.
FROM ${PROFILE} AS weapon
