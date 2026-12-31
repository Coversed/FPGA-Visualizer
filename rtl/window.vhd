-- Fades each block of 1024 samples in and out, so the FFT sees no sudden edges.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.hann_pkg.all;

entity window is
    port (
        clk        : in  std_logic;
        in_valid   : in  std_logic;                     -- high when a sample arrives
        in_sample  : in  signed(17 downto 0);
        out_valid  : out std_logic;                     -- high two clocks later
        out_sample : out signed(17 downto 0)
    );
end entity;

architecture rtl of window is
    signal place    : integer range 0 to 1023 := 0;     -- where we are in the block
    signal fade     : signed(17 downto 0) := (others => '0');
    signal sample_1 : signed(17 downto 0) := (others => '0');
    signal valid_1  : std_logic := '0';
begin
    process (clk)
        variable product : signed(35 downto 0);
    begin
        if rising_edge(clk) then
            -- CLOCK 1: look up the fade for this place in the block.
            fade     <= to_signed(HANN(place), 18);
            sample_1 <= in_sample;
            valid_1  <= in_valid;

            if in_valid = '1' then
                if place = 1023 then                -- end of the block: start again
                    place <= 0;
                else
                    place <= place + 1;
                end if;
            end if;

            -- CLOCK 2: multiply, then scale back down. 17 digits = divide by 131072.
            if valid_1 = '1' then
                product    := sample_1 * fade;
                out_sample <= resize(shift_right(product, 17), 18);
            end if;
            out_valid  <= valid_1;
        end if;
    end process;
end architecture;
