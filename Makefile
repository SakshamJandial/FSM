# Final Makefile for ESP32 Bare-Metal Project

## --- Toolchain and Program Definitions ---
TOOLCHAIN_PREFIX := xtensa-esp32-elf-
CC := $(TOOLCHAIN_PREFIX)gcc
AS := $(TOOLCHAIN_PREFIX)as
LD := $(TOOLCHAIN_PREFIX)ld

## --- Project Files ---
SRC_C_FILES := main.c
SRC_S_FILES := startup.S
OBJ_FILES := $(SRC_C_FILES:.c=.o) $(SRC_S_FILES:.S=.o)
LINKER_SCRIPT := esp32.ld
ELF_FILE := blink.elf
BIN_FILE := blink.bin

## --- Build Flags ---
CFLAGS := -c -nostdlib -ffreestanding
LDFLAGS := -nostdlib -T $(LINKER_SCRIPT)

## --- Tool Options ---
# !! IMPORTANT: Change COM5 to your actual COM port!
PORT := COM5
FLASH_BAUD := 460800
# Standard baud rate for viewing boot logs and serial output
MONITOR_BAUD := 115200

# Add the new targets to the .PHONY list
.PHONY: all build flash erase clean monitor flash-monitor

## --- Build Targets ---
all: build
build: $(BIN_FILE)

$(BIN_FILE): $(ELF_FILE)
	@echo "--> Creating bootable binary: $(BIN_FILE)"
	python -m esptool --chip esp32 elf2image --flash-mode dio --flash-freq 40m --flash-size 2MB -o $(BIN_FILE) $(ELF_FILE)

$(ELF_FILE): $(OBJ_FILES)
	@echo "--> Linking: $(ELF_FILE)"
	$(LD) $(LDFLAGS) -o $(ELF_FILE) $(OBJ_FILES)

# Rule to compile C files
%.o: %.c
	@echo "--> Compiling C: $<"
	$(CC) $(CFLAGS) $< -o $@

# Rule to assemble S files
%.o: %.S
	@echo "--> Assembling: $<"
	$(AS) $< -o $@

flash: all
	@echo "--> Flashing $(BIN_FILE) to $(PORT)"
	python -m esptool --chip esp32 --port $(PORT) --baud $(FLASH_BAUD) write_flash 0x1000 $(BIN_FILE)

erase:
	@echo "############################################################"
	@echo "# HOLD 'BOOT', PRESS/RELEASE 'RESET', THEN RELEASE 'BOOT' #"
	@echo "############################################################"
	@pause
	@echo "--> Erasing flash on $(PORT)"
	python -m esptool --chip esp32 --port $(PORT) --baud $(FLASH_BAUD) erase_flash

clean:
	@echo "--> Cleaning build files"
	del /Q $(OBJ_FILES) $(ELF_FILE) $(BIN_FILE) 2>nul || (exit 0)

# --- CORRECTED MONITOR TARGETS ---

# Target to open the serial monitor using miniterm
monitor:
	@echo "--> Starting serial monitor on $(PORT). Press Ctrl+] to exit."
	python -m serial.tools.miniterm $(PORT) $(MONITOR_BAUD)

# Target to flash and then immediately start the monitor
flash-monitor: flash
	@echo "--> Flash complete. Starting monitor..."
	$(MAKE) monitor