-- Chooses the bar colour for one row of the screen, in one of four themes.
library ieee;
use ieee.std_logic_1164.all;

entity theme_colours is
    port (
        theme  : in  std_logic_vector(1 downto 0);  -- two switches: 00 Fire, 01 Ocean, 10 Neon, 11 Sunset
        y      : in  integer range 0 to 524;        -- the row, counted from the top of the screen
        colour : out std_logic_vector(11 downto 0)  -- 4 bits each of red, green and blue
    );
end entity;

architecture rtl of theme_colours is
    signal zone : integer range 0 to 4;             -- which fifth of the screen: 0 = top, 4 = bottom
begin
    -- Which zone is this row in?
    process (y)
    begin
        if y < 96 then
            zone <= 0;
        elsif y < 192 then
            zone <= 1;
        elsif y < 288 then
            zone <= 2;
        elsif y < 384 then
            zone <= 3;
        else
            zone <= 4;
        end if;
    end process;

    -- Which colour does this theme use there?
    process (theme, zone)
    begin
        case theme is
            when "00" =>                            -- Fire
                case zone is
                    when 0 => colour <= x"FFA";
                    when 1 => colour <= x"FC0";
                    when 2 => colour <= x"F80";
                    when 3 => colour <= x"F40";
                    when 4 => colour <= x"A10";
                end case;
            when "01" =>                          -- Ocean
                case zone is
                    when 0 => colour <= x"DFF";
                    when 1 => colour <= x"6DF";
                    when 2 => colour <= x"0AF";
                    when 3 => colour <= x"06D";
                    when 4 => colour <= x"038";
                end case;
            when "10" =>                          -- Neon
                case zone is
                    when 0 => colour <= x"FFF";
                    when 1 => colour <= x"F6F";
                    when 2 => colour <= x"F0C";
                    when 3 => colour <= x"90F";
                    when 4 => colour <= x"40C";
                end case;
            when others =>                            -- Sunset: the catch-all, no quotes
                case zone is
                    when 0 => colour <= x"FE8";
                    when 1 => colour <= x"FA5";
                    when 2 => colour <= x"F57";
                    when 3 => colour <= x"B39";
                    when 4 => colour <= x"528";
                end case;
        end case;
    end process;
end architecture;