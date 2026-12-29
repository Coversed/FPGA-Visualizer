-- VGA timing for 640 x 480 at 60 Hz. Supplied complete: read it before you write the display.
library ieee;
use ieee.std_logic_1164.all;

entity vga_sync is
    port (
        clk      : in  std_logic;
        pixel_ce : in  std_logic;                      -- high for one clock per pixel (25 MHz)
        x        : out integer range 0 to 799;         -- 0 to 639 is on screen
        y        : out integer range 0 to 524;         -- 0 to 479 is on screen, 0 at the top
        hsync    : out std_logic;                      -- active low
        vsync    : out std_logic                       -- active low
    );
end entity;

architecture rtl of vga_sync is
    signal col : integer range 0 to 799 := 0;
    signal row : integer range 0 to 524 := 0;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if pixel_ce = '1' then
                if col = 799 then
                    col <= 0;
                    if row = 524 then
                        row <= 0;
                    else
                        row <= row + 1;
                    end if;
                else
                    col <= col + 1;
                end if;
            end if;
        end if;
    end process;

    x     <= col;
    y     <= row;
    hsync <= '0' when col >= 656 and col < 752 else '1';   -- 16 pixel gap, then 96 pixels
    vsync <= '0' when row >= 490 and row < 492 else '1';   -- 10 line gap, then 2 lines
end architecture;
