.PHONY: build run clean test help

# Build configuration
SWIFT = swift
BUILD_DIR = .build
RELEASE_DIR = $(BUILD_DIR)/release

# App name
APP_NAME = DoHDNS

help: ## Show this help message
	@echo "Available targets:"
	@echo "  build    - Build the app in release mode"
	@echo "  run      - Build and run the app (requires sudo for port 53)"
	@echo "  clean    - Clean build artifacts"
	@echo "  test     - Run tests (if any)"
	@echo "  help     - Show this help message"

build: ## Build the app in release mode
	$(SWIFT) build -c release

run: build ## Build and run the app
	@echo "Note: This app requires root privileges to bind to port 53"
	@echo "Running with sudo..."
	sudo $(RELEASE_DIR)/$(APP_NAME)

clean: ## Clean build artifacts
	$(SWIFT) package clean
	rm -rf $(BUILD_DIR)

test: ## Run tests
	$(SWIFT) test

install: build ## Install the app (requires sudo)
	@echo "Installing $(APP_NAME)..."
	sudo cp $(RELEASE_DIR)/$(APP_NAME) /usr/local/bin/
	sudo chmod +x /usr/local/bin/$(APP_NAME)
	@echo "Installed to /usr/local/bin/$(APP_NAME)"

uninstall: ## Uninstall the app
	@echo "Uninstalling $(APP_NAME)..."
	sudo rm -f /usr/local/bin/$(APP_NAME)
	@echo "Uninstalled $(APP_NAME)"


