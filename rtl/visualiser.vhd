-- The whole chain: sound samples in, bar levels and peak markers out.
--
--   sound -> buffer -> window -> FFT -> length -> groups -> height -> movement -> display
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity visualiser is
    generic (
        BAR_FALL    : integer := 24;
        MARKER_FALL : integer := 6
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        in_valid  : in  std_logic;                      -- high when a sound sample arrives
        in_sample : in  signed(17 downto 0);
        show_bar  : in  integer range 0 to 63;          -- the display asks about this bar
        level     : out integer range 0 to 479;         -- and gets its answers one clock later
        peak      : out integer range 0 to 479
    );
end entity;

architecture rtl of visualiser is
    -- The wires between the pieces, in order.
    signal fft_busy : std_logic;

    signal tray_valid : std_logic;                      -- buffer to window
    signal tray       : signed(17 downto 0);

    signal faded_valid : std_logic;                     -- window to FFT
    signal faded       : signed(17 downto 0);

    signal note_valid : std_logic;                      -- FFT to length
    signal re, im     : signed(17 downto 0);

    signal length_valid : std_logic;                    -- length to groups
    signal length       : unsigned(17 downto 0);

    signal group_valid : std_logic;                     -- groups to height
    signal group_bar   : integer range 0 to 63;
    signal strength    : unsigned(17 downto 0);

    signal height_valid : std_logic;                    -- height to movement
    signal height_bar   : integer range 0 to 63;
    signal height       : integer range 0 to 479;
begin
    step_1 : entity work.sample_buffer
        port map (clk => clk, in_valid => in_valid, in_sample => in_sample, fft_busy => fft_busy,
                  out_valid => tray_valid, out_sample => tray);

    step_2 : entity work.window
        port map (clk => clk, in_valid => tray_valid, in_sample => tray,
                  out_valid => faded_valid, out_sample => faded);

    step_3 : entity work.fft
        port map (clk => clk, rst => rst, in_valid => faded_valid, in_sample => faded, busy => fft_busy,
                  out_valid => note_valid, out_re => re, out_im => im);

    step_4 : entity work.magnitude
        port map (clk => clk, in_valid => note_valid, re => re, im => im,
                  out_valid => length_valid, length => length);

    step_5 : entity work.bar_groups
        port map (clk => clk, in_valid => length_valid, length => length,
                  out_valid => group_valid, bar => group_bar, strength => strength);

    step_6 : entity work.bar_height
        port map (clk => clk, in_valid => group_valid, in_bar => group_bar, strength => strength,
                  out_valid => height_valid, bar => height_bar, height => height);

    step_7 : entity work.bar_motion
        generic map (BAR_FALL => BAR_FALL, MARKER_FALL => MARKER_FALL)
        port map (clk => clk, in_valid => height_valid, in_bar => height_bar, height => height,
                  show_bar => show_bar, level => level, peak => peak);
end architecture;
