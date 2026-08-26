# Variables for absolute control
IMAGE_NAME = weapon
IMAGE_TAG  = v1.0.0
FULL_IMAGE = $(IMAGE_NAME):$(IMAGE_TAG)
CONTAINER_NAME = weapon-live
CACHE_VOLUME = nvim_test_cache_vol
WORKSPACE_DIR = $(shell pwd)

.PHONY: help build test test-bin test-etc clean nuclear

# Default target when you just type 'make'
help:
	@echo "Available commands:"
	@echo "  make build    - Build and tag image directly using Dockerfile"
	@echo "  make test     - Run interactive test mapping current directory to /workspace"
	@echo "  make test-bin - Mount host /bin to container /root/host_bin (Leverage host tools)"
	@echo "  make test-etc - Mount host /etc to container /root/host_etc (Test full RW access)"
	@echo "  make clean    - Force stop test container and remove named volume"
	@echo "  make nuclear  - Remove container, volume, image, and free build cache"

# Helper to ensure cache volume exists safely without throwing errors
_create_vol:
	@docker volume inspect $(CACHE_VOLUME) >/dev/null 2>&1 || docker volume create $(CACHE_VOLUME)


build:
	@echo "Building image from Dockerfile: $(FULL_IMAGE)..."
	docker build --no-cache -t $(FULL_IMAGE) .

# 2. Run the interactive test with manual volume, security, and lifecycle flags
test:
	@echo "Creating test cache volume if it does not exist..."
	@docker volume create $(CACHE_VOLUME) > /dev/null
	@echo "Launching live test environment..."
	docker run --rm -it \
		--name $(CONTAINER_NAME) \
		--security-opt label=disable \
		-v "$(WORKSPACE_DIR)":/workspace:Z \
		-v $(CACHE_VOLUME):/root/.cache/nvim \
		$(FULL_IMAGE)


# 3. Mount host /bin safely into the container's home directory
test-bin: _create_vol
	@echo "Launching environment with host /bin mounted inside container /root/host_bin..."
	docker run --rm -it \
		--name $(CONTAINER_NAME) \
		--security-opt label=disable \
		-v "$(WORKSPACE_DIR)":/workspace:Z \
		-v /bin:/root/host_bin:ro \
		-v $(CACHE_VOLUME):/root/.cache/nvim \
		$(FULL_IMAGE)

# 4. Mount host /etc in Read-Write mode to test host file modification boundaries
test-etc: _create_vol
	@echo "Launching environment with host /etc mounted Read-Write inside container /root/host_etc..."
	docker run --rm -it \
		--name $(CONTAINER_NAME) \
		--security-opt label=disable \
		-v "$(WORKSPACE_DIR)":/workspace:Z \
		-v /etc:/root/host_etc:rw,z \
		-v $(CACHE_VOLUME):/root/.cache/nvim \
		$(FULL_IMAGE)


# 3. Clean up specific container instances and volumes
clean:
	@echo "Stopping and removing container $(CONTAINER_NAME) if active..."
	@docker rm -f $(CONTAINER_NAME) 2>/dev/null || true
	@echo "Removing named test volume..."
	@docker volume rm -f $(CACHE_VOLUME) 2>/dev/null || true

# 4. Total system purge using direct Docker engine commands
nuclear: clean
	@echo "Deleting Docker image: $(FULL_IMAGE)..."
	@docker rmi -f $(FULL_IMAGE) 2>/dev/null || echo "Image already removed."
	@echo "Purging local Docker build cache..."
	docker builder prune -f
	@echo "System is 100% clean!"

