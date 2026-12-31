-- Plays the test tune into the whole chain, and checks every pixel that reaches the monitor.
-- Also writes the pictures to frames.txt for scripts/make_gif.py.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.display_vectors_pkg.all;

entity visualiser_tb is
    generic (N_FRAMES : integer := 48);
end entity;

architecture sim of visualiser_tb is
    signal clk, pixel_ce, in_valid : std_logic := '0';
    signal rst       : std_logic := '1';
    signal in_sample : signed(17 downto 0) := (others => '0');
    signal x : integer range 0 to 799;
    signal y : integer range 0 to 524;
    signal hs, vs, hsync, vsync : std_logic;
    signal bar : integer range 0 to 63;
    signal level, peak : integer range 0 to 479;
    signal red, green, blue : std_logic_vector(3 downto 0);
    signal done : boolean := false;
begin
    clk <= not clk after 5 ns when not done else '0';
    rst <= '0' after 100 ns;

    process (clk)
    begin
        if rising_edge(clk) then
            pixel_ce <= not pixel_ce;
        end if;
    end process;

    chain : entity work.visualiser
        port map (clk => clk, rst => rst, in_valid => in_valid, in_sample => in_sample,
                  show_bar => bar, level => level, peak => peak);

    sync : entity work.vga_sync
        port map (clk => clk, pixel_ce => pixel_ce, x => x, y => y, hsync => hs, vsync => vs);

    display : entity work.bar_display
        port map (clk => clk, pixel_ce => pixel_ce, x => x, y => y, hsync_in => hs, vsync_in => vs,
                  bar => bar, level => level, peak => peak,
                  red => red, green => green, blue => blue, hsync_out => hsync, vsync_out => vsync);

    -- THE MUSIC: one block of 1024 samples in the gap before each picture.
    process
        file tune : text open read_mode is "../../tb/tune.txt";
        variable row : line;
        variable value : integer;
    begin
        for picture in 1 to N_FRAMES loop
            wait until falling_edge(vs);
            for n in 1 to 1024 loop
                readline(tune, row);
                read(row, value);
                wait until rising_edge(clk);
                in_sample <= to_signed(value, 18);
                in_valid  <= '1';
                wait until rising_edge(clk);
                in_valid  <= '0';
                for gap in 1 to 6 loop
                    wait until rising_edge(clk);
                end loop;
            end loop;
        end loop;
        wait;
    end process;

    -- THE MONITOR: finds the picture from the sync pulses, and checks each pixel.
    process
        constant HEX : string(1 to 16) := "0123456789ABCDEF";
        file pictures : text open write_mode is "frames.txt";
        variable row, message : line;
        variable last_h, last_v : std_logic := '1';
        variable col, rows_seen : integer := 1000;
        variable px, py, i, up, frame, wrong, before : integer := 0;
        variable started, lit, want : boolean := false;
    begin
        while frame < N_FRAMES loop
            wait until rising_edge(clk) and pixel_ce = '1';
            col := col + 1;
            if hsync = '1' and last_h = '0' then
                col := 0;
                rows_seen := rows_seen + 1;
            end if;
            if vsync = '1' and last_v = '0' then
                rows_seen := 0;
                started := true;
            end if;
            if vsync = '0' and last_v = '1' and started then
                frame := frame + 1;
                write(message, "Picture " & integer'image(frame) & ": " & integer'image(wrong - before) & " wrong pixels");
                writeline(output, message);
                before := wrong;
            end if;
            last_h := hsync;
            last_v := vsync;

            px := col - 48;
            py := rows_seen - 33;
            if started and frame < N_FRAMES and px >= 0 and px < 640 and py >= 0 and py < 480 then
                i    := frame * 64 + px / 10;
                up   := 480 - py;
                lit  := (red & green & blue) /= "000000000000";
                want := px mod 10 < 8 and (up <= LEVELS(i) or (up <= PEAKS(i) and up > PEAKS(i) - 3));
                if lit /= want then
                    wrong := wrong + 1;
                end if;
                write(row, HEX(to_integer(unsigned(red)) + 1));
                write(row, HEX(to_integer(unsigned(green)) + 1));
                write(row, HEX(to_integer(unsigned(blue)) + 1));
                if px = 639 then
                    writeline(pictures, row);
                end if;
            end if;
        end loop;

        if wrong = 0 then
            write(message, "PASS: sound in, bars out. Every pixel of " & integer'image(N_FRAMES) & " pictures is right.");
        else
            write(message, "FAIL: " & integer'image(wrong) & " pixels are wrong.");
        end if;
        writeline(output, message);
        done <= true;
        wait;
    end process;
end architecture;
