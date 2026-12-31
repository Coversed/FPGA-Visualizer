-- A built-in test sound: one note that slides from low to high, over and over.
-- It lets the bars move on a real board before any music is connected.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity test_sound is
    generic (CLOCKS_PER_SAMPLE : integer := 2048);      -- 100 MHz / 2048 = 48,828 samples a second
    port (
        clk        : in  std_logic;
        out_valid  : out std_logic;
        out_sample : out signed(17 downto 0)
    );
end entity;

architecture rtl of test_sound is
    constant LOWEST  : unsigned(31 downto 0) := to_unsigned(8796093, 32);      -- about 100 Hz
    constant HIGHEST : unsigned(31 downto 0) := to_unsigned(879609302, 32);    -- about 10,000 Hz
    signal wait_count : integer range 0 to CLOCKS_PER_SAMPLE - 1 := 0;
    signal place      : unsigned(31 downto 0) := (others => '0');              -- how far through the wave
    signal pitch      : unsigned(31 downto 0) := LOWEST;                       -- how far to move each sample
begin
    process (clk)
        variable ramp : unsigned(16 downto 0);
    begin
        if rising_edge(clk) then
            out_valid <= '0';
            if wait_count = CLOCKS_PER_SAMPLE - 1 then
                wait_count <= 0;
                place      <= place + pitch;
                if pitch > HIGHEST then
                    pitch <= LOWEST;
                else
                    pitch <= pitch + shift_right(pitch, 16);                   -- slide up a tiny bit
                end if;

                -- A triangle wave: up for half the time, down for the other half.
                ramp := place(30 downto 14);
                if place(31) = '1' then
                    ramp := not ramp;
                end if;
                out_sample <= signed('0' & ramp) - 65536;
                out_valid  <= '1';
            else
                wait_count <= wait_count + 1;
            end if;
        end if;
    end process;
end architecture;
