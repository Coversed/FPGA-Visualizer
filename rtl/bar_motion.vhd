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
    signal old_level, old_peak : integer range 0 to 479 := 0;    -- what we read from memory
    signal height_1 : integer range 0 to 479 := 0;
    signal bar_1    : integer range 0 to 63  := 0;
    signal valid_1  : std_logic := '0';
begin
    process (clk)
        variable new_level, new_peak : integer range -479 to 479;
    begin
        if rising_edge(clk) then
            -- CLOCK 1: read the old values, and carry everything else along to the next clock.
            old_level <= levels(in_bar);
            -- YOUR PART: do the same for old_peak, using peaks
			old_peak <= peaks(in_bar);

            height_1  <= height;
            bar_1     <= in_bar;
            valid_1   <= in_valid;

            -- CLOCK 2: work out the new values and store them.
            if valid_1 = '1' then
                -- THE BAR: let it fall, but keep the new height if that is bigger.
                new_level := old_level - BAR_FALL;
                if height_1 > new_level then
                    new_level := height_1;
                end if;

                -- THE MARKER: let it fall, but never below its bar.
                new_peak := old_peak - MARKER_FALL;
                if new_level > new_peak then
                    new_peak := new_level;
                end if;

                levels(bar_1) <= new_level;
                peaks(bar_1)  <= new_peak;
            end if;

            level <= levels(show_bar);
            peak  <= peaks(show_bar);
        end if;
    end process;
end architecture;
