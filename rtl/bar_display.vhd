-- Draws 64 bars and their peak markers.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bar_display is
    port (
        clk       : in  std_logic;
        pixel_ce  : in  std_logic;                  -- high for one clock per pixel
        x         : in  integer range 0 to 799;     -- from vga_sync
        y         : in  integer range 0 to 524;
        hsync_in  : in  std_logic;
        vsync_in  : in  std_logic;
        bar       : out integer range 0 to 63;      -- which bar we want to know about
        level     : in  integer range 0 to 479;     -- its height, one clock later
        peak      : in  integer range 0 to 479;     -- its marker height, same timing
        red       : out std_logic_vector(3 downto 0);
        green     : out std_logic_vector(3 downto 0);
        blue      : out std_logic_vector(3 downto 0);
        hsync_out : out std_logic;                  -- delayed to match the colours
        vsync_out : out std_logic
    );
end entity;

architecture rtl of bar_display is
    signal pos     : integer range 0 to 9  := 0;   -- how far across the bar
    signal bar_num : integer range 0 to 63 := 0;   -- which bar
begin
    bar <= bar_num;

    process (clk)
    begin
        if rising_edge(clk) then
            if pixel_ce = '1' then

                -- JOB 1: keep track of where we are
                if x = 799 then              -- end of the line: start again
                    pos     <= 0;
                    bar_num <= 0;
                elsif pos = 9 then           -- end of a bar: go to the next one
                    pos <= 0;
                    if bar_num < 63 then
                        bar_num <= bar_num + 1;
                    end if;
                else                         -- still inside a bar
                    pos <= pos + 1;
                end if;

                -- JOB 2: choose the colour, starting with black
                red   <= "0000";
                green <= "0000";
                blue  <= "0000";

                -- The bar, in five fire colours
                if x < 640 and y < 480 and pos < 8 and y >= 480 - level then
                    if y < 96 then           -- top: light yellow
                        red   <= "1111";
                        green <= "1111";
                        blue  <= "1010";
                    elsif y < 192 then       -- gold
                        red   <= "1111";
                        green <= "1100";
                    elsif y < 288 then       -- orange
                        red   <= "1111";
                        green <= "1000";
                    elsif y < 384 then       -- red-orange
                        red   <= "1111";
                        green <= "0100";
                    else                     -- bottom: dark red
                        red   <= "1010";
                        green <= "0001";
                    end if;                  -- ends the colour zones
                end if;                      -- ends the bar

                -- The white peak marker
                if x < 640 and y < 480 and pos < 8 and y >= 480 - peak and y <= 482 - peak then
                    red   <= "1111";
                    green <= "1111";
                    blue  <= "1111";
                end if;

                -- JOB 3: keep the syncs in step with the colours
                hsync_out <= hsync_in;
                vsync_out <= vsync_in;
            end if;
        end if;
    end process;
end architecture;