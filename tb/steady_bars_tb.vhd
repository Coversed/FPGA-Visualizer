-- Checks steady_bars.vhd: the bars change all the time, but the screen's copy must not
-- change until a picture has finished.
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

entity steady_bars_tb is
end entity;

architecture sim of steady_bars_tb is
    signal clk : std_logic := '0';
    signal vsync : std_logic := '1';
    signal ask_bar, show_bar : integer range 0 to 63 := 0;
    signal new_level, new_peak, level, peak : integer range 0 to 479 := 0;
    signal height : integer range 0 to 200 := 100;      -- the newest bars are all based on this
    signal done : boolean := false;
begin
    clk <= not clk after 5 ns when not done else '0';

    dut : entity work.steady_bars
        port map (clk, vsync, ask_bar, new_level, new_peak, show_bar, level, peak);

    process (clk)
    begin
        if rising_edge(clk) then
            new_level <= height + ask_bar;
            new_peak  <= height + ask_bar + 100;
        end if;
    end process;

    process
        variable row : line;
        variable changed, old, total : integer := 0;

        procedure wait_clocks(n : integer) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
            end loop;
        end procedure;

        procedure look(want : integer; variable bad : inout integer) is
        begin
            for b in 0 to 63 loop
                show_bar <= b;
                wait_clocks(3);
                total := total + 1;
                if level /= want + b or peak /= want + b + 100 then
                    bad := bad + 1;
                end if;
            end loop;
        end procedure;
    begin
        for picture in 1 to 5 loop
            height <= 100 + picture * 10;               -- new bars are ready
            wait_clocks(5);
            vsync <= '0';                               -- the picture finishes
            wait_clocks(200);
            vsync <= '1';
            wait_clocks(5);
            look(100 + picture * 10, old);              -- the screen should show them now
            height <= 7;                                -- the bars change halfway down the picture
            wait_clocks(200);
            look(100 + picture * 10, changed);          -- the screen should NOT have changed
        end loop;

        write(row, "Bars not updated between pictures: " & integer'image(old));
        writeline(output, row);
        write(row, "Bars that changed during a picture: " & integer'image(changed));
        writeline(output, row);
        if old = 0 and changed = 0 then
            write(row, "PASS: all " & integer'image(total) & " bars stayed steady.");
        else
            write(row, "FAIL: " & integer'image(old + changed) & " of " & integer'image(total) & " bars are wrong.");
        end if;
        writeline(output, row);
        done <= true;
        wait;
    end process;
end architecture;
