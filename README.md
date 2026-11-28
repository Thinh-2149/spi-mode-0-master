# SPI Mode 0 Master in SystemVerilog

[Open the interactive lab on GitHub Pages](https://thinh-2149.github.io/systemverilog-spi-mode-0-master/)

Step through chip select, rising-edge sampling, and falling-edge data changes during a full-duplex transfer.

## Circuit behavior

Mode 0 uses an idle-low SCLK, sampling on the rising edge and changing data on the falling edge. The first MOSI bit is driven when CS goes low, one system clock before the first rising edge. Transfer order is MSB first. CS stays asserted through the eighth falling edge and is released one system clock later. Each SCLK half-period is one system-clock period. Reset is active-high and synchronous.

```text
CPU byte → transmit register → MOSI → peripheral
CPU byte ← receive register  ← MISO ← peripheral
                    edge controller → CS and SCLK
```

| Signal | Direction | Meaning |
| --- | --- | --- |
| clk, reset | Input | Rising-edge system clock and active-high synchronous reset |
| start, tx_data[7:0] | Input | Request and master byte, accepted when idle |
| miso | Input | Data from the peripheral |
| cs_n, sclk, mosi | Output | Active-low chip select, serial clock and master data |
| busy, done, rx_data[7:0] | Output | Transfer status, completion pulse and received byte |

## Interactive lab

Choose an exchange and advance one SCLK edge at a time. The peripheral stimulus changes MISO between rising sample edges.

## Reproduce verification

```sh
iverilog -g2012 -s test -o simulation rtl.sv test.sv
vvp simulation
yosys -p 'read_verilog -sv rtl.sv; synth -top circuit; check -assert; stat'
node build.cjs
```

Icarus Verilog checks 256 full-duplex transfers for 4,096 SCLK edges, data setup, active-low CS, bit order and the single-cycle done pulse. The testbench drives MISO as the peripheral and exports selected edge traces.

Open `dist/index.html` after building. The GitHub Actions verification artifact contains `trace.vcd`, `vectors.json`, and `synthesis.txt`.
