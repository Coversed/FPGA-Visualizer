-- One FFT butterfly, with small whole numbers.
-- Takes arrows a and b, turns b, then adds and subtracts.
library ieee;
use ieee.std_logic_1164.all;

entity butterfly is
    port (
        clk            : in  std_logic;
        re_a, im_a     : in  integer range -1000 to 1000;    -- arrow a
        re_b, im_b     : in  integer range -1000 to 1000;    -- arrow b
        tw_re, tw_im   : in  integer range -1 to 1;          -- how far to turn b
        top_re, top_im : out integer range -4000 to 4000;    -- a + turned b
        bot_re, bot_im : out integer range -4000 to 4000     -- a - turned b
    );
end entity;

architecture rtl of butterfly is
    signal tr, ti : integer range -2000 to 2000;             -- arrow b after turning
begin
    -- STEP 1: turn arrow b
    tr <= re_b * tw_re - im_b * tw_im;
    ti <= re_b * tw_im + im_b * tw_re;

    process (clk)
    begin
        if rising_edge(clk) then
            -- STEP 2: the top answer is a PLUS the turned b
            top_re <= re_a + tr;
            top_im <= im_a + ti;

            -- STEP 3: the bottom answer is a MINUS the turned b
            bot_re <= re_a - tr;
            bot_im <= im_a - ti;
        end if;
    end process;
end architecture;
