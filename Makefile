SDK       := $(shell xcrun --show-sdk-path)
CC        := xcrun clang
INSTALL_NAME := /Library/Apple/usr/lib/libhomeroost.dylib
COMMON_FLAGS := -Wall -Wextra -Werror -O2 -fobjc-arc -isysroot $(SDK) -mmacosx-version-min=15.0
DYLIB_FLAGS  := $(COMMON_FLAGS) -dynamiclib -framework Foundation -Wl,-no_warn_inits -Wl,-not_for_dyld_shared_cache -install_name $(INSTALL_NAME)

BUILD_DIR := build
SRC       := src/homeroost.m
TEST_SRC  := tests/test_shim.m

HOST_ARCH := $(shell uname -m)

.PHONY: all universal x86_64 arm64e test test_arm64e clean

all: universal

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

x86_64: $(BUILD_DIR)/libhomeroost_x86_64.dylib
$(BUILD_DIR)/libhomeroost_x86_64.dylib: $(SRC) | $(BUILD_DIR)
	$(CC) -arch x86_64 $(DYLIB_FLAGS) -o $@ $<

arm64e: $(BUILD_DIR)/libhomeroost_arm64e.dylib
$(BUILD_DIR)/libhomeroost_arm64e.dylib: $(SRC) | $(BUILD_DIR)
	$(CC) -arch arm64e $(DYLIB_FLAGS) -o $@ $<

universal: $(BUILD_DIR)/libhomeroost.dylib
$(BUILD_DIR)/libhomeroost.dylib: $(BUILD_DIR)/libhomeroost_x86_64.dylib $(BUILD_DIR)/libhomeroost_arm64e.dylib
	lipo -create -output $@ $^
	codesign -f -s - --timestamp=none $@

$(BUILD_DIR)/test_shim: $(TEST_SRC) | $(BUILD_DIR)
	$(CC) -arch $(HOST_ARCH) $(COMMON_FLAGS) -framework Foundation -o $@ $<
	codesign -f -s - --timestamp=none $@

$(BUILD_DIR)/test_shim_arm64: $(TEST_SRC) | $(BUILD_DIR)
	$(CC) -arch arm64 $(COMMON_FLAGS) -framework Foundation -o $@ $<
	codesign -f -s - --timestamp=none $@

$(BUILD_DIR)/test_shim_arm64e: $(TEST_SRC) | $(BUILD_DIR)
	$(CC) -arch arm64e $(COMMON_FLAGS) -framework Foundation -o $@ $<
	codesign -f -s - --timestamp=none $@

test: universal $(BUILD_DIR)/test_shim
	@echo "--- [1/6] Pure baseline (no dylib) ---"
	./$(BUILD_DIR)/test_shim
	@echo "--- [2/6] Non-target process guard (dylib inserted without HOMEROOST_TEST_MODE) ---"
	DYLD_INSERT_LIBRARIES=$(CURDIR)/$(BUILD_DIR)/libhomeroost.dylib ./$(BUILD_DIR)/test_shim --expect-baseline
	@echo "--- [3/6] Kill-switch (HOMEROOST_DISABLE=1) ---"
	HOMEROOST_TEST_MODE=1 HOMEROOST_DISABLE=1 DYLD_INSERT_LIBRARIES=$(CURDIR)/$(BUILD_DIR)/libhomeroost.dylib ./$(BUILD_DIR)/test_shim
	@echo "--- [4/6] Full injected (dlopen) ---"
	HOMEROOST_TEST_MODE=1 DYLD_INSERT_LIBRARIES=$(CURDIR)/$(BUILD_DIR)/libhomeroost.dylib ./$(BUILD_DIR)/test_shim
	@echo "--- [5/6] Matter opt-out (HOMEROOST_DISABLE_MATTER=1) ---"
	HOMEROOST_TEST_MODE=1 HOMEROOST_DISABLE_MATTER=1 DYLD_INSERT_LIBRARIES=$(CURDIR)/$(BUILD_DIR)/libhomeroost.dylib ./$(BUILD_DIR)/test_shim
	@echo "--- [6/6] NSBundle late-load path (--load-via-bundle) ---"
	HOMEROOST_TEST_MODE=1 DYLD_INSERT_LIBRARIES=$(CURDIR)/$(BUILD_DIR)/libhomeroost.dylib ./$(BUILD_DIR)/test_shim --load-via-bundle

test_arm64e: universal $(BUILD_DIR)/test_shim_arm64e
	@echo "Built $(BUILD_DIR)/test_shim_arm64e for Apple Silicon testing"

clean:
	rm -rf $(BUILD_DIR)
