PROFILE ?= base
ifneq ($(filter ALL all FULL,$(PROFILE)),)
override PROFILE := full
endif
ifeq ($(filter base zsh go python full,$(PROFILE)),)
$(error Unknown PROFILE. Choose base, zsh, go, python or full)
endif
REGISTRY ?= ghcr.io/thineshsubramani/weapon
IMAGE ?= weapon:$(PROFILE)
PROJECT ?= $(CURDIR)
RUN = docker run --rm --user "$$(id -u):$$(id -g)"
MOUNT = --mount "type=bind,src=$(abspath $(PROJECT)),dst=/workspace"

.PHONY: help install undo build edit shell test smoke clean push
help:
	@echo 'make install | undo'
	@echo 'make build | edit | shell | smoke | clean    PROFILE=base|zsh|go|python|full (ALL = full)'
	@echo 'make edit PROJECT=../repo FILE=main.go'

install:
	nvim -l install.lua
undo:
	nvim -l install.lua --undo

build:
	docker build --target "$(PROFILE)" -t "$(IMAGE)" .
edit test:
	$(RUN) -it $(MOUNT) "$(IMAGE)" $(if $(FILE),-- "$(FILE)")
shell:
	$(RUN) -it $(MOUNT) "$(IMAGE)" --shell
smoke:
	$(RUN) --network none -e WEAPON_TEST="$(PROFILE)" "$(IMAGE)" --headless -i NONE -n '+lua dofile("/opt/weapon/smoke.lua")' '+qa!'
	$(RUN) --network none "$(IMAGE)" --shell -ic 'test -f "$$HOME/.config/nvim/init.lua" && alias gop rup bap ep np s'
	@if [ "$(PROFILE)" = zsh ]; then \
	  $(RUN) --network none "$(IMAGE)" --shell -ic '[[ $$ZSH_THEME = clean ]] && (( $$+functions[_zsh_highlight] && $$+functions[_zsh_autosuggest_start] ))'; \
	fi
push: smoke
	docker tag "$(IMAGE)" "$(REGISTRY):$(PROFILE)"
	docker push "$(REGISTRY):$(PROFILE)"
clean:
	docker image rm "$(IMAGE)"
