-- Makes the bars and their white markers fall smoothly, and remembers them for the display.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bar_motion is
    generic (
        BAR_FALL    : integer := 24;                    -- most a bar can drop at a time, in pixels
        MARKER_FALL : integer := 6                      -- most a marker can drop at a time
    );
    port (
        clk        : in  std_logic;
        -- New heights arrive here.
        in_valid   : in  std_logic;
        in_bar     : in  integer range 0 to 63;
        height     : in  integer range 0 to 479;
        -- The display asks about a bar here, and is answered one clock later.
        show_bar   : in  integer range 0 to 63;
        level      : out integer range 0 to 479;
        peak       : out integer range 0 to 479
    );
end entity;

architecture rtl of bar_motion is
    type list is array (0 to 63) of integer range 0 to 479;
    signal levels : list := (others => 4);              -- where each bar is now
    signal peaks  : list := (others => 4);              -- where each marker is now
begin
    process (clk)
        variable new_level, new_peak : integer range -479 to 479;
    begin
        if rising_edge(clk) then
            if in_valid = '1' then
                -- THE BAR: let it fall, but keep the new height if that is bigger.
                new_level := levels(in_bar) - BAR_FALL;
                if height > new_level then
                    new_level := height;
                end if;

                -- THE MARKER: let it fall, but never below its bar.
                new_peak := peaks(in_bar) - MARKER_FALL;
                if new_level > new_peak then
                    new_peak := new_level;
                end if;

                levels(in_bar) <= new_level;
                if new_peak > 0 then
                    peaks(in_bar) <= new_peak;
                else
                    peaks(in_bar) <= 0;
                end if;
            end if;

            level <= levels(show_bar);
            peak  <= peaks(show_bar);
        end if;
    end process;
end architecture;
