#!/usr/bin/env bash
# Runs every test with GHDL, which is free. GitHub runs this on each push.
#
#   bash scripts/run_tests.sh        music test uses 4 pictures (quick)
#   bash scripts/run_tests.sh 48     music test plays the whole tune
#
# A test only counts if it says PASS and never says FAIL.

set -u
cd "$(dirname "$0")/.."
ROOT=$PWD
FRAMES=${1:-4}
failed=0

# check <test name> <simulator options> <files...>
check() {
    local name=$1 options=$2
    shift 2
    local work=$ROOT/quick_sim/ghdl_$name   # two folders deep: the music test needs that
    rm -rf "$work"
    mkdir -p "$work"
    cd "$work"

    local ok=yes
    {
        ghdl -a --std=93 "${@/#/$ROOT/}" &&
        ghdl -e --std=93 "$name" &&
        ghdl -r --std=93 "$name" $options
    } > result.txt 2>&1 || ok=no
    grep -q "PASS" result.txt || ok=no
    grep -q "FAIL" result.txt && ok=no

    if [ "$ok" = yes ]; then
        printf 'ok    %-18s %s\n' "$name" "$(grep -o 'PASS.*' result.txt | head -1)"
    else
        printf 'BAD   %s\n' "$name"
        tail -n 20 result.txt | sed 's/^/        /'
        failed=$((failed + 1))
    fi
    cd "$ROOT"
}

CHAIN="rtl/twiddle_pkg.vhd rtl/hann_pkg.vhd rtl/bar_edges_pkg.vhd
       rtl/sample_buffer.vhd rtl/window.vhd rtl/fft.vhd rtl/magnitude.vhd
       rtl/bar_groups.vhd rtl/bar_height.vhd rtl/bar_motion.vhd
       rtl/visualiser.vhd rtl/vga_sync.vhd rtl/theme_colours.vhd rtl/bar_display.vhd"

# One circuit at a time
check sample_buffer_tb "" rtl/sample_buffer.vhd tb/fft_vectors_pkg.vhd tb/sample_buffer_tb.vhd
check window_tb        "" rtl/hann_pkg.vhd rtl/window.vhd tb/fft_vectors_pkg.vhd tb/window_tb.vhd
check fft_tb           "" rtl/twiddle_pkg.vhd rtl/fft.vhd tb/fft_vectors_pkg.vhd tb/fft_tb.vhd
check magnitude_tb     "" rtl/magnitude.vhd tb/fft_vectors_pkg.vhd tb/magnitude_tb.vhd
check bar_groups_tb    "" rtl/bar_edges_pkg.vhd rtl/bar_groups.vhd tb/fft_vectors_pkg.vhd tb/bar_groups_tb.vhd
check bar_height_tb    "" rtl/bar_height.vhd tb/bar_height_tb.vhd
check bar_motion_tb    "" rtl/bar_motion.vhd tb/music_heights_pkg.vhd tb/display_vectors_pkg.vhd tb/bar_motion_tb.vhd
check steady_bars_tb   "" rtl/steady_bars.vhd tb/steady_bars_tb.vhd
check i2s_audio_tb     "" rtl/i2s_audio.vhd tb/fft_vectors_pkg.vhd tb/i2s_audio_tb.vhd
check theme_colours_tb "" rtl/theme_colours.vhd tb/theme_colours_tb.vhd
check display_themes_tb "" rtl/theme_colours.vhd rtl/bar_display.vhd tb/display_themes_tb.vhd
check bar_display_tb   "-gN_FRAMES=4" rtl/vga_sync.vhd rtl/theme_colours.vhd rtl/bar_display.vhd tb/display_vectors_pkg.vhd tb/bar_display_tb.vhd

# The whole chain: sound in, pixels out
check visualiser_tb    "-gN_FRAMES=$FRAMES" $CHAIN tb/display_vectors_pkg.vhd tb/visualiser_tb.vhd

echo
if [ "$failed" -eq 0 ]; then
    echo "All tests passed."
else
    echo "$failed test(s) went wrong."
    exit 1
fi
