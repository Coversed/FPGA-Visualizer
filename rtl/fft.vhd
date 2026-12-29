-- 1024-point FFT with one butterfly, used 5120 times.
--
-- STAGE 2: THIS IS THE HEART OF THE PROJECT, AND YOU WRITE IT. As supplied it returns zeros.
--
-- The testbench expects these exact sums, so round the way they say:
--   Load sample n at address bit_reverse(n), with imaginary part 0.
--   For stage s = 0 to 9:  half = 2**s, and for each pair (a, b = a + half):
--     k  = (a mod half) * 512 / half
--     tr = re(b)*TW_RE(k) - im(b)*TW_IM(k)          full width, no rounding yet
--     ti = re(b)*TW_IM(k) + im(b)*TW_RE(k)
--     re(a) = (re(a)*2**17 + tr + 2**17) / 2**18    "/" means shift right: round, then halve
--     im(a) = (im(a)*2**17 + ti + 2**17) / 2**18
--     re(b), im(b) = the same with tr and ti subtracted, using the old re(a) and im(a)
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.twiddle_pkg.all;

entity fft is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;                      -- synchronous, active high
        in_valid  : in  std_logic;                      -- high for one clock per sample
        in_sample : in  signed(17 downto 0);
        busy      : out std_logic;                      -- high while samples are not accepted
        out_valid : out std_logic;                      -- high for each result, bins 0 to 511 in order
        out_re    : out signed(17 downto 0);
        out_im    : out signed(17 downto 0)
    );
end entity;

architecture rtl of fft is
    -- TODO 1: a RAM of 1024 words, 36 bits each (real and imaginary together).
    -- TODO 2: load samples in bit-reversed order.
    -- TODO 3: a state machine that reads a and b, does the butterfly, and writes both back.
    --         You have about 2 million clocks between blocks of 1024 samples, so take several
    --         clocks for each butterfly and keep it simple.
    -- TODO 4: send out bins 0 to 511.
    signal count : integer range 0 to 1023 := 0;
    signal sending : std_logic := '0';
begin
    busy   <= sending;
    out_re <= (others => '0');
    out_im <= (others => '0');

    -- Placeholder: after 1024 samples, send 512 zeros.
    process (clk)
    begin
        if rising_edge(clk) then
            out_valid <= sending;
            if rst = '1' then
                count   <= 0;
                sending <= '0';
            elsif sending = '1' then
                if count = 511 then
                    count   <= 0;
                    sending <= '0';
                else
                    count <= count + 1;
                end if;
            elsif in_valid = '1' then
                if count = 1023 then
                    count   <= 0;
                    sending <= '1';
                else
                    count <= count + 1;
                end if;
            end if;
        end if;
    end process;
end architecture;
