PROFILE ?= full
IMAGE ?= weapon:$(PROFILE)
PROJECT ?= $(CURDIR)
RUN = docker run --rm --user "$$(id -u):$$(id -g)"
MOUNT = --mount "type=bind,src=$(abspath $(PROJECT)),dst=/workspace"

.PHONY: help install undo build edit shell test smoke clean
help:
	@echo 'make install | undo'
	@echo 'make build | edit | shell | smoke | clean    PROFILE=base|go|python|full'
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
clean:
	docker image rm "$(IMAGE)"
