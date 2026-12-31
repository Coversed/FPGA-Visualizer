-- Talks to the Pmod I2S2 audio adapter.
-- Sends it the clocks it needs, rebuilds the sound samples it sends back one bit at a time,
-- and passes the same sound straight on to the speakers.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity i2s_audio is
    port (
        clk        : in  std_logic;                     -- 100 MHz
        mclk       : out std_logic;                     -- 12.5 MHz: the adapter's master clock
        sclk       : out std_logic;                     -- 3.125 MHz: one tick per bit
        lrck       : out std_logic;                     -- 48.8 kHz: 0 = left channel, 1 = right channel
        data_in    : in  std_logic;                     -- bits from the adapter
        data_out   : out std_logic;                     -- bits to the speakers
        out_valid  : out std_logic;                     -- high when a new sample is ready
        out_sample : out signed(17 downto 0)            -- left and right mixed together
    );
end entity;

architecture rtl of i2s_audio is
    -- One counter makes all three clocks. Each binary digit runs at half the speed of the one before.
    signal count : unsigned(10 downto 0) := (others => '0');

    signal data_1, data_2 : std_logic := '0';           -- data_in, made safe to use with our clock
    signal bits  : signed(23 downto 0) := (others => '0');      -- the bits collected so far
    signal left  : signed(23 downto 0) := (others => '0');
begin
    process (clk)
        variable bit_number : integer range 0 to 31;
        variable tick       : integer range 0 to 31;
        variable mixed      : signed(24 downto 0);
    begin
        if rising_edge(clk) then
            count <= count + 1;
            mclk  <= count(2);                          -- 100 MHz / 8
            sclk  <= count(4);                          -- 100 MHz / 32
            lrck  <= count(10);                         -- 100 MHz / 2048

            -- The adapter runs on its own timing, so its data goes through two registers first.
            data_1   <= data_in;
            data_2   <= data_1;
            data_out <= data_2;                         -- straight through to the speakers

            bit_number := to_integer(count(9 downto 5));    -- which bit of this channel we are on
            tick       := to_integer(count(4 downto 0));    -- how far through that bit
            out_valid  <= '0';

            -- I2S leaves bit 0 empty, then sends 24 bits, biggest first. Read each one near its middle.
            if tick = 20 and bit_number >= 1 and bit_number <= 24 then
                bits <= bits(22 downto 0) & data_2;
            end if;

            -- All 24 have arrived.
            if tick = 0 and bit_number = 25 then
                if count(10) = '0' then
                    left <= bits;
                else
                    mixed      := resize(left, 25) + resize(bits, 25);
                    out_sample <= resize(shift_right(mixed, 7), 18);    -- average, then keep the top 18 bits
                    out_valid  <= '1';
                end if;
            end if;
        end if;
    end process;
end architecture;
