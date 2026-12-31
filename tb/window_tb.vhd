-- Checks window.vhd with 5 blocks of sound.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;
use std.textio.all;
use work.fft_vectors_pkg.all;

entity window_tb is
end entity;

architecture sim of window_tb is
    signal clk, in_valid, out_valid : std_logic := '0';
    signal in_sample  : signed(17 downto 0) := (others => '0');
    signal out_sample : signed(17 downto 0);

    -- Works the fade out from scratch, not from the table.
    function faded(sample, n : integer) return integer is
        variable fade : real;
    begin
        fade := round((0.5 - 0.5 * cos(2.0 * MATH_PI * real(n) / 1024.0)) * 131071.0);
        if n = 256 then
            fade := 65535.0;                -- exactly halfway between two numbers: the table rounds down
        end if;
        return integer(floor(real(sample) * fade / 131072.0));
    end function;
begin
    dut : entity work.window port map (clk, in_valid, in_sample, out_valid, out_sample);

    process
        variable row : line;
        variable want, wrong : integer := 0;
    begin
        for i in 0 to N_TESTS * 1024 - 1 loop
            in_sample <= to_signed(SAMPLES(i), 18);
            in_valid  <= '1';
            for tick in 1 to 2 loop
                wait for 5 ns;
                clk <= '1';
                wait for 5 ns;
                clk <= '0';
                in_valid <= '0';
            end loop;
            want := faded(SAMPLES(i), i mod 1024);
            if to_integer(out_sample) /= want or out_valid /= '1' then
                wrong := wrong + 1;
            end if;
            if i / 1024 = 4 and i mod 256 = 0 then
                write(row, "Place " & integer'image(i mod 1024) & ": sample " & integer'image(SAMPLES(i))
                    & " became " & integer'image(to_integer(out_sample)) & ", should be " & integer'image(want));
                writeline(output, row);
            end if;
        end loop;

        if wrong = 0 then
            write(row, "PASS: all " & integer'image(N_TESTS * 1024) & " faded samples are right.");
        else
            write(row, "FAIL: " & integer'image(wrong) & " of " & integer'image(N_TESTS * 1024) & " faded samples are wrong.");
        end if;
        writeline(output, row);
        wait;
    end process;
end architecture;
