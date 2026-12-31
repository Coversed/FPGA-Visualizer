-- Collects sound samples in two trays of 1024. One tray fills while the other is emptied.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sample_buffer is
    port (
        clk        : in  std_logic;
        in_valid   : in  std_logic;                     -- high when a new sample arrives
        in_sample  : in  signed(17 downto 0);
        fft_busy   : in  std_logic;                     -- high when the FFT cannot take samples
        out_valid  : out std_logic;                     -- high for each sample sent to the FFT
        out_sample : out signed(17 downto 0)
    );
end entity;

architecture rtl of sample_buffer is
    -- One memory of 2048 slots: tray '0' is the first half, tray '1' is the second half.
    type ram_type is array (0 to 2047) of signed(17 downto 0);
    signal ram : ram_type := (others => (others => '0'));

    signal filling : std_logic := '0';                  -- which tray is being filled
    signal count   : integer range 0 to 1023 := 0;      -- how many samples are in it

    signal ready   : std_logic := '0';                  -- a full tray is waiting
    signal sending : std_logic := '0';                  -- we are emptying it into the FFT
    signal sent    : integer range 0 to 1023 := 0;      -- how many have gone

    function slot(tray : std_logic; n : integer) return integer is
    begin
        if tray = '1' then
            return 1024 + n;
        end if;
        return n;
    end function;
begin
    process (clk)
    begin
        if rising_edge(clk) then
            -- FILLING: put each new sample in the tray.
            if in_valid = '1' then
                ram(slot(filling, count)) <= in_sample;
                if count = 1023 then                    -- the tray is full
                    count <= 0;
                    ready <= '1';
                    filling <= not filling;             -- swap trays
                else
                    count <= count + 1;
                end if;
            end if;

            -- EMPTYING: send the full tray to the FFT, one sample per clock.
            out_sample <= ram(slot(not filling, sent));
            out_valid  <= sending;
            if sending = '1' then
                if sent = 1023 then
                    sent    <= 0;
                    sending <= '0';
                else
                    sent <= sent + 1;
                end if;
            elsif ready = '1' and fft_busy = '0' then
                sending <= '1';
                ready   <= '0';
            end if;
        end if;
    end process;
end architecture;
