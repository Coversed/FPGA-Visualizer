# FPGA Music Visualizer

**Music in, 64 dancing bars out. Designed as a pure hardware circuit, with no processor and no code running on the chip.**

<p align="center">
  <img src="images/fire-bars.gif" alt="64 fire-coloured bars moving to music, with white peak markers" width="640">
</p>

<p align="center"><em>Real output from the VHDL, captured in simulation. Every pixel of all 48 frames is checked automatically.</em></p>

![Stage](https://img.shields.io/badge/stage-1%20of%208%20complete-orange)
![Language](https://img.shields.io/badge/language-VHDL-blue)
![Target](https://img.shields.io/badge/target-Artix--7%20(Basys%203)-lightgrey)
![Tests](https://img.shields.io/badge/display%20test-passing-brightgreen)

## What it is

A live spectrum visualizer for a Basys 3 FPGA board. Audio is split into frequencies by a 1,024-point FFT, grouped into 64 bars and drawn on a VGA monitor.

Low notes are on the left and high notes on the right. Taller bars are louder, and the white markers show recent peaks.

**The display works in simulation.** The FFT is in progress: an [8-point version](fft_steps) works in simulation, and the full 1,024-point one is next. The design has not run on a real board yet.

## How it works

```mermaid
flowchart LR
    A[Audio input] --> B[Buffer and window] --> C[1,024-point FFT] --> D[64 bar heights] --> E[Bar display] --> F[VGA monitor]
    V[VGA timing] --> E
    style E fill:#ff8800,stroke:#aa1100,color:#000000
```

The orange block is finished. For now its bar heights come from a pre-calculated test tune.

## How it got here

| 1. Test card | 2. First working bars |
| :---: | :---: |
| <img src="images/1-test-card.png" width="380" alt="Colourful test card"> | <img src="images/2-green-bars.png" width="380" alt="Plain green bars"> |
| **3. Level-meter colours** | **4. Fire** |
| <img src="images/3-level-meter.png" width="380" alt="Green, yellow and red bars"> | <img src="images/4-fire.png" width="380" alt="Bars from dark red to light yellow"> |

## Design choices

- **No frame buffer.** A 12-bit 640 x 480 picture needs 3.7 Mbit, twice the chip's block memory. Each pixel is worked out as it is drawn, from just 64 heights and 64 peaks.
- **Counters instead of division.** Finding the bar by dividing by 10 is slow and large in hardware. Two small counters follow the beam across the screen instead.
- **One clock.** Everything is designed to run from 100 MHz with clock enables, so no signal ever crosses between clocks.
- **Matched delays.** The colours come out one pixel late, so the sync signals are delayed to match.

## How it is tested

The testbench acts as a monitor. It finds the picture from the sync pulses alone, works out what each pixel should be by a different method, and compares all 14.7 million visible pixels.

**My favourite bug so far:** I expected 2,328 wrong pixels and got 4,376. The extra 2,048 is 64 bars x 8 pixels x 4 frames, so exactly one row was missing from every bar. I had written `>` where I needed `>=`.

## Run it yourself

With Vivado 2018.3 on Windows (change the path at the top of the script if yours is elsewhere):

```
py -m pip install pillow
py PythonVis.py 48
```

Or with [GHDL](https://github.com/ghdl/ghdl):

```
ghdl -a --std=08 rtl/vga_sync.vhd rtl/bar_display.vhd tb/display_vectors_pkg.vhd tb/bar_display_tb.vhd
ghdl -e --std=08 bar_display_tb
ghdl -r --std=08 bar_display_tb -gN_FRAMES=4
```

## Roadmap

- [x] Bar display, in simulation
- [x] [8-point practice FFT](fft_steps), in simulation
- [ ] 1,024-point FFT, in simulation
- [ ] Buffer, window and bar heights
- [ ] Meet timing at 100 MHz
- [ ] First picture on a real monitor
- [ ] Live audio input
- [ ] Bars moving to real music
- [ ] Demo video

## Credits

The testbenches, `vga_sync.vhd`, Python scripts and test data come from a starter kit written with Claude, which also helped me write `bar_display.vhd`.
