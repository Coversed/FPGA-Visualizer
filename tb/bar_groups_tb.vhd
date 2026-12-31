-- Checks bar_groups.vhd using every answer from the FFT test.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.bar_edges_pkg.all;
use work.fft_vectors_pkg.all;

entity bar_groups_tb is
end entity;

architecture sim of bar_groups_tb is
    signal clk, in_valid, out_valid : std_logic := '0';
    signal length   : unsigned(17 downto 0) := (others => '0');
    signal strength : unsigned(17 downto 0);
    signal bar      : integer range 0 to 63;

    -- The strength of note n in test t.
    function note_strength(t, n : integer) return integer is
        variable x, y : integer;
    begin
        x := abs EXPECTED_RE(t * 512 + n);
        y := abs EXPECTED_IM(t * 512 + n);
        if x > y then
            return x + y / 4 + y / 8;
        end if;
        return y + x / 4 + x / 8;
    end function;
begin
    dut : entity work.bar_groups port map (clk, in_valid, length, out_valid, bar, strength);

    process
        variable row : line;
        variable want, bars, wrong, total : integer := 0;
    begin
        for t in 0 to N_TESTS - 1 loop
            bars := 0;
            for n in 0 to 511 loop
                length   <= to_unsigned(note_strength(t, n), 18);
                in_valid <= '1';
                wait for 5 ns;
                clk <= '1';
                wait for 5 ns;
                clk <= '0';
                if out_valid = '1' then
                    want := 0;
                    for i in EDGES(bars) to EDGES(bars + 1) - 1 loop
                        if note_strength(t, i) > want then
                            want := note_strength(t, i);
                        end if;
                    end loop;
                    total := total + 1;
                    if bar /= bars or to_integer(strength) /= want then
                        wrong := wrong + 1;
                    end if;
                    if t = 2 and (bars = 0 or bars = 40 or bars = 50 or bars = 63) then
                        write(row, "Bar " & integer'image(bars) & ", notes " & integer'image(EDGES(bars)) & " to "
                            & integer'image(EDGES(bars + 1) - 1) & ": got " & integer'image(to_integer(strength))
                            & ", should be " & integer'image(want));
                        writeline(output, row);
                    end if;
                    bars := bars + 1;
                end if;
            end loop;
            if bars /= 64 then
                write(row, "FAIL: test " & integer'image(t) & " gave " & integer'image(bars) & " bars, not 64.");
                writeline(output, row);
                wrong := wrong + 1;
            end if;
        end loop;

        if wrong = 0 then
            write(row, "PASS: all " & integer'image(total) & " bars are right.");
        else
            write(row, "FAIL: " & integer'image(wrong) & " of " & integer'image(total) & " bars are wrong.");
        end if;
        writeline(output, row);
        wait;
    end process;
end architecture;
