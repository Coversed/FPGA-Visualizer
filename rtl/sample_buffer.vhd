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
    attribute ram_style : string;
    attribute ram_style of ram : signal is "block";     -- ask Vivado to use a real memory block

    -- Slot numbers are 11 bits: the first bit is the tray, the other 10 are the place in it.
    signal write_slot, read_slot : unsigned(10 downto 0);

    signal filling : std_logic := '0';                  -- which tray is being filled
    signal count   : integer range 0 to 1023 := 0;      -- how many samples are in it

    signal ready   : std_logic := '0';                  -- a full tray is waiting
    signal sending : std_logic := '0';                  -- we are emptying it into the FFT
    signal sent    : integer range 0 to 1023 := 0;      -- how many have gone
begin
    write_slot <= filling & to_unsigned(count, 10);     -- the tray being filled
    -- YOUR PART: read_slot is the OTHER tray, at place "sent"
    read_slot <= (not filling) & to_unsigned(sent, 10);
	

    -- THE MEMORY: one side writes, the other side reads.
    process (clk)
    begin
        if rising_edge(clk) then
            if in_valid = '1' then
                ram(to_integer(write_slot)) <= in_sample;
            end if;
            out_sample <= ram(to_integer(read_slot));
        end if;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            -- FILLING: count the samples going into the tray.
            if in_valid = '1' then
                if count = 1023 then                    -- the tray is full
                    count <= 0;
                    ready <= '1';
                    filling <= not filling;             -- swap trays
                else
                    count <= count + 1;
                end if;
            end if;

            -- EMPTYING: send the full tray to the FFT, one sample per clock.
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
