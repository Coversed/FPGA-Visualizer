-- Checks i2s_audio.vhd by pretending to be the audio adapter: it sends known sounds bit by bit,
-- and listens to what goes to the speakers.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.fft_vectors_pkg.all;

entity i2s_audio_tb is
end entity;

architecture sim of i2s_audio_tb is
    constant N : integer := 300;                        -- how many samples to send
    signal clk, mclk, sclk, lrck, to_chip, to_speaker, out_valid : std_logic := '0';
    signal out_sample : signed(17 downto 0);
    signal done : boolean := false;

    -- 24-bit test sounds: the left and right channels are different.
    function left_sound(i : integer) return integer is
    begin
        return SAMPLES(2048 + i) * 64;
    end function;
    function right_sound(i : integer) return integer is
    begin
        return SAMPLES(2500 + i) * 64 + 37;
    end function;
begin
    clk <= not clk after 5 ns when not done else '0';

    dut : entity work.i2s_audio
        port map (clk, mclk, sclk, lrck, to_chip, to_speaker, out_valid, out_sample);

    -- THE ADAPTER: puts out the next bit a little after sclk falls, as the real chip does.
    process
        variable word : signed(23 downto 0) := (others => '0');
        variable place, i : integer := 0;
        variable last : std_logic := '1';
    begin
        wait until falling_edge(sclk);
        wait for 25 ns;
        if lrck /= last then
            last  := lrck;
            place := 0;
            if lrck = '0' then
                i    := i + 1;
                word := to_signed(left_sound(i), 24);
            else
                word := to_signed(right_sound(i), 24);
            end if;
        else
            place := place + 1;
        end if;
        if place >= 1 and place <= 24 then
            to_chip <= word(24 - place);
        else
            to_chip <= '0';
        end if;
    end process;

    -- THE CHECKS
    process
        variable row : line;
        variable want, wrong, i, last_i : integer := 0;
        variable last_time, gap : time := 0 ns;
        variable started : boolean := false;
    begin
        i := 0;
        while i < N loop
            wait until rising_edge(clk) and out_valid = '1';
            i := i + 1;
            if i > 1 then                               -- the first one starts part-way through
                want := to_integer(shift_right(to_signed(left_sound(i), 25) + to_signed(right_sound(i), 25), 7));
                if to_integer(out_sample) /= want then
                    wrong := wrong + 1;
                end if;
                if i <= 4 then
                    write(row, "Sample " & integer'image(i) & ": got " & integer'image(to_integer(out_sample))
                        & ", should be " & integer'image(want));
                    writeline(output, row);
                end if;
                gap := now - last_time;
                if i > 2 and gap /= 20480 ns then
                    wrong := wrong + 1;
                end if;
            end if;
            last_time := now;
        end loop;
        write(row, "Time between samples: " & integer'image(gap / 1 ns) & " ns (48,828 a second)");
        writeline(output, row);
        if wrong = 0 then
            write(row, "PASS: all " & integer'image(N - 1) & " samples were rebuilt correctly.");
        else
            write(row, "FAIL: " & integer'image(wrong) & " problems.");
        end if;
        writeline(output, row);
        done <= true;
        wait;
    end process;

    -- THE SPEAKERS: read the bits on the rising edge of sclk, as the real chip does.
    process
        variable row : line;
        variable word : signed(23 downto 0) := (others => '0');
        variable place, i, wrong, total, want : integer := 0;
        variable last : std_logic := '1';
    begin
        wait until rising_edge(sclk);
        if lrck /= last then
            last  := lrck;
            place := 0;
            if lrck = '0' then
                i := i + 1;
            end if;
        else
            place := place + 1;
        end if;
        if place >= 1 and place <= 24 then
            word := word(22 downto 0) & to_speaker;
        end if;
        if place = 24 and i > 1 then
            want := right_sound(i);
            if lrck = '0' then
                want := left_sound(i);
            end if;
            total := total + 1;
            if to_integer(word) /= want then
                wrong := wrong + 1;
            end if;
            if total = 400 then
                if wrong = 0 then
                    write(row, string'("PASS: the speakers got exactly the same sound."));
                else
                    write(row, "FAIL: " & integer'image(wrong) & " of 400 speaker samples are wrong.");
                end if;
                writeline(output, row);
            end if;
        end if;
    end process;
end architecture;
