# Makefile Lab 6 - bo nhan mul16: mo phong, tong hop nhanh bang Yosys.
# Moi lenh chay tu thu muc goc cua repo. Go "make" de xem danh sach lenh.
# Flow OpenLane 2 chay rieng bang lenh openlane (xem tai lieu Lab 6).

TOP    = mul16
TB_TOP = tb_mul16_smoke
RTL   := $(wildcard rtl/*.sv)
TB    := $(wildcard tb/*.sv)

# Tham so cho lenh trace; ghi de duoc: make trace A=200 B=7 W=8
A ?= 13
B ?= 11
W ?= 4

.PHONY: help lint sim sim-icarus wave trace synth clean

help:
	@echo "make lint        kiem tra RTL bang Verilator"
	@echo "make sim         mo phong $(TB_TOP) bang Verilator (TB_TOP=tb_mul16 cho testbench day du)"
	@echo "make sim-icarus  mo phong bang Icarus Verilog"
	@echo "make wave        mo sim/dump.vcd bang GTKWave"
	@echo "make trace       bang tung chu ky cua mo hinh (A=$(A) B=$(B) W=$(W))"
	@echo "make synth       tong hop nhanh bang Yosys (cell chung), in thong ke vao synth/stat.txt"
	@echo "make clean       xoa sim/ va synth/"

lint:
	verilator --lint-only -Wall -Wno-fatal --top-module $(TOP) $(RTL)

sim:
	@mkdir -p sim
	verilator --binary --timing --trace -Wno-fatal -j 0 --top-module $(TB_TOP) -Mdir sim/obj_$(TB_TOP) $(RTL) $(TB)
	./sim/obj_$(TB_TOP)/V$(TB_TOP)

sim/$(TB_TOP).vvp: $(RTL) $(TB)
	@mkdir -p sim
	iverilog -g2012 -s $(TB_TOP) -o $@ $^

sim-icarus: sim/$(TB_TOP).vvp
	vvp -n $<

wave:
	gtkwave sim/dump.vcd &

trace:
	python3 sw/model/mul_model.py $(A) $(B) --w $(W)

synth:
	@mkdir -p synth
	yosys -q -l synth/yosys.log -p "read_verilog -sv $(RTL); synth -top $(TOP); tee -o synth/stat.txt stat"
	@cat synth/stat.txt

clean:
	rm -rf sim synth
