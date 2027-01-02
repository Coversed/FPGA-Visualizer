# Which signal goes to which pin on the Basys 3, and how fast the clock is.

set_property -dict { PACKAGE_PIN W5 IOSTANDARD LVCMOS33 } [get_ports clk]
# 10 ns per tick = 100 MHz. Every signal has to arrive within one tick.
create_clock -period 10.000 -name clk [get_ports clk]

set_property -dict { PACKAGE_PIN G19 IOSTANDARD LVCMOS33 } [get_ports {vga_red[0]}]
set_property -dict { PACKAGE_PIN H19 IOSTANDARD LVCMOS33 } [get_ports {vga_red[1]}]
set_property -dict { PACKAGE_PIN J19 IOSTANDARD LVCMOS33 } [get_ports {vga_red[2]}]
set_property -dict { PACKAGE_PIN N19 IOSTANDARD LVCMOS33 } [get_ports {vga_red[3]}]
set_property -dict { PACKAGE_PIN J17 IOSTANDARD LVCMOS33 } [get_ports {vga_green[0]}]
set_property -dict { PACKAGE_PIN H17 IOSTANDARD LVCMOS33 } [get_ports {vga_green[1]}]
set_property -dict { PACKAGE_PIN G17 IOSTANDARD LVCMOS33 } [get_ports {vga_green[2]}]
set_property -dict { PACKAGE_PIN D17 IOSTANDARD LVCMOS33 } [get_ports {vga_green[3]}]
set_property -dict { PACKAGE_PIN N18 IOSTANDARD LVCMOS33 } [get_ports {vga_blue[0]}]
set_property -dict { PACKAGE_PIN L18 IOSTANDARD LVCMOS33 } [get_ports {vga_blue[1]}]
set_property -dict { PACKAGE_PIN K18 IOSTANDARD LVCMOS33 } [get_ports {vga_blue[2]}]
set_property -dict { PACKAGE_PIN J18 IOSTANDARD LVCMOS33 } [get_ports {vga_blue[3]}]
set_property -dict { PACKAGE_PIN P19 IOSTANDARD LVCMOS33 } [get_ports vga_hsync]
set_property -dict { PACKAGE_PIN R19 IOSTANDARD LVCMOS33 } [get_ports vga_vsync]

# Switch SW0
set_property -dict { PACKAGE_PIN V17 IOSTANDARD LVCMOS33 } [get_ports use_audio]
# Switches SW1 and SW2: the colour theme
set_property -dict { PACKAGE_PIN V16 IOSTANDARD LVCMOS33 } [get_ports {theme[0]}]
set_property -dict { PACKAGE_PIN W16 IOSTANDARD LVCMOS33 } [get_ports {theme[1]}]

# Pmod I2S2 audio adapter, plugged into socket JA
set_property -dict { PACKAGE_PIN J1 IOSTANDARD LVCMOS33 } [get_ports spk_mclk]
set_property -dict { PACKAGE_PIN L2 IOSTANDARD LVCMOS33 } [get_ports spk_lrck]
set_property -dict { PACKAGE_PIN J2 IOSTANDARD LVCMOS33 } [get_ports spk_sclk]
set_property -dict { PACKAGE_PIN G2 IOSTANDARD LVCMOS33 } [get_ports spk_data]
set_property -dict { PACKAGE_PIN H1 IOSTANDARD LVCMOS33 } [get_ports in_mclk]
set_property -dict { PACKAGE_PIN K2 IOSTANDARD LVCMOS33 } [get_ports in_lrck]
set_property -dict { PACKAGE_PIN H2 IOSTANDARD LVCMOS33 } [get_ports in_sclk]
set_property -dict { PACKAGE_PIN G3 IOSTANDARD LVCMOS33 } [get_ports in_data]
# Keeps the data pin quiet when no adapter is plugged in.
set_property PULLDOWN true [get_ports in_data]

set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
