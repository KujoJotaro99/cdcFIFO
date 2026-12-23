# Makefile
RTL = rtl/fifo_async.sv
TB  = tb/tb_top.sv

sim:
	verilator --binary --timing -j 0 -Irtl -Itb --top-module tb_top $(RTL) $(TB)
	./obj_dir/Vtb_top

lint:
	verilator --lint-only -Wall $(RTL)

clean:
	rm -rf obj_dir
