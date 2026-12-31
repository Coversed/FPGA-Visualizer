-- Checks bar_height.vhd over the whole range of strengths.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity bar_height_tb is
end entity;

architecture sim of bar_height_tb is
    signal clk, in_valid, out_valid : std_logic := '0';
    signal in_bar, bar : integer range 0 to 63 := 0;
    signal strength    : unsigned(17 downto 0) := (others => '0');
    signal height      : integer range 0 to 479;
    type list is array (natural range <>) of integer;
    constant SHOWN : list := (0, 300, 1000, 2000, 4000, 8000, 160000);
    constant N_RUNS : integer := 2608;

    -- Works out the right height by halving again and again, not by looking at bits.
    function right_height(v : integer) return integer is
        variable size : integer := 1;
        variable doublings, h : integer := 0;
    begin
        if v = 0 then
            return 4;
        end if;
        while size * 2 <= v loop
            size := size * 2;
            doublings := doublings + 1;
        end loop;
        h := 3 * (doublings * 16 + (v - size) * 16 / size - 72);
        if h < 4 then
            return 4;
        elsif h > 460 then
            return 460;
        end if;
        return h;
    end function;
begin
    dut : entity work.bar_height port map (clk, in_valid, in_bar, strength, out_valid, bar, height);

    process
        variable row : line;
        variable v, wrong, total : integer := 0;
    begin
        for i in 0 to N_RUNS - 1 loop
            if i < SHOWN'length then
                v := SHOWN(i);
            else
                v := ((i - SHOWN'length) * 101) mod 262144;
            end if;
            strength <= to_unsigned(v, 18);
            in_bar   <= i mod 64;
            in_valid <= '1';
            for tick in 1 to 2 loop
                wait for 5 ns;
                clk <= '1';
                wait for 5 ns;
                clk <= '0';
                in_valid <= '0';
            end loop;
            total := total + 1;
            if height /= right_height(v) or bar /= i mod 64 or out_valid /= '1' then
                wrong := wrong + 1;
            end if;
            if i < SHOWN'length then
                write(row, "Strength " & integer'image(v) & ": height " & integer'image(height)
                    & ", should be " & integer'image(right_height(v)));
                writeline(output, row);
            end if;
        end loop;

        if wrong = 0 then
            write(row, "PASS: all " & integer'image(total) & " heights are right.");
        else
            write(row, "FAIL: " & integer'image(wrong) & " of " & integer'image(total) & " heights are wrong.");
        end if;
        writeline(output, row);
        wait;
    end process;
end architecture;
