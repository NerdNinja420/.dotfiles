MCU      = atmega328p
F_CPU    = 16000000UL
CC       = avr-gcc
AR       = avr-ar
STD_LIB  = gnu99

LIBNAME   := $(notdir $(CURDIR))
SRCDIR     = src
HEADERDIR  = header
BUILD      = build

SRCS = $(wildcard $(SRCDIR)/*.c)
OBJS = $(patsubst $(SRCDIR)/%.c, $(BUILD)/%.o, $(SRCS))
DEPS = $(OBJS:.o=.d)
LIB  = $(BUILD)/lib$(LIBNAME).a

PREFIX = $(HOME)/.local
LIBDIR = $(PREFIX)/lib
INCDIR = $(PREFIX)/include

CFLAGS = \
	-std=$(STD_LIB) \
	-Wall -Wextra \
	-mmcu=$(MCU) \
	-DF_CPU=$(F_CPU) \
	-Os \
	-I$(HOME)/.local/include \
	-I$(HEADERDIR) \
	-MMD -MP

.PHONY: all install size clean

all: $(LIB)

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/%.o: $(SRCDIR)/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(LIB): $(OBJS)
	$(AR) rcs $@ $^

size: $(LIB)
	avr-size -C --mcu=$(MCU) $(LIB)
	avr-size -A $(LIB)

install: $(LIB)
	mkdir -p $(LIBDIR) $(INCDIR)
	cp $(LIB) $(LIBDIR)/
	cp $(HEADERDIR)/*.h $(INCDIR)/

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
# avr-ar \
#     rcs                 # r=insert, c=create archive, s=write symbol index
#
# avr-size \
#     -C --mcu=atmega328p # AVR-style breakdown by section
#     -A                  # System V format — one line per section
#
# install copies:
#     build/lib<name>.a → ~/.local/lib/
#     header/*.h         → ~/.local/include/
