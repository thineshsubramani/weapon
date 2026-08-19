# Variables for absolute control
IMAGE_NAME = weapon
IMAGE_TAG  = v1.0.0
FULL_IMAGE = $(IMAGE_NAME):$(IMAGE_TAG)
CONTAINER_NAME = weapon-live
CACHE_VOLUME = nvim_test_cache_vol
WORKSPACE_DIR = $(shell pwd)

.PHONY: help build test clean nuclear

# Default target when you just type 'make'
help:
	@echo "Available commands:"
	@echo "  make build   - Build and tag image directly using Dockerfile"
	@echo "  make test    - Run interactive test mapping current directory"
	@echo "  make clean   - Force stop test container and remove named volume"
	@echo "  make nuclear - Remove container, volume, image, and free build cache"

# 1. Build using direct Docker CLI with no-cache option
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

