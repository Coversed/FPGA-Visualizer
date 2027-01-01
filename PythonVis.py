"""Test bar_display.vhd and show the picture it draws.

Put this file in the spectrum-visualiser-starter folder. Save your VHDL first, then either:
    Command Prompt:  py PythonVis.py            quick check, 4 frames, opens a picture
                     py PythonVis.py 4 ocean    the same in another theme: fire, ocean, neon or sunset
                     py PythonVis.py 48         full animation (needs: py -m pip install pillow)
    IDLE:            open this file and press F5
You do not need to have Vivado open.
"""
import os
import re
import struct
import subprocess
import sys
import zlib
from pathlib import Path

# Change this line if Vivado is installed somewhere else.
VIVADO = Path(r"C:\Xilinx\Vivado\2018.3\bin")

KIT = Path(__file__).resolve().parent
BUILD = KIT / "quick_sim"               # everything this script makes goes in here
WIDTH, HEIGHT = 640, 480
THEMES = {"fire": "00", "ocean": "01", "neon": "10", "sunset": "11"}    # the switch settings


def run_tool(name, *args):
    """Run one Vivado command and return what it printed. Stop if it reports an error."""
    result = subprocess.run([str(VIVADO / (name + ".bat")), *map(str, args)], cwd=BUILD,
                            stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, universal_newlines=True, errors="replace")
    if result.returncode != 0:
        errors = [line for line in result.stdout.splitlines() if "ERROR" in line.upper()]
        sys.exit("\nYour code did not build. The first error is usually the real one:\n\n"
                 + "\n".join(errors or [result.stdout]))
    return result.stdout


def simulate(n_frames, theme):
    """Build the circuit with its testbench, run it, and return the simulator's messages."""
    testbench = (KIT / "tb" / "bar_display_tb.vhd").read_text()
    if "entity bar_display_tb" not in testbench or "monitor : process" not in testbench:
        sys.exit("tb/bar_display_tb.vhd is not the original testbench. Copy it from the starter zip.")
    testbench = re.sub(r"N_FRAMES : integer := \d+", "N_FRAMES : integer := %d" % n_frames, testbench)
    testbench = testbench.replace("pixel_ce => pixel_ce, x => x, y => y, hsync_in",
                                  'pixel_ce => pixel_ce, theme => "%s", x => x, y => y, hsync_in' % THEMES[theme])
    BUILD.mkdir(exist_ok=True)
    (BUILD / "tb_copy.vhd").write_text(testbench)
    if (BUILD / "frames.txt").exists():
        (BUILD / "frames.txt").unlink()

    print("Building...")
    run_tool("xvhdl", KIT / "rtl" / "vga_sync.vhd", KIT / "rtl" / "theme_colours.vhd",
             KIT / "rtl" / "bar_display.vhd",
             KIT / "tb" / "display_vectors_pkg.vhd", BUILD / "tb_copy.vhd")
    run_tool("xelab", "work.bar_display_tb", "-s", "bars")
    print("Drawing %d frames..." % n_frames)
    return run_tool("xsim", "bars", "-runall")


def read_frames():
    """Turn frames.txt (3 hex digits per pixel) into a list of raw RGB pictures."""
    path = BUILD / "frames.txt"
    rows = path.read_text().split() if path.exists() else []
    frames = []
    for start in range(0, len(rows) - HEIGHT + 1, HEIGHT):
        digits = "".join(rows[start:start + HEIGHT])
        frames.append(bytes(int(d, 16) * 17 for d in digits))      # 0..15 becomes 0..255
    return frames


def save_png(pixels, path):
    """Write a PNG using only what comes with Python."""
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    step = WIDTH * 3
    raw = b"".join(b"\0" + pixels[i:i + step] for i in range(0, len(pixels), step))
    path.write_bytes(b"\x89PNG\r\n\x1a\n"
                     + chunk(b"IHDR", struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def save_gif(frames, path):
    from PIL import Image
    images = [Image.frombytes("RGB", (WIDTH, HEIGHT), f) for f in frames]
    images[0].save(path, save_all=True, append_images=images[1:], duration=42, loop=0)


def save_picture(save, picture, name):
    """Save a picture. If the old one is still open in a viewer, use the next free name."""
    for number in range(1, 100):
        stem, _, ending = name.partition(".")
        path = BUILD / (name if number == 1 else "%s_%d.%s" % (stem, number, ending))
        try:
            save(picture, path)
            return path
        except OSError:                 # Windows will not replace a file that is open
            continue
    sys.exit("Could not save the picture. Close any open pictures and try again.")


def main():
    n_frames = int(sys.argv[1]) if len(sys.argv) > 1 else 4
    if not 1 <= n_frames <= 48:
        sys.exit("Choose between 1 and 48 frames.")
    theme = sys.argv[2].lower() if len(sys.argv) > 2 else "fire"
    if theme not in THEMES:
        sys.exit("Choose a theme: " + ", ".join(THEMES))
    if not VIVADO.is_dir():
        sys.exit("Cannot find Vivado at %s. Change the VIVADO line near the top." % VIVADO)
    if not (KIT / "tb").is_dir():
        sys.exit("Put this script in the spectrum-visualiser-starter folder, next to rtl and tb.")

    messages = simulate(n_frames, theme)
    verdict = re.search(r"(PASS|FAIL): .*", messages)
    print("\n" + (verdict.group(0) if verdict else "No PASS or FAIL. Simulator said:\n" + messages) + "\n")

    frames = read_frames()
    if not frames:
        sys.exit("No picture was drawn.")
    picture = None
    if n_frames > 4:
        try:
            picture = save_picture(save_gif, frames, "spectrum.gif")
        except ImportError:
            print("For the animation, run this once:  py -m pip install pillow")
    if picture is None:
        picture = save_picture(save_png, frames[-1], "spectrum.png")
    print("Picture:", picture)
    if hasattr(os, "startfile"):
        os.startfile(str(picture))


if __name__ == "__main__":
    main()
