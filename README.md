# Asynchronous FIFO

Parameterized asynchronous (CDC) FIFO in SystemVerilog using AXI4 stream interface, gray coded pointers, and synchronizers across independent write and read clock domains, verified with a class based SystemVerilog testbench.

## Design

Post-synthesis example (1024x32, Artix-7): **1 RAMB36E1, 57 LUTs, 86 FFs**, **350 MHz** write / **332 MHz** read (pre-pnr estimated Fmax).
