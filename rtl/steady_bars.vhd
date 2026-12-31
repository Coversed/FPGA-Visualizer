-- Stops bars being sliced in half on the screen.
-- It keeps its own copy of the bars, and only updates it in the gap between pictures.
library ieee;
use ieee.std_logic_1164.all;

entity steady_bars is
    port (
        clk      : in  std_logic;
        vsync    : in  std_logic;                       -- drops to 0 when a picture has finished
        -- Where the newest bars come from.
        ask_bar  : out integer range 0 to 63;
        new_level, new_peak : in integer range 0 to 479;    -- answered one clock later
        -- Where the display gets its bars.
        show_bar : in  integer range 0 to 63;
        level, peak : out integer range 0 to 479            -- answered one clock later
    );
end entity;

architecture rtl of steady_bars is
    type list is array (0 to 63) of integer range 0 to 479;
    signal levels, peaks : list := (others => 4);       -- the copy on the screen
    signal last_vsync : std_logic := '1';               -- what vsync was one clock ago
    signal copying    : std_logic := '0';
    signal asked      : integer range 0 to 63 := 0;     -- the bar we are asking for
    signal store      : std_logic := '0';               -- an answer has arrived
    signal store_bar  : integer range 0 to 63 := 0;     -- and this is the bar it is for
begin
    ask_bar <= asked;

    process (clk)
    begin
        if rising_edge(clk) then
            last_vsync <= vsync;

            if copying = '1' then                       -- ask for every bar in turn
                if asked = 63 then
                    asked   <= 0;
                    copying <= '0';
                else
                    asked <= asked + 1;
                end if;
            -- YOUR PART: change "false" so that this is true at the moment vsync drops from 1 to 0
            elsif last_vsync = '1' and vsync = '0' then
                copying <= '1';
				
            end if;

            store     <= copying;                       -- answers arrive one clock after asking
            store_bar <= asked;
            if store = '1' then
                levels(store_bar) <= new_level;
                peaks(store_bar)  <= new_peak;
            end if;

            level <= levels(show_bar);
            peak  <= peaks(show_bar);
        end if;
    end process;
end architecture;
