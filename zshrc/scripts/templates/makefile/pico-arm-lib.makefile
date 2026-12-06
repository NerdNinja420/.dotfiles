CC   = arm-none-eabi-gcc
AR   = arm-none-eabi-ar
SIZE = arm-none-eabi-size

SRCDIR  = src
BUILD   = build

LIBNAME := $(notdir $(CURDIR))
SRCS    = $(wildcard $(SRCDIR)/*.c)
OBJS    = $(patsubst $(SRCDIR)/%.c, $(BUILD)/%.o, $(SRCS))
DEPS    = $(OBJS:.o=.d)
LIB     = $(BUILD)/lib$(LIBNAME).a

PREFIX = $(HOME)/.local/rasp
LIBDIR = $(PREFIX)/lib
INCDIR = $(PREFIX)/include

ARCH = \
	-mcpu=cortex-m33 \
	-mthumb \
	-mfpu=fpv5-sp-d16 \
	-mfloat-abi=hard

OPT ?= -Os

CFLAGS = \
	$(ARCH) \
	$(OPT) \
	-Wall -Wextra \
	-ffreestanding \
	-ffunction-sections \
	-fdata-sections \
	-MMD -MP \
	-I./include \
	-g3

.PHONY: all install size clean force

all: $(LIB)

$(BUILD):
	mkdir -p $(BUILD)

OPTSTAMP = $(BUILD)/.optflags

force:

$(OPTSTAMP): force | $(BUILD)
	@[ "$$(cat $@ 2>/dev/null)" = "$(OPT)" ] || echo "$(OPT)" > $@

$(BUILD)/%.o: $(SRCDIR)/%.c $(OPTSTAMP) | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(LIB): $(OBJS)
	$(AR) rcs $@ $^

size: $(LIB)
	$(SIZE) -A -x $(LIB)

install: $(LIB)
	mkdir -p $(LIBDIR) $(INCDIR)
	cp $(LIB) $(LIBDIR)/
	cp include/*.h $(INCDIR)/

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
#     -ffunction-sections # one ELF section per function
#     -fdata-sections     # one ELF section per variable
#     -MMD -MP            # auto-generate header dependency files
#     -g3                 # maximum DWARF debug info. On at every optimisation
#                         # level, deliberately: DWARF is not a loadable section
#                         # so it costs nothing in flash, and without it gdb and
#                         # objdump -S have no line table to work from.
#
# arm-none-eabi-ar \
#     rcs                 # r=insert, c=create archive, s=write symbol index
#
# arm-none-eabi-size \
#     -A                  # System V format — one line per section
#     -x                  # print sizes and addresses in hex
#
# install copies:
#     build/lib<name>.a → ~/.local/rasp/lib/
#     include/*.h        → ~/.local/rasp/include/
