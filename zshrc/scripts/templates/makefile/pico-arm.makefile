CC      = arm-none-eabi-gcc
OBJCOPY = arm-none-eabi-objcopy
SIZE    = arm-none-eabi-size

SRCDIR = src
SRCS   = $(wildcard $(SRCDIR)/*.c)
BUILD  = build
TARGET = main
OBJS   = $(patsubst $(SRCDIR)/%.c, $(BUILD)/%.o, $(SRCS))
DEPS   = $(OBJS:.o=.d)

ARCH = \
	-mcpu=cortex-m33 \
	-mthumb \
	-mfpu=fpv5-sp-d16 \
	-mfloat-abi=hard

PREFIX  = $(HOME)/.local/rasp
LIBS   ?=
STARTUP = $(PREFIX)/lib/startup.o

OPT ?= -Os

CFLAGS = \
	$(ARCH) \
	$(OPT) \
	-Wall -Wextra \
	-ffreestanding \
	-ffunction-sections \
	-fdata-sections \
	-MMD -MP \
	-I$(PREFIX)/include \
	-g3

LDFLAGS = \
	$(ARCH) \
	-T linker.ld \
	-nostartfiles \
	-Wl,--gc-sections \
	-Wl,-Map=$(BUILD)/$(TARGET).map \
	-Wl,--print-memory-usage \
	-specs=nano.specs \
	-L$(PREFIX)/lib \
	$(LIBS) \
	-lgcc \
	-g3

CHIP = RP2350
BAUD = 115200
PORT = /dev/ttyACM0

.PHONY: all flash clean monitor size force

all: $(BUILD)/$(TARGET).elf $(BUILD)/$(TARGET).bin
	@echo "Size report:"
	$(SIZE) $(BUILD)/$(TARGET).elf

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/$(TARGET).elf: $(STARTUP) $(OBJS) | $(BUILD)
	$(CC) $(STARTUP) $(OBJS) $(LDFLAGS) -o $@

$(BUILD)/$(TARGET).bin: $(BUILD)/$(TARGET).elf
	$(OBJCOPY) -O binary $< $@

OPTSTAMP = $(BUILD)/.optflags

force:

$(OPTSTAMP): force | $(BUILD)
	@[ "$$(cat $@ 2>/dev/null)" = "$(OPT)" ] || echo "$(OPT)" > $@

$(BUILD)/%.o: $(SRCDIR)/%.c $(OPTSTAMP) | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

flash: all
	probe-rs run --chip $(CHIP) $(BUILD)/$(TARGET).elf

monitor:
	picocom -b $(BAUD) $(PORT)

size: $(BUILD)/$(TARGET).elf
	$(SIZE) -A -x $(BUILD)/$(TARGET).elf

clean:
	rm -rf $(BUILD)

-include $(DEPS)

# Command reference
#
# arm-none-eabi-gcc \
#     -mcpu=cortex-m33    # Cortex-M33 core (RP2350)
#     -mthumb             # Thumb-2 instruction set
#     -mfpu=fpv5-sp-d16   # single-precision VFP FPU
#     -mfloat-abi=hard    # float args passed in VFP registers
#     $(OPT)              # optimisation level, default -Os. Override per
#                         # invocation - `make OPT=-O0` - when you are about to
#                         # step through this code in gdb. build/.optflags
#                         # records the level the objects were built at, so
#                         # switching forces a rebuild on its own; `make clean`
#                         # is never needed to change it.
#     -ffreestanding      # no host stdlib runtime assumptions
#     -ffunction-sections # one ELF section per function (enables --gc-sections)
#     -fdata-sections     # one ELF section per variable  (enables --gc-sections)
#     -MMD -MP            # auto-generate header dependency files
#     -g3                 # maximum DWARF debug info. On at every optimisation
#                         # level, deliberately: DWARF is not a loadable section
#                         # so it costs nothing in flash, and without it gdb and
#                         # objdump -S have no line table to work from.
#
# arm-none-eabi-ld (via gcc) \
#     $(PREFIX)/lib/startup.o # prebuilt by arm/lib/startup - vector table, reset
#                             # handler, .data/.bss setup. Linked in, not
#                             # compiled per project: build it once with
#                             # `make install` there and every project shares it.
#     -T linker.ld            # memory layout script
#     -nostartfiles           # we provide _reset_handler, not crt0
#     --gc-sections           # drop unreferenced functions and data
#     -Map build/main.map     # write symbol map for size inspection
#     --print-memory-usage    # print flash/RAM usage after link
#     -specs=nano.specs       # newlib-nano (small printf / stdlib)
#     -L ~/.local/rasp/lib    # search path for installed libraries
#     -lgcc                   # compiler runtime (division, soft-float helpers)
#
# probe-rs run \
#     --chip RP2350       # target MCU family identifier
#     build/main.elf      # ELF to flash via SWD
#
# picocom \
#     -b 115200           # baud rate — must match uart_init() argument
#     /dev/ttyACM0        # USB-CDC serial port exposed by the debug probe
#
# arm-none-eabi-size \
#     -A                  # System V format — one line per section
#     -x                  # print sizes and addresses in hex
#     build/main.elf
