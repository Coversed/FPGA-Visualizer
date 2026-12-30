-- Checks butterfly.vhd. You do not need to change this file.
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

entity butterfly_test is
end entity;

architecture sim of butterfly_test is
    signal clk : std_logic := '0';
    signal re_a, im_a, re_b, im_b : integer range -1000 to 1000 := 0;
    signal tw_re, tw_im : integer range -1 to 1 := 0;
    signal top_re, top_im, bot_re, bot_im : integer range -4000 to 4000;

    type numbers is array (natural range <>) of integer;
    type table is array (natural range <>) of numbers(0 to 9);
    -- a, b, twiddle, right top answer, right bottom answer
    constant TESTS : table := (
        ( 4,  0,   2, 0,   1,  0,    6,  0,    2,  0),
        (-3,  0,  -3, 0,   1,  0,   -6,  0,    0,  0),
        ( 6,  0,  -6, 0,   1,  0,    0,  0,   12,  0),
        ( 1,  1,   5, 2,   0, -1,    3, -4,   -1,  6),
        (10, 10,   4, 4,   0, -1,   14,  6,    6, 14));
begin
    dut : entity work.butterfly
        port map (clk, re_a, im_a, re_b, im_b, tw_re, tw_im, top_re, top_im, bot_re, bot_im);

    process
        variable row : line;
        variable wrong : integer := 0;

        procedure pair(name : string; re, im : integer) is
        begin
            write(row, name & " (" & integer'image(re) & ", " & integer'image(im) & ")");
        end procedure;
    begin
        for i in TESTS'range loop
            re_a  <= TESTS(i)(0);  im_a  <= TESTS(i)(1);
            re_b  <= TESTS(i)(2);  im_b  <= TESTS(i)(3);
            tw_re <= TESTS(i)(4);  tw_im <= TESTS(i)(5);
            wait for 5 ns;
            clk <= '1';
            wait for 5 ns;
            clk <= '0';

            write(row, "Test " & integer'image(i + 1) & ": ");
            pair("top", top_re, top_im);
            pair("  bottom", bot_re, bot_im);
            if top_re = TESTS(i)(6) and top_im = TESTS(i)(7) and bot_re = TESTS(i)(8) and bot_im = TESTS(i)(9) then
                write(row, string'("  right"));
            else
                wrong := wrong + 1;
                pair("  WRONG, should be top", TESTS(i)(6), TESTS(i)(7));
                pair(" bottom", TESTS(i)(8), TESTS(i)(9));
            end if;
            writeline(output, row);
        end loop;

        if wrong = 0 then
            write(row, string'("PASS: all 5 butterflies are right."));
        else
            write(row, "FAIL: " & integer'image(wrong) & " of 5 butterflies are wrong.");
        end if;
        writeline(output, row);
        wait;
    end process;
end architecture;
