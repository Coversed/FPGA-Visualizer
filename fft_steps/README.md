# Building up to the FFT

These are the small steps I took to understand each part of an FFT before scaling up. The full 1,024-point version is in [`rtl/fft.vhd`](../rtl/fft.vhd).

| Step | What it does | Result |
| --- | --- | --- |
| [1. Slot pairs](1_slot_pairs) | Works out which two memory slots each butterfly uses | Matches the pairs I worked out by hand for 8 slots |
| [2. Butterfly](2_butterfly) | Turns one value by a twiddle factor, then adds and subtracts | Passes 5 of 5 tests |
| [3. 8-point FFT](3_fft8) | Puts it all together with a state machine | Separates two mixed notes in 60 clock ticks |

## The 8-point FFT in action

The input is two notes added together: `5, -2, -1, -2, 5, -2, -1, -2`

```
0 wiggles: (0, 0)
1 wiggles: (0, 0)
2 wiggles: (12, 0)    ############
3 wiggles: (0, 0)
4 wiggles: (16, 0)    ################
Clock ticks used: 60
```

It finds both notes, with the same scores I got by hand.

## Why one butterfly is enough

A 1,024-point FFT needs 5,120 butterflies. The finished one takes 7 clock ticks for each, and 36,352 ticks in total. A new block of audio arrives about every 2,097,000 ticks, so the FFT is busy for less than 2% of the time.

## Run it

With Vivado 2018.3 on Windows, double-click the `.bat` file in any step. Change the path at the top of it if Vivado is installed somewhere else.

These exercises were written with Claude.
