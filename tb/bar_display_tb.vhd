-- Pretends to be a monitor. It finds the picture from the sync pulses alone, checks every pixel,
-- and writes the frames to frames.txt for scripts/make_gif.py.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.display_vectors_pkg.all;

entity bar_display_tb is
    generic (N_FRAMES : integer := 4);              -- set to 48 for the full animation
end entity;

architecture sim of bar_display_tb is
    constant CLK_PERIOD : time := 10 ns;
    signal clk, pixel_ce : std_logic := '0';
    signal x         : integer range 0 to 799;
    signal y         : integer range 0 to 524;
    signal hs, vs, hsync, vsync : std_logic;
    signal bar       : integer range 0 to 63;
    signal level     : integer range 0 to 479 := 0;
    signal peak      : integer range 0 to 479 := 0;
    signal red, green, blue : std_logic_vector(3 downto 0);
    signal frame     : integer := 0;
    signal done      : boolean := false;
begin
    clk <= not clk after CLK_PERIOD / 2 when not done else '0';

    process (clk)
    begin
        if rising_edge(clk) then
            pixel_ce <= not pixel_ce;               -- every 2nd clock, to simulate quicker than every 4th
            -- The memory that will hold the bar heights: answers one clock after it is asked.
            level <= LEVELS(frame * 64 + bar);
            peak  <= PEAKS(frame * 64 + bar);
        end if;
    end process;

    sync : entity work.vga_sync
        port map (clk => clk, pixel_ce => pixel_ce, x => x, y => y, hsync => hs, vsync => vs);

    dut : entity work.bar_display
        port map (clk => clk, pixel_ce => pixel_ce, x => x, y => y, hsync_in => hs, vsync_in => vs,
                  bar => bar, level => level, peak => peak,
                  red => red, green => green, blue => blue, hsync_out => hsync, vsync_out => vsync);

    monitor : process
        constant HEX : string(1 to 16) := "0123456789ABCDEF";
        file pictures : text open write_mode is "frames.txt";
        variable text_row   : line;
        variable last_h, last_v : std_logic := '1';
        variable col        : integer := 1000;      -- pixels since the end of the hsync pulse
        variable lines_seen : integer := 1000;      -- hsync pulses since the end of the vsync pulse
        variable px, py, b, height, errors : integer := 0;
        variable started, lit, want : boolean := false;
    begin
        while frame < N_FRAMES loop
            wait until rising_edge(clk) and pixel_ce = '1';
            col := col + 1;
            if hsync = '1' and last_h = '0' then
                col := 0;
                lines_seen := lines_seen + 1;
            end if;
            if vsync = '1' and last_v = '0' then
                lines_seen := 0;
                started := true;
            end if;
            if vsync = '0' and last_v = '1' and started then
                assert lines_seen = 33 + 480 + 10
                    report "wrong number of lines in the frame: " & integer'image(lines_seen) severity error;
                report "frame " & integer'image(frame) & " drawn, " & integer'image(errors) & " wrong pixels so far";
                frame <= frame + 1;
                wait for 0 ns;
            end if;
            last_h := hsync;
            last_v := vsync;

            px := col - 48;                          -- the picture starts 48 pixels after hsync
            py := lines_seen - 33;                   -- and 33 lines after vsync
            if started and frame < N_FRAMES then
                lit  := (red & green & blue) /= "000000000000";
                want := false;
                if px >= 0 and px < 640 and py >= 0 and py < 480 then
                    b := px / 10;
                    height := 480 - py;
                    want := px mod 10 < 8 and
                            (height <= LEVELS(frame * 64 + b) or
                             (height <= PEAKS(frame * 64 + b) and height > PEAKS(frame * 64 + b) - 3));
                    write(text_row, HEX(to_integer(unsigned(red)) + 1));
                    write(text_row, HEX(to_integer(unsigned(green)) + 1));
                    write(text_row, HEX(to_integer(unsigned(blue)) + 1));
                    if px = 639 then
                        writeline(pictures, text_row);
                    end if;
                end if;
                if lit /= want then
                    errors := errors + 1;
                    if errors <= 5 then
                        report "frame " & integer'image(frame) & " x=" & integer'image(px) & " y=" & integer'image(py)
                            & ": should be " & boolean'image(want) & " for lit, but is " & boolean'image(lit)
                            severity warning;
                    end if;
                end if;
            end if;
        end loop;

        if errors = 0 then
            report "PASS: every pixel of " & integer'image(N_FRAMES) & " frames is right.";
        else
            report "FAIL: " & integer'image(errors) & " pixels are wrong." severity error;
        end if;
        done <= true;
        wait;
    end process;
end architecture;
