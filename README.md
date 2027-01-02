# FPGA Music Visualizer

**Music in, 64 dancing bars out. Designed as a pure hardware circuit, with no processor and no code running on the chip.**

<p align="center">
  <img src="images/fire-bars.gif" alt="64 fire-coloured bars moving to music, with white peak markers" width="640">
</p>

<p align="center"><em>A test tune played into my VHDL in simulation: sound samples in, pixels out. Every pixel of all 48 frames is checked automatically.</em></p>

<p align="center"><strong><a href="https://coversed.github.io/FPGA-Visualizer/">Try the live demo in your browser</a></strong><br>It does the same sums as the circuit, on your own music.</p>

![Stage](https://img.shields.io/badge/stage-4%20of%208%20complete-orange)
![Language](https://img.shields.io/badge/language-VHDL-blue)
![Target](https://img.shields.io/badge/target-Artix--7%20(Basys%203)-lightgrey)
![Timing](https://img.shields.io/badge/timing-met%20at%20100%20MHz-brightgreen)
[![VHDL tests](https://github.com/Coversed/FPGA-Visualizer/actions/workflows/tests.yml/badge.svg)](https://github.com/Coversed/FPGA-Visualizer/actions/workflows/tests.yml)

## What it is

A live spectrum visualizer for a Basys 3 FPGA board. Audio is split into frequencies by a 1,024-point FFT, grouped into 64 bars and drawn on a VGA monitor.

Low notes are on the left and high notes on the right. Taller bars are louder, and the white markers show recent peaks.

**The whole chain works in simulation**, from sound samples to pixels, and it meets timing at 100 MHz when built for the real chip. The audio input is written and tested too. It has not run on a real board yet. That comes next.

## How it works

```mermaid
flowchart LR
    A[Audio input] --> B[Buffer and window] --> C[1,024-point FFT] --> D[64 bar heights] --> E[Bar display] --> F[VGA monitor]
    style B fill:#ff8800,stroke:#aa1100,color:#000000
    style D fill:#ff8800,stroke:#aa1100,color:#000000
    V[VGA timing] --> E
    style C fill:#ff8800,stroke:#aa1100,color:#000000
    style E fill:#ff8800,stroke:#aa1100,color:#000000
```

The orange blocks are finished and tested. [`visualiser.vhd`](rtl/visualiser.vhd) connects the first seven steps:

| Step | File | What it does |
| --- | --- | --- |
| 1 | [`sample_buffer`](rtl/sample_buffer.vhd) | Two trays of 1,024 samples: one fills while the other empties |
| 2 | [`window`](rtl/window.vhd) | Fades each block in and out, so its edges do not sound like clicks |
| 3 | [`fft`](rtl/fft.vhd) | Splits the sound into 512 frequencies |
| 4 | [`magnitude`](rtl/magnitude.vhd) | Finds the strength of each one, without a square root |
| 5 | [`bar_groups`](rtl/bar_groups.vhd) | Keeps the loudest frequency in each of 64 bars |
| 6 | [`bar_height`](rtl/bar_height.vhd) | Turns strength into pixels: every doubling adds 48 |
| 7 | [`bar_motion`](rtl/bar_motion.vhd) | Lets bars and peak markers fall smoothly |
| 8 | [`bar_display`](rtl/bar_display.vhd) | Draws them in the chosen colour theme |

On the board, [`i2s_audio`](rtl/i2s_audio.vhd) brings in the sound and [`steady_bars`](rtl/steady_bars.vhd) keeps the bars still while each picture is drawn.

## Colour themes

<p align="center"><img src="images/5-themes.png" width="640" alt="The same bars in four colour themes: fire, ocean, neon and sunset"></p>

Two switches on the board choose between fire, ocean, neon and sunset. [`theme_colours`](rtl/theme_colours.vhd) picks the colour from the switches and the row being drawn, with no memory and no clock. The switches can move at any moment, so they pass through two registers before anything uses them.

These pictures were drawn by the circuit in simulation.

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

## The FFT

It uses one butterfly 5,120 times, on a single 1,024 x 36-bit memory. Each butterfly takes 7 clock ticks: read two values, multiply, add and subtract, write both back, move on.

The whole FFT takes 36,352 ticks out of about 2,097,000 between blocks of audio, so one butterfly is plenty. Every answer is halved after each pass, so nothing can overflow.

I built it up in [small steps](fft_steps) first, starting with 8 samples worked out by hand.

## Size and speed

Built for the Basys 3 chip (Artix-7 35T) with Vivado 2018.3:

| | Used | Share of the chip |
| --- | --- | --- |
| Logic (LUTs) | 1,272 | 6.1% |
| Registers | 792 | 1.9% |
| Memory blocks | 2 | 4% |
| Multipliers (DSPs) | 5 | 5.6% |
| Clock | 100 MHz | 1.74 ns to spare |

This is the full design, with the audio input and the colour themes.

The first version had only 0.10 ns to spare. Three changes helped most:

- **Bar movement.** It read a height, did all its sums and wrote it back in a single clock. Splitting that over two clocks gave 0.65 ns.
- **Strength of each frequency.** Splitting this over three clocks gave 1.54 ns.
- **FFT memory.** Vivado had built it out of general logic. Moving it into a proper memory block cut the logic from about 1,840 LUTs to 1,185.

## How it is tested

Every circuit in the sound-to-picture chain has its own test, and one more plays a tune through the whole chain. GitHub runs all 13 tests on every push, using GHDL, so the "VHDL tests" badge at the top is a live result.

**The FFT** is compared with a Python model, bit for bit. All 2,560 results from 5 test signals match exactly.

The display testbench acts as a monitor. It finds the picture from the sync pulses alone, works out what each pixel should be by a different method, and compares all 14.7 million visible pixels.

**My favourite bug so far:** I expected 2,328 wrong pixels and got 4,376. The extra 2,048 is 64 bars x 8 pixels x 4 frames, so exactly one row was missing from every bar. I had written `>` where I needed `>=`.

## Run it yourself

With Vivado 2018.3 on Windows (change the path at the top of the script if yours is elsewhere):

```
py -m pip install pillow
py PythonVis.py 48
```

For one picture in another theme, use `py PythonVis.py 4 ocean`, or `neon` or `sunset`.

To play the test tune through the whole chain, double-click `play_music.bat`. To build it for the real chip, double-click `build_chip.bat`. To test one circuit, use its `test_` file, such as `test_fft.bat`.

Or run every test with [GHDL](https://github.com/ghdl/ghdl), which is free, on Linux:

```
bash scripts/run_tests.sh
```

## Roadmap

- [x] Bar display, in simulation
- [x] [8-point practice FFT](fft_steps), in simulation
- [x] 1,024-point FFT, in simulation
- [x] Buffer, window and bar heights
- [x] Join the whole chain: bars drawn from simulated sound
- [x] Meet timing at 100 MHz
- [x] Audio input, in simulation
- [x] Four colour themes, in simulation
- [x] Live demo in the browser
- [ ] First picture on a real monitor
- [ ] Live audio on the board
- [ ] Bars moving to real music
- [ ] Demo video

## Credits

The testbenches, `vga_sync.vhd`, Python scripts and test data come from a starter kit written with Claude, which also helped me write the circuits.
