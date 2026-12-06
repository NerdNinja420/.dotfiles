CC   = riscv64-elf-gcc
AR   = riscv64-elf-ar
SIZE = riscv64-elf-size

SRCDIR  = src
BUILD   = build

LIBNAME := $(notdir $(CURDIR))
SRCS    = $(wildcard $(SRCDIR)/*.c)
OBJS    = $(patsubst $(SRCDIR)/%.c, $(BUILD)/%.o, $(SRCS))
DEPS    = $(OBJS:.o=.d)
LIB     = $(BUILD)/lib$(LIBNAME).a

PREFIX = $(HOME)/.local/rasp/riscv
LIBDIR = $(PREFIX)/lib
INCDIR = $(PREFIX)/include

ARCH = \
	-march=rv32imac_zicsr_zifencei \
	-mabi=ilp32 \
	-mcmodel=medany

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
# riscv64-elf-gcc \
#     -march=rv32imac_zicsr_zifencei
#                         # Hazard3's ISA: RV32I base, M (mul/div), A (atomics),
#                         # C (compressed), plus Zicsr (CSR access - split out of
#                         # the base ISA by the 20191213 spec, so GCC rejects
#                         # csrw without it) and Zifencei.
#                         # RP2350's Hazard3 also implements zba/zbb/zbs/zbkb/
#                         # zcb/zcmp (datasheet 3.8), but there is no matching
#                         # newlib multilib, so the base string is what links
#                         # out of the box.
#     -mabi=ilp32         # soft float; Hazard3 has no FPU, so no -mfpu and no
#                         # -mfloat-abi=hard as on the Cortex-M33 side
#     -mcmodel=medany     # pc-relative (auipc) symbol addressing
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
# riscv64-elf-ar \
#     rcs                 # r=insert, c=create archive, s=write symbol index
#
# riscv64-elf-size \
#     -A                  # System V format - one line per section
#     -x                  # print sizes and addresses in hex
#
# install copies:
#     build/lib<name>.a -> ~/.local/rasp/riscv/lib/
#     include/*.h       -> ~/.local/rasp/riscv/include/
#
# That prefix is separate from the Arm one on purpose: an RV32 libfoo.a and a
# Cortex-M33 libfoo.a have the same file name, and the linker will happily read
# the wrong one before failing on the ELF machine type.
#
# Consume from a pico-riscv project by adding to its Makefile:
#     LIBS = -l<name>
# Its PREFIX already points at ~/.local/rasp/riscv, so -L and -I resolve.
#
# MMIO drivers port between the two architectures unchanged: both processor
# sockets master the same AHB fabric, so a peripheral's address is the same
# whichever core is populated. Only startup, linker script and trap handling
# differ.
