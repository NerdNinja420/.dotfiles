TOP   := main
SRC   := $(filter-out %_tb.v,$(wildcard src/*.v))
TB    := src/$(TOP)_tb.v
PCF   := go_board.pcf
BUILD := build

# Runs the toolchain from apio's packages.
RUN := apio raw --

.PHONY: all build sim wave lint flash clean

all: build

build: $(BUILD)/$(TOP).bin

sim: $(BUILD)/$(TOP)_tb.vvp
	$(RUN) vvp -n $< -dumpfile=$(BUILD)/$(TOP)_tb.vcd

wave: sim
	$(RUN) gtkwave $(BUILD)/$(TOP)_tb.vcd

# Registers get their power-up value from initialisers (the board has no reset button),
# which PROCASSINIT flags.
lint:
	$(RUN) verilator --lint-only -Wall -Wno-PROCASSINIT --top-module $(TOP) $(SRC)

flash: $(BUILD)/$(TOP).bin
	$(RUN) iceprog $<

clean:
	rm -rf $(BUILD)

$(BUILD)/$(TOP).json: $(SRC)
	@mkdir -p $(BUILD)
	$(RUN) yosys -q -l $(BUILD)/yosys.log -p 'synth_ice40 -top $(TOP) -json $@' $(SRC)

$(BUILD)/$(TOP).asc: $(BUILD)/$(TOP).json $(PCF)
	$(RUN) nextpnr-ice40 -q -l $(BUILD)/nextpnr.log --hx1k --package vq100 --freq 25 \
		--pcf $(PCF) --json $< --asc $@

$(BUILD)/$(TOP).bin: $(BUILD)/$(TOP).asc
	$(RUN) icepack $< $@

$(BUILD)/$(TOP)_tb.vvp: $(TB) $(SRC)
	@mkdir -p $(BUILD)
	$(RUN) iverilog -g2012 -Wall -o $@ $^
