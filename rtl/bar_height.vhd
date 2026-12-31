-- Turns a strength into a bar height in pixels. Every doubling adds 48 pixels.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity bar_height is
    port (
        clk       : in  std_logic;
        in_valid  : in  std_logic;                      -- high when a strength is ready
        in_bar    : in  integer range 0 to 63;          -- which bar it is for
        strength  : in  unsigned(17 downto 0);
        out_valid : out std_logic;                      -- high two clocks later
        bar       : out integer range 0 to 63;
        height    : out integer range 0 to 479          -- in pixels
    );
end entity;

architecture rtl of bar_height is
    signal steps   : integer range 0 to 287 := 0;       -- doublings, counted in sixteenths
    signal bar_1   : integer range 0 to 63  := 0;
    signal valid_1 : std_logic := '0';
begin
    process (clk)
        variable top     : integer range 0 to 17;       -- where the first 1 is
        variable shifted : unsigned(21 downto 0);
        variable raw     : integer range -216 to 645;
        variable h       : integer range -216 to 645;
    begin
        if rising_edge(clk) then
            -- CLOCK 1: count the doublings.
            -- Each doubling makes a binary number one digit longer, so find the first 1.
            if in_valid = '1' then
                top := 0;
                for i in 0 to 17 loop
                    if strength(i) = '1' then
                        top := i;
                    end if;
                end loop;
                -- The next 4 digits say how far it is towards the next doubling, in sixteenths.
                shifted := shift_right(strength & "0000", top);
                if strength = 0 then
                    steps <= 0;
                else
                    steps <= top * 16 + to_integer(shifted(3 downto 0));
                end if;
            end if;
            bar_1   <= in_bar;
            valid_1 <= in_valid;

            -- CLOCK 2: turn it into pixels. 3 pixels per sixteenth = 48 per doubling.
            if valid_1 = '1' then
                raw := 3 * (steps - 72);
                h   := 4;                                   -- quiet bars are 4 pixels tall

                -- Keep the bar on the screen.
                if raw > 460 then
                    h := 460;
                elsif raw > 4 then
                    h := raw;
                end if;

                height    <= h;
            end if;
            bar       <= bar_1;
            out_valid <= valid_1;
        end if;
    end process;
end architecture;
