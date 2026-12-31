-- Checks magnitude.vhd with a few small arrows, then every answer from the FFT test.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use std.textio.all;
use work.fft_vectors_pkg.all;

entity magnitude_tb is
end entity;

architecture sim of magnitude_tb is
    signal clk, in_valid, out_valid : std_logic := '0';
    signal re, im : signed(17 downto 0) := (others => '0');
    signal length : unsigned(17 downto 0);
    type pairs is array (natural range <>) of integer;
    constant SMALL_TESTS : pairs := (300, 400,  0, -600,  400, -400,  -131072, -131072);
    constant N_SMALL : integer := SMALL_TESTS'length / 2;
begin
    dut : entity work.magnitude port map (clk, in_valid, re, im, out_valid, length);

    process
        variable row : line;
        variable x, y, want, got, wrong, total : integer := 0;
        variable exact, percent, worst : real := 0.0;
    begin
        for i in 0 to N_SMALL + N_TESTS * 512 - 1 loop
            if i < N_SMALL then
                x := SMALL_TESTS(2 * i);
                y := SMALL_TESTS(2 * i + 1);
            else
                x := EXPECTED_RE(i - N_SMALL);
                y := EXPECTED_IM(i - N_SMALL);
            end if;
            re <= to_signed(x, 18);
            im <= to_signed(y, 18);
            in_valid <= '1';
            for tick in 1 to 2 loop
                wait for 5 ns;
                clk <= '1';
                wait for 5 ns;
                clk <= '0';
                in_valid <= '0';
            end loop;

            got := to_integer(length);
            if abs x > abs y then
                want := abs x + abs y / 4 + abs y / 8;
            else
                want := abs y + abs x / 4 + abs x / 8;
            end if;
            total := total + 1;
            if got /= want or out_valid /= '1' then
                wrong := wrong + 1;
            end if;

            exact := sqrt(real(x) * real(x) + real(y) * real(y));
            if exact > 100.0 then
                percent := 100.0 * abs(real(got) - exact) / exact;
                if percent > worst then
                    worst := percent;
                end if;
            end if;
            if i < N_SMALL then
                write(row, "Arrow (" & integer'image(x) & ", " & integer'image(y) & "): got "
                    & integer'image(got) & ", should be " & integer'image(want)
                    & ", exact length " & integer'image(integer(exact)));
                writeline(output, row);
            end if;
        end loop;

        write(row, "Furthest from the exact length: " & integer'image(integer(worst)) & " percent");
        writeline(output, row);
        if wrong = 0 then
            write(row, "PASS: all " & integer'image(total) & " lengths are right.");
        else
            write(row, "FAIL: " & integer'image(wrong) & " of " & integer'image(total) & " lengths are wrong.");
        end if;
        writeline(output, row);
        wait;
    end process;
end architecture;
