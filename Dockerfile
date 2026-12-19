# syntax=docker/dockerfile:1
FROM debian:trixie-slim AS base
ARG TARGETARCH
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git ripgrep fd-find unzip zsh \
    && rm -rf /var/lib/apt/lists/* \
    && ln -s /usr/bin/fdfind /usr/local/bin/fd

# Upstream Neovim 0.12.3, independent of the distro package version.
RUN set -eu; case "$TARGETARCH" in \
      amd64) cpu=x86_64; sum=c441b547142860bf01bcce39e36cbed185c41112813e15443b16e5237750724d ;; \
      arm64) cpu=arm64; sum=e055af73fa9c72b37456da8d204fa5c09850bc07e80e9176fe3b87d4afb7a3fc ;; \
      *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    curl --retry 3 -fsSL "https://github.com/neovim/neovim/releases/download/v0.12.3/nvim-linux-$cpu.tar.gz" -o /tmp/nvim.tgz; \
    echo "$sum  /tmp/nvim.tgz" | sha256sum -c -; \
    tar -xzf /tmp/nvim.tgz --strip-components=1 -C /usr/local; rm /tmp/nvim.tgz

ENV XDG_CONFIG_HOME=/opt/weapon HOME=/tmp/weapon SHELL=/bin/bash GIT_TERMINAL_PROMPT=0
COPY nvim/ /opt/weapon/nvim/
COPY tests/smoke.lua /opt/weapon/smoke.lua
COPY --chmod=755 scripts/container.sh /usr/local/bin/weapon
# First boot resolves the checked-in pins. Keep both plugins and compiled highlights.
RUN nvim --headless -n -i NONE '+lua dofile("/opt/weapon/smoke.lua")' '+qa!' \
    && mv "$HOME/.local/share/nvim" /opt/weapon/seed \
    && rm -rf "$HOME"

ENV WEAPON_OFFLINE=1
WORKDIR /workspace
USER 1000:1000
ENTRYPOINT ["/usr/local/bin/weapon"]

FROM golang:1.26.6-trixie AS gobuild
RUN --mount=type=cache,target=/go/pkg/mod --mount=type=cache,target=/root/.cache/go-build \
    go install golang.org/x/tools/gopls@v0.22.0 \
    && go install github.com/go-delve/delve/cmd/dlv@v1.26.0

FROM base AS go
COPY --from=gobuild /usr/local/go /usr/local/go
COPY --from=gobuild /go/bin/ /usr/local/bin/
ENV PATH="/usr/local/go/bin:${PATH}"

FROM base AS python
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
