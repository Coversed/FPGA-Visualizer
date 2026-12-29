-- Self-checking testbench: compares every FFT result with the Python model, bit for bit.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.fft_vectors_pkg.all;

entity fft_tb is
end entity;

architecture sim of fft_tb is
    constant CLK_PERIOD : time    := 10 ns;
    constant TIMEOUT    : integer := 2097152;        -- clocks for 1024 samples on the board: the real limit

    signal clk, rst, in_valid, busy, out_valid : std_logic := '0';
    signal in_sample, out_re, out_im : signed(17 downto 0) := (others => '0');
    signal done : boolean := false;
begin
    clk <= not clk after CLK_PERIOD / 2 when not done else '0';

    dut : entity work.fft
        port map (clk => clk, rst => rst, in_valid => in_valid, in_sample => in_sample,
                  busy => busy, out_valid => out_valid, out_re => out_re, out_im => out_im);

    process
        variable errors, total, clocks, bin, i : integer := 0;
    begin
        rst <= '1';
        wait for 5 * CLK_PERIOD;
        wait until rising_edge(clk);
        rst <= '0';

        for test in 0 to N_TESTS - 1 loop
            for n in 0 to 1023 loop
                in_sample <= to_signed(SAMPLES(test * 1024 + n), 18);
                in_valid  <= '1';
                wait until rising_edge(clk);
                in_valid  <= '0';
                wait until rising_edge(clk);         -- a gap, as there is between real samples
            end loop;

            errors := 0;
            clocks := 0;
            bin    := 0;
            while bin < 512 loop
                wait until rising_edge(clk);
                clocks := clocks + 1;
                assert clocks < TIMEOUT report "the FFT did not finish in time" severity failure;
                if out_valid = '1' then
                    i := test * 512 + bin;
                    if to_integer(out_re) /= EXPECTED_RE(i) or to_integer(out_im) /= EXPECTED_IM(i) then
                        errors := errors + 1;
                        if errors <= 3 then
                            report "test " & integer'image(test) & " bin " & integer'image(bin)
                                & ": got " & integer'image(to_integer(out_re)) & ", " & integer'image(to_integer(out_im))
                                & " expected " & integer'image(EXPECTED_RE(i)) & ", " & integer'image(EXPECTED_IM(i))
                                severity warning;
                        end if;
                    end if;
                    bin := bin + 1;
                end if;
            end loop;
            total := total + errors;
            report "test " & integer'image(test) & ": " & integer'image(errors) & " wrong bins, took "
                & integer'image(clocks) & " clocks";

            while busy = '1' loop
                wait until rising_edge(clk);
            end loop;
        end loop;

        if total = 0 then
            report "PASS: all " & integer'image(N_TESTS * 512) & " bins match.";
        else
            report "FAIL: " & integer'image(total) & " of " & integer'image(N_TESTS * 512) & " bins do not match."
                severity error;
        end if;
        done <= true;
        wait;
    end process;
end architecture;
