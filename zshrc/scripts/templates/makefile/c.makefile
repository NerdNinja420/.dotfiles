CC     = gcc

SRCDIR = src
SRCS   = $(wildcard $(SRCDIR)/*.c)
BUILD  = build
TARGET = main
OBJS   = $(patsubst $(SRCDIR)/%.c, $(BUILD)/%.o, $(SRCS))
DEPS   = $(OBJS:.o=.d)

OPT  ?= -O0
LIBS ?=

CFLAGS = \
	-std=c17 \
	$(OPT) \
	-Wall -Wextra -Wpedantic \
	-fdiagnostics-color=always \
	-MMD -MP \
	-Iinclude \
	-g3

LDFLAGS = $(LIBS)

# Arguments for `make run`, e.g. make run ARGS="a b"
ARGS ?=

.PHONY: all run clean cc

all: $(BUILD)/$(TARGET)

run: all
	./$(BUILD)/$(TARGET) $(ARGS)

$(BUILD)/$(TARGET): $(OBJS)
	$(CC) $(OBJS) -o $@ $(LDFLAGS)

$(BUILD)/%.o: $(SRCDIR)/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD):
	mkdir -p $(BUILD)

# compile_commands.json for clangd (bear); .clangd covers the basics until then
cc:
	bear -- $(MAKE) -B all

clean:
	rm -rf $(BUILD) compile_commands.json

-include $(DEPS)
