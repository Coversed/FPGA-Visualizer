-- Practice: works out which two slots (a and b) each FFT butterfly uses.
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

entity fft_pairs is
end entity;

architecture sim of fft_pairs is
    constant N : integer := 8;                      -- how many slots. Try 16!

    signal clk  : std_logic := '0';
    signal done : boolean := false;
    signal half : integer range 1 to N     := 1;    -- how far apart the pair is
    signal pos  : integer range 0 to N - 1 := 0;    -- how far through this group
    signal a    : integer range 0 to N - 1 := 0;    -- first slot
    signal b    : integer range 0 to 2 * N;         -- second slot
begin
    clk <= not clk after 5 ns when not done else '0';

    b <= a + half;

    process (clk)
    begin
        if rising_edge(clk) and not done then
            if b = N - 1 then                -- last slot used: start the next pass
                pos <= 0;
                a   <= 0;
                if half = N / 2 then
                    done <= true;            -- that was the last pass
                else
                    half <= half * 2;
                end if;
            elsif pos = half - 1 then        -- end of a group: jump past the used slots
                pos <= 0;
                a   <= b + 1;
            else                             -- still inside a group
                pos <= pos + 1;
                a   <= a + 1;
            end if;
        end if;
    end process;

    -- Prints each pair. Only for the simulator, never part of the chip.
    process (clk)
        variable row : line;
    begin
        if rising_edge(clk) and not done then
            if a = 0 then
                write(row, string'("half = "));
                write(row, half);
                write(row, string'(":  "));
            end if;
            write(row, a);
            write(row, string'("-"));
            write(row, b);
            write(row, string'("  "));
            if b = N - 1 then
                writeline(output, row);
            end if;
        end if;
    end process;
end architecture;
