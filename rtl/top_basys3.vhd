-- Connects the visualiser to the real pins of a Basys 3 board.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity top_basys3 is
    generic (CLOCKS_PER_SAMPLE : integer := 2048);
    port (
        clk       : in  std_logic;                      -- 100 MHz from the board
        use_audio : in  std_logic;                      -- switch SW0: down = test sound, up = real audio
	    theme     : in  std_logic_vector(1 downto 0);   -- switches SW2 and SW1: the colours
        vga_red   : out std_logic_vector(3 downto 0);
        vga_green : out std_logic_vector(3 downto 0);
        vga_blue  : out std_logic_vector(3 downto 0);
        vga_hsync : out std_logic;
        vga_vsync : out std_logic;
        -- The audio adapter. "in" is sound coming in, "spk" is sound going to the speakers.
        in_mclk   : out std_logic;
        in_lrck   : out std_logic;
        in_sclk   : out std_logic;
        in_data   : in  std_logic;
        spk_mclk  : out std_logic;
        spk_lrck  : out std_logic;
        spk_sclk  : out std_logic;
        spk_data  : out std_logic
    );
end entity;

architecture rtl of top_basys3 is
    signal tick       : unsigned(1 downto 0) := "00";
    signal pixel_ce   : std_logic := '0';
    signal start_up   : unsigned(3 downto 0) := "0000";
    signal rst        : std_logic := '1';
    signal in_valid, test_valid, audio_valid    : std_logic;
    signal in_sample, test_sample, audio_sample : signed(17 downto 0);
    signal switch_1, switch_2 : std_logic := '0';
    signal theme_1, theme_2   : std_logic_vector(1 downto 0) := "00";
    signal mclk, lrck, sclk   : std_logic;
    signal x          : integer range 0 to 799;
    signal y          : integer range 0 to 524;
    signal hs, vs     : std_logic;
    signal bar        : integer range 0 to 63;
    signal level, peak : integer range 0 to 479;
    signal ask_bar     : integer range 0 to 63;
    signal new_level, new_peak : integer range 0 to 479;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            -- One pixel every 4 clocks: 100 MHz / 4 = 25 MHz.
            tick <= tick + 1;
            if tick = 3 then
                pixel_ce <= '1';
            else
                pixel_ce <= '0';
            end if;

            -- The switch can move at any moment, so it goes through two registers first.
            switch_1 <= use_audio;
            switch_2 <= switch_1;
			theme_1 <= theme;
            theme_2 <= theme_1;

            -- Choose which sound to show.
            if switch_2 = '1' then
                in_valid  <= audio_valid;
                in_sample <= audio_sample;
            else
                in_valid  <= test_valid;
                in_sample <= test_sample;
            end if;

            -- Hold everything in reset for the first few clocks after power-up.
            if start_up = 15 then
                rst <= '0';
            else
                start_up <= start_up + 1;
            end if;
        end if;
    end process;

    sound : entity work.test_sound
        generic map (CLOCKS_PER_SAMPLE => CLOCKS_PER_SAMPLE)
        port map (clk => clk, out_valid => test_valid, out_sample => test_sample);

    audio : entity work.i2s_audio
        port map (clk => clk, mclk => mclk, sclk => sclk, lrck => lrck, data_in => in_data, data_out => spk_data,
                  out_valid => audio_valid, out_sample => audio_sample);
    in_mclk  <= mclk;
    in_lrck  <= lrck;
    in_sclk  <= sclk;
    spk_mclk <= mclk;
    spk_lrck <= lrck;
    spk_sclk <= sclk;

    -- The board updates its bars twice as often as the simulation, so they fall half as far each time.
    chain : entity work.visualiser
        generic map (BAR_FALL => 12, MARKER_FALL => 3)
        port map (clk => clk, rst => rst, in_valid => in_valid, in_sample => in_sample,
                  show_bar => ask_bar, level => new_level, peak => new_peak);

    -- Holds the bars still while a picture is being drawn.
    steady : entity work.steady_bars
        port map (clk => clk, vsync => vs, ask_bar => ask_bar, new_level => new_level, new_peak => new_peak,
                  show_bar => bar, level => level, peak => peak);

    timing : entity work.vga_sync
        port map (clk => clk, pixel_ce => pixel_ce, x => x, y => y, hsync => hs, vsync => vs);

    display : entity work.bar_display
        port map (clk => clk, pixel_ce => pixel_ce, theme => theme_2, x => x, y => y, hsync_in => hs, vsync_in => vs,
                  bar => bar, level => level, peak => peak,
                  red => vga_red, green => vga_green, blue => vga_blue,
                  hsync_out => vga_hsync, vsync_out => vga_vsync);
end architecture;
