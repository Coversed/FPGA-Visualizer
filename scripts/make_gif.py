"""Turn the simulator's frames.txt into pictures.

Usage:  python make_gif.py path/to/frames.txt      (requires Pillow)
Writes spectrum.png (last frame) and spectrum.gif (all frames) next to frames.txt.
"""
import sys
from pathlib import Path

from PIL import Image

WIDTH, HEIGHT, FRAME_MS = 640, 480, 42

if len(sys.argv) != 2:
    sys.exit(__doc__)
source = Path(sys.argv[1])
rows = [line.strip() for line in source.open()]
frames = []
for start in range(0, len(rows) - HEIGHT + 1, HEIGHT):
    digits = "".join(rows[start:start + HEIGHT])
    pixels = bytes(int(d, 16) * 17 for d in digits)      # 0..15 becomes 0..255
    frames.append(Image.frombytes("RGB", (WIDTH, HEIGHT), pixels))
if not frames:
    sys.exit("No complete frames found. Let the simulation run to the end first.")
frames[-1].save(source.with_name("spectrum.png"))
frames[0].save(source.with_name("spectrum.gif"), save_all=True, append_images=frames[1:],
               duration=FRAME_MS, loop=0)
print(f"{len(frames)} frames written next to {source}")
