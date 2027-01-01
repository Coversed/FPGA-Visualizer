-- Checks theme_colours.vhd on every visible row, in all four themes.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity theme_colours_tb is
end entity;

architecture sim of theme_colours_tb is
    signal theme  : std_logic_vector(1 downto 0) := "00";
    signal y      : integer range 0 to 524 := 0;
    signal colour : std_logic_vector(11 downto 0);
begin
    dut : entity work.theme_colours
        port map (theme => theme, y => y, colour => colour);

    process
        constant HEX : string(1 to 16) := "0123456789ABCDEF";
        -- Three hex digits per colour, from the top of the screen down.
        type colour_list is array (0 to 3) of string(1 to 15);
        constant WANT : colour_list := (
            "FFAFC0F80F40A10",
            "DFF6DF0AF06D038",
            "FFFF6FF0C90F40C",
            "FE8FA5F57B39528");
        type name_list is array (0 to 3) of string(1 to 6);
        constant NAMES : name_list := ("Fire  ", "Ocean ", "Neon  ", "Sunset");
        type counts is array (0 to 3) of integer;
        variable wrong, first_row : counts := (others => 0);
        variable first_got : string(1 to 12);
        variable got   : string(1 to 3);
        variable total, all_wrong, z : integer := 0;
        variable row   : line;
    begin
        -- The theme changes on every step, so a circuit that remembers an old colour gets caught.
        for r in 0 to 479 loop
            for t in 0 to 3 loop
                y     <= r;
                theme <= std_logic_vector(to_unsigned(t, 2));
                wait for 10 ns;
                for d in 0 to 2 loop
                    if is_x(colour) then
                        got(d + 1) := '?';
                    else
                        got(d + 1) := HEX(to_integer(unsigned(colour(11 - 4 * d downto 8 - 4 * d))) + 1);
                    end if;
                end loop;
                z := r / 96;
                total := total + 1;
                if got /= WANT(t)(z * 3 + 1 to z * 3 + 3) then
                    if wrong(t) = 0 then
                        first_row(t) := r;
                        first_got(t * 3 + 1 to t * 3 + 3) := got;
                    end if;
                    wrong(t)  := wrong(t) + 1;
                    all_wrong := all_wrong + 1;
                end if;
            end loop;
        end loop;

        for t in 0 to 3 loop
            write(row, "Theme " & NAMES(t) & ": " & integer'image(wrong(t)) & " of 480 rows wrong");
            if wrong(t) > 0 then
                z := first_row(t) / 96;
                write(row, ". First is row " & integer'image(first_row(t)) & ": wanted "
                    & WANT(t)(z * 3 + 1 to z * 3 + 3) & ", got " & first_got(t * 3 + 1 to t * 3 + 3));
            end if;
            writeline(output, row);
        end loop;
        if all_wrong = 0 then
            write(row, "PASS: all " & integer'image(total) & " colours are right.");
        else
            write(row, "FAIL: " & integer'image(all_wrong) & " of " & integer'image(total) & " colours are wrong.");
        end if;
        writeline(output, row);
        wait;
    end process;
end architecture;
