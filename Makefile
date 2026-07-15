VERILATOR := verilator
GTKWAVE   := gtkwave

RTL := rtl/unlocker.v
TB  := tb/tb_unlocker.v

TOP     := tb_unlocker
OBJ_DIR := obj_dir
SIM_EXE := $(OBJ_DIR)/V$(TOP)
VCD     := sim/unlocker.vcd

VERILATOR_FLAGS := --binary --timing --trace --timescale 1ns/1ps \
	--top-module $(TOP)

.PHONY: all lint build sim wave clean

all: sim

lint:
	$(VERILATOR) --lint-only $(RTL)

build: $(SIM_EXE)

$(SIM_EXE): $(RTL) $(TB)
	$(VERILATOR) $(VERILATOR_FLAGS) $(RTL) $(TB)

sim: build
	mkdir -p sim
	./$(SIM_EXE)
	test -s $(VCD)

wave:
	@if [ ! -f $(VCD) ]; then $(MAKE) sim; fi
	$(GTKWAVE) $(VCD)

clean:
	rm -rf $(OBJ_DIR)
	rm -f $(VCD)
