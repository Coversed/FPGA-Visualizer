-- Works out the length of an arrow (how strong a note is) from its two scores.
-- Pythagoras needs a square root, which is slow and large in hardware.
-- This uses a close estimate instead: big + a quarter of small + an eighth of small.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity magnitude is
    port (
        clk       : in  std_logic;
        in_valid  : in  std_logic;                  -- high when re and im are ready
        re, im    : in  signed(17 downto 0);
        out_valid : out std_logic;                  -- high three clocks later, when the length is ready
        length    : out unsigned(17 downto 0)
    );
end entity;

architecture rtl of magnitude is
    signal size_re, size_im : unsigned(17 downto 0) := (others => '0');   -- without minus signs
    signal big, small       : unsigned(17 downto 0) := (others => '0');
    signal valid_1, valid_2 : std_logic := '0';
begin
    process (clk)
    begin
        if rising_edge(clk) then
            -- CLOCK 1: drop any minus signs. "abs" does that.
            if in_valid = '1' then
                size_re <= unsigned(abs(re));
                -- YOUR PART: do the same for size_im, using im
				size_im <= unsigned(abs(im));
            end if;
            valid_1 <= in_valid;

            -- CLOCK 2: sort them into big and small.
            if valid_1 = '1' then
                if size_re > size_im then
                    big   <= size_re;
                    small <= size_im;
                else
                    big   <= size_im;
                    small <= size_re;
                end if;
            end if;
            valid_2 <= valid_1;

            -- CLOCK 3: the estimate.
            if valid_2 = '1' then
                length <= big + shift_right(small, 2) + shift_right(small, 3);
            end if;
            out_valid <= valid_2;
        end if;
    end process;
end architecture;
