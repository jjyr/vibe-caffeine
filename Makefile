.PHONY: build release clean install run

APP_NAME = VibeCaffeine
BUILD_DIR = .build
RELEASE_DIR = $(BUILD_DIR)/release
APP_BUNDLE = $(BUILD_DIR)/$(APP_NAME).app
INSTALL_DIR = /Applications
VERSION = $(shell cat version)

# Build in debug mode
build:
	swift build

# Build in release mode and create .app bundle
release:
	swift build -c release
	@mkdir -p "$(APP_BUNDLE)/Contents/MacOS"
	@mkdir -p "$(APP_BUNDLE)/Contents/Resources"
	@cp "$(RELEASE_DIR)/$(APP_NAME)" "$(APP_BUNDLE)/Contents/MacOS/"
	@./scripts/generate-info-plist.sh "$(APP_BUNDLE)/Contents/Info.plist"
	@cp Resources/AppIcon.icns "$(APP_BUNDLE)/Contents/Resources/"
	@echo "Built $(APP_BUNDLE) (v$(VERSION))"

# Clean build artifacts
clean:
	swift package clean
	rm -rf "$(APP_BUNDLE)"

# Install to /Applications
install: release
	@rm -rf "$(INSTALL_DIR)/$(APP_NAME).app"
	@cp -R "$(APP_BUNDLE)" "$(INSTALL_DIR)/"
	@echo "Installed to $(INSTALL_DIR)/$(APP_NAME).app"

# Run the app (debug build)
run: build
	"$(BUILD_DIR)/debug/$(APP_NAME)"

# Run the app bundle
run-app: release
	open "$(APP_BUNDLE)"
