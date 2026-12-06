MCU        = atmega328p
F_CPU      = 16000000UL
CC         = avr-gcc
STD_LIB    = gnu99
TARGET     = main
PORT       = /dev/ttyACM0
BAUD       = 115200
PROGRAMMER = arduino

SRCDIR    = src
HEADERDIR = header
BUILD     = build

SRCS = $(wildcard $(SRCDIR)/*.c)
OBJS = $(patsubst $(SRCDIR)/%.c, $(BUILD)/%.o, $(SRCS))
DEPS = $(OBJS:.o=.d)

LIBS ?=

CFLAGS = \
	-std=$(STD_LIB) \
	-Wall -Wextra \
	-mmcu=$(MCU) \
	-DF_CPU=$(F_CPU) \
	-Os \
	-I$(HOME)/.local/include \
	-I$(HEADERDIR) \
	-MMD -MP

LFLAGS = -L$(HOME)/.local/lib $(LIBS)

.PHONY: all flash serial monitor size clean

all: $(BUILD)/$(TARGET).hex

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/%.o: $(SRCDIR)/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/$(TARGET).elf: $(OBJS) | $(BUILD)
	$(CC) $(CFLAGS) $(OBJS) -o $@ $(LFLAGS)

$(BUILD)/$(TARGET).hex: $(BUILD)/$(TARGET).elf
	avr-objcopy -O ihex -R .eeprom $< $@

flash: all
	avrdude -v -p $(MCU) -c $(PROGRAMMER) -P $(PORT) -b $(BAUD) -D -U flash:w:$(BUILD)/$(TARGET).hex:i

serial: flash
	picocom -b $(BAUD) $(PORT)

monitor:
	picocom -b $(BAUD) $(PORT)

size: $(BUILD)/$(TARGET).elf
	avr-size -C --mcu=$(MCU) $<
	avr-size -A --mcu=$(MCU) $<

clean:
	rm -rf $(BUILD)

-include $(DEPS)

# Command reference
#
# avr-gcc \
#     -std=gnu99          # GNU C99 dialect (avr-libc extensions)
#     -mmcu=atmega328p    # target MCU
#     -DF_CPU=16000000UL  # CPU frequency for delay macros
#     -Os                 # optimise for size (32KB flash budget)
#     -Wall -Wextra       # enable common warnings
#     -I./header          # project header search path
#     -MMD -MP            # auto-generate header dependency files
#
# avr-objcopy \
#     -O ihex             # output Intel HEX format
#     -R .eeprom          # strip EEPROM section
#
# avrdude \
#     -v                  # verbose output
#     -p atmega328p       # target part
#     -c arduino          # programmer (USB-serial bootloader)
#     -P /dev/ttyACM0     # serial port
#     -b 115200           # baud rate
#     -D                  # disable auto-erase
#     -U flash:w:...:i    # write Intel HEX to flash
#
# picocom \
#     -b 115200           # baud rate
#     /dev/ttyACM0        # serial port
#
# Memory sections:
#   .text  .rodata → FLASH  (non-volatile: code, constants)
#   .data  .bss    → RAM    (volatile: initialised and zero vars)
#   .heap ↓ .stack ↑ → RAM (dynamic alloc / call frames)
