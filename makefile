PROFILE ?= base
ifneq ($(filter ALL all FULL,$(PROFILE)),)
override PROFILE := full
endif
ifneq ($(filter rust-go rust+go go+rust,$(PROFILE)),)
override PROFILE := go-rust
endif
ifeq ($(filter base zsh go rust go-rust python full,$(PROFILE)),)
$(error Unknown PROFILE. Choose base, zsh, go, rust, go-rust, python or full)
endif
LEGACY ?= 0
ifeq ($(LEGACY),1)
CONFIG_DIR := nvim
TAG := $(PROFILE)-legacy
else ifeq ($(LEGACY),0)
CONFIG_DIR := nvim-beta
TAG := $(PROFILE)
else
$(error LEGACY must be 0 or 1)
endif
REGISTRY ?= ghcr.io/thineshsubramani/weapon
IMAGE ?= weapon:$(TAG)
PROJECT ?= $(CURDIR)
RUN = docker run --rm --hostname weapon --user "$$(id -u):$$(id -g)"
MOUNT = --mount "type=bind,src=$(abspath $(PROJECT)),dst=/workspace"

.PHONY: help install undo build edit shell test smoke clean push
help:
	@echo 'make install | undo'
	@echo 'make build | edit | shell | smoke | clean    PROFILE=base|zsh|go|rust|go-rust|python|full (ALL = full)'
	@echo 'LEGACY=1 selects the old editor and separate -legacy Docker tags.'
	@echo 'make edit PROJECT=../repo FILE=main.go'

install:
	nvim -l install.lua $(if $(filter 1,$(LEGACY)),--legacy,--default)
undo:
	nvim -l install.lua --undo

build:
	docker build --build-arg NVIM_CONFIG="$(CONFIG_DIR)" --target "$(PROFILE)" -t "$(IMAGE)" .
edit:
	$(RUN) -it $(MOUNT) "$(IMAGE)" nvim $(if $(FILE),-- "$(FILE)")
shell test:
	$(RUN) -it $(MOUNT) "$(IMAGE)"
smoke:
	$(RUN) --network none -e WEAPON_EXPECT_LEGACY="$(LEGACY)" -e WEAPON_TEST="$(PROFILE)" "$(IMAGE)" --headless -i NONE -n '+lua dofile("/opt/weapon/smoke.lua")' '+qa!'
	$(RUN) --network none "$(IMAGE)" --shell -ic 'test -f "$$HOME/.config/nvim/init.lua" && alias gop rup bap ep np s'
	@if [ "$(PROFILE)" = zsh ]; then \
	  $(RUN) --network none "$(IMAGE)" --shell -ic '[[ $$ZSH_THEME = clean ]] && (( $$+functions[_zsh_highlight] && $$+functions[_zsh_autosuggest_start] ))'; \
	fi
push: smoke
	docker tag "$(IMAGE)" "$(REGISTRY):$(TAG)"
	docker push "$(REGISTRY):$(TAG)"
clean:
	docker image rm "$(IMAGE)"
