-- Checks sample_buffer.vhd: samples keep arriving without a break while full trays are sent out.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.fft_vectors_pkg.all;

entity sample_buffer_tb is
end entity;

architecture sim of sample_buffer_tb is
    signal clk, in_valid, fft_busy, out_valid : std_logic := '0';
    signal in_sample  : signed(17 downto 0) := (others => '0');
    signal out_sample : signed(17 downto 0);
    signal done : boolean := false;
begin
    clk <= not clk after 5 ns when not done else '0';

    dut : entity work.sample_buffer
        port map (clk, in_valid, in_sample, fft_busy, out_valid, out_sample);

    -- The sound: a new sample every 4 clocks, never stopping.
    process
    begin
        for i in 0 to N_TESTS * 1024 - 1 loop
            in_sample <= to_signed(SAMPLES(i), 18);
            in_valid  <= '1';
            wait until rising_edge(clk);
            in_valid  <= '0';
            for gap in 1 to 3 loop
                wait until rising_edge(clk);
            end loop;
        end loop;
        wait;
    end process;

    -- The FFT: takes 1024 samples, then is busy for a while.
    process
        variable row : line;
        variable wrong, tray_wrong, clocks : integer := 0;
    begin
        for tray in 0 to N_TESTS - 1 loop
            tray_wrong := 0;
            for n in 0 to 1023 loop
                clocks := 0;
                loop
                    wait until rising_edge(clk);
                    clocks := clocks + 1;
                    exit when out_valid = '1' or clocks > 10000;
                end loop;
                if out_valid /= '1' or to_integer(out_sample) /= SAMPLES(tray * 1024 + n) then
                    tray_wrong := tray_wrong + 1;
                end if;
            end loop;
            write(row, "Tray " & integer'image(tray + 1) & ": " & integer'image(tray_wrong) & " samples wrong");
            writeline(output, row);
            wrong := wrong + tray_wrong;
            fft_busy <= '1';
            for i in 1 to 2000 loop
                wait until rising_edge(clk);
            end loop;
            fft_busy <= '0';
        end loop;

        if wrong = 0 then
            write(row, "PASS: all " & integer'image(N_TESTS * 1024) & " samples came out in order.");
        else
            write(row, "FAIL: " & integer'image(wrong) & " of " & integer'image(N_TESTS * 1024) & " samples are wrong.");
        end if;
        writeline(output, row);
        done <= true;
        wait;
    end process;
end architecture;
