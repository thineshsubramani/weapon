FROM alpine:3.20

# Optimizing to Keep this minimal

RUN apk update && apk add --no-cache \
    curl git make curl tar python3 zsh neovim\
    && rm -rf /usr/share/zsh/functions/Completion/Alpine \
      /usr/share/zsh/functions/Completion/Linux

ENV GO_VERSION=1.26.6
RUN curl -fsSL https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz| tar -C /usr/local -xz
ENV PATH=$PATH:/usr/local/go/bin

RUN sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
    && git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git  ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions \ 
    && git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting.git  ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting \
        && rm -rf /root/.oh-my-zsh/.git \
             /root/.oh-my-zsh/custom/plugins/zsh-autosuggestions/.git \
             /root/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting/.git

    
RUN git clone --depth=1 https://github.com/NvChad/starter ~/.config/nvim 
COPY mappings.lua chadrc.lua /root/.config/nvim/lua/
RUN nvim --headless "+Lazy! sync" +qa \
    && rm -rf /root/.config/nvim/.git \
    && rm -rf /root/.cache/nvim /root/.local/state/nvim/log

COPY .zshrc /home/.zshrc
WORKDIR /home
ENV SHELL=/bin/zsh
CMD ["zsh"]
