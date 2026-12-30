-- A complete 8-number FFT, built from the pieces you already know.
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

entity fft8 is
end entity;

architecture sim of fft8 is
    type numbers is array (0 to 7) of integer;

    -- CHANGE THIS: the 8 numbers of your sound (keep them between -9 and 9)
    constant SOUND : numbers := (5, -2, -1, -2, 5, -2, -1, -2);

    -- The shuffle: sample 1 goes in slot 4, sample 3 in slot 6, and so on
    constant SHUFFLE : numbers := (0, 4, 2, 6, 1, 5, 3, 7);

    -- How far to turn. 1024 means 1, so 724 means 0.707
    constant TW_RE : numbers := (1024, 724, 0, -724, 0, 0, 0, 0);
    constant TW_IM : numbers := (0, -724, -1024, -724, 0, 0, 0, 0);

    type step is (LOAD, ASK, WAITING, SUMS, WRITE_BACK, NEXT_PAIR, FINISHED);
    signal state : step := LOAD;

    signal clk    : std_logic := '0';
    signal clocks : integer := 0;
    signal mem_re, mem_im : numbers := (others => 0);                    -- the memory
    signal half : integer range 1 to 8 := 1;                             -- the slot counter
    signal pos, a, b : integer range 0 to 15 := 0;
    signal re_a, im_a, re_b, im_b : integer := 0;                        -- the two arrows
    signal top_re, top_im, bot_re, bot_im : integer := 0;                -- the two answers

    -- Divides by 1024 and rounds to the nearest whole number
    function shrink(v : integer) return integer is
    begin
        return (v + 512 + 1024 * 1024) / 1024 - 1024;
    end function;
begin
    clk <= not clk after 5 ns when state /= FINISHED else '0';
    b   <= a + half;

    process (clk)
        variable k, tr, ti : integer;
    begin
        if rising_edge(clk) then
            if state /= LOAD then
                clocks <= clocks + 1;
            end if;

            case state is
                when LOAD =>                         -- put each sample in its shuffled slot
                    for n in 0 to 7 loop
                        mem_re(SHUFFLE(n)) <= SOUND(n);
                    end loop;
                    state <= ASK;

                when ASK =>                          -- ask the memory for slots a and b
                    state <= WAITING;

                when WAITING =>                      -- the two arrows arrive
                    re_a <= mem_re(a);  im_a <= mem_im(a);
                    re_b <= mem_re(b);  im_b <= mem_im(b);
                    state <= SUMS;

                when SUMS =>                         -- the butterfly
                    k  := pos * 4 / half;            -- which twiddle factor to use
                    tr := shrink(re_b * TW_RE(k) - im_b * TW_IM(k));
                    ti := shrink(re_b * TW_IM(k) + im_b * TW_RE(k));
                    top_re <= re_a + tr;  top_im <= im_a + ti;
                    bot_re <= re_a - tr;  bot_im <= im_a - ti;
                    state <= WRITE_BACK;

                when WRITE_BACK =>                   -- answers go back in the same slots
                    mem_re(a) <= top_re;  mem_im(a) <= top_im;
                    mem_re(b) <= bot_re;  mem_im(b) <= bot_im;
                    state <= NEXT_PAIR;

                when NEXT_PAIR =>                    -- your slot counter
                    state <= ASK;
                    if b = 7 then                    -- end of the pass
                        pos <= 0;
                        a   <= 0;
                        if half = 4 then
                            state <= FINISHED;
                        else
                            half <= half * 2;
                        end if;
                    elsif pos = half - 1 then        -- end of a group: jump
                        pos <= 0;
                        a   <= b + 1;
                    else                             -- still inside a group
                        pos <= pos + 1;
                        a   <= a + 1;
                    end if;

                when FINISHED =>
                    null;
            end case;
        end if;
    end process;

    -- Prints the results. Only for the simulator, never part of the chip.
    process
        variable row : line;
        variable big, small, strength : integer;
    begin
        wait until state = FINISHED;
        for i in 0 to 4 loop
            big      := abs mem_re(i);
            small    := abs mem_im(i);
            if small > big then
                strength := small;  small := big;  big := strength;
            end if;
            strength := big + small / 4 + small / 8;           -- roughly the arrow's length
            write(row, integer'image(i) & " wiggles: ");
            write(row, "(" & integer'image(mem_re(i)) & ", " & integer'image(mem_im(i)) & ")", left, 11);
            for n in 1 to strength loop
                write(row, string'("#"));
            end loop;
            writeline(output, row);
        end loop;
        write(row, "Clock ticks used: " & integer'image(clocks));
        writeline(output, row);
        wait;
    end process;
end architecture;
