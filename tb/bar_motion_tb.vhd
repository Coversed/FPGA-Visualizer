-- Checks bar_motion.vhd against all 48 pictures of the test tune.
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
use work.music_heights_pkg.all;
use work.display_vectors_pkg.all;

entity bar_motion_tb is
end entity;

architecture sim of bar_motion_tb is
    signal clk, in_valid : std_logic := '0';
    signal in_bar, show_bar : integer range 0 to 63 := 0;
    signal height, level, peak : integer range 0 to 479 := 0;
begin
    dut : entity work.bar_motion
        port map (clk => clk, in_valid => in_valid, in_bar => in_bar, height => height,
                  show_bar => show_bar, level => level, peak => peak);

    process
        variable row : line;
        variable i, wrong_bars, wrong_markers : integer := 0;

        procedure tick is
        begin
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
            clk <= '0';
        end procedure;
    begin
        for picture in 0 to MAX_FRAMES - 1 loop
            for b in 0 to 63 loop                       -- send in the new heights
                in_bar   <= b;
                height   <= HEIGHTS(picture * 64 + b);
                in_valid <= '1';
                tick;
            end loop;
            in_valid <= '0';
            for b in 0 to 63 loop                       -- then ask for every bar, as the display does
                show_bar <= b;
                tick;
                i := picture * 64 + b;
                if level /= LEVELS(i) then
                    wrong_bars := wrong_bars + 1;
                end if;
                if peak /= PEAKS(i) then
                    wrong_markers := wrong_markers + 1;
                end if;
                if b = 2 and picture < 5 then
                    write(row, "Picture " & integer'image(picture + 1) & ", bar 2: new height "
                        & integer'image(HEIGHTS(i)) & ", bar " & integer'image(level) & ", marker "
                        & integer'image(peak) & " (should be " & integer'image(PEAKS(i)) & ")");
                    writeline(output, row);
                end if;
            end loop;
        end loop;

        if wrong_bars = 0 and wrong_markers = 0 then
            write(row, string'("PASS: every bar and marker is right in all 48 pictures."));
        else
            write(row, "FAIL: " & integer'image(wrong_bars) & " bars and " & integer'image(wrong_markers)
                & " markers are wrong, out of 3072 of each.");
        end if;
        writeline(output, row);
        wait;
    end process;
end architecture;
