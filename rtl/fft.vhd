-- 1024-point FFT with one butterfly, used 5120 times.
-- Loads 1024 samples in shuffled order, does 10 passes of butterflies, sends out 512 results.
-- The FFT's memory, in a box of its own: 1024 slots of 36 bits. It answers one clock after it is asked.
library ieee;
use ieee.std_logic_1164.all;

entity fft_memory is
    port (
        clk      : in  std_logic;
        write_on : in  std_logic;                       -- 1 means write, 0 means only read
        slot     : in  integer range 0 to 1023;
        data_in  : in  std_logic_vector(35 downto 0);
        data_out : out std_logic_vector(35 downto 0)
    );
end entity;

architecture rtl of fft_memory is
    -- Keep the box sealed, so Vivado cannot move its output register into the multipliers.
    attribute keep_hierarchy : string;
    attribute keep_hierarchy of rtl : architecture is "yes";

    type ram_type is array (0 to 1023) of std_logic_vector(35 downto 0);
    signal ram : ram_type := (others => (others => '0'));
    attribute ram_style : string;
    attribute ram_style of ram : signal is "block";     -- use a real memory block, not logic
begin
    process (clk)
    begin
        if rising_edge(clk) then
            if write_on = '1' then
                ram(slot) <= data_in;
            end if;
            data_out <= ram(slot);
        end if;
    end process;
end architecture;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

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
    -- The steps. The seven in the middle are one butterfly, repeated 5120 times.
    type step is (LOAD, ASK_A, ASK_B, MULTIPLY, SUMS, WRITE_A, WRITE_B, NEXT_PAIR, SEND);
    signal state : step := LOAD;
    signal count : integer range 0 to 1023 := 0;           -- which sample or result we are on

    -- The memory: 1024 slots, 36 bits each. re is bits 35 to 18, im is bits 17 to 0.
    signal ram_slot : integer range 0 to 1023;             -- which slot to use
    signal ram_we   : std_logic;                           -- 1 means write, 0 means only read
    signal ram_in   : std_logic_vector(35 downto 0);       -- what to write
    signal ram_out  : std_logic_vector(35 downto 0);       -- what was read

    -- The slot counter: which two slots this butterfly uses.
    signal half : integer range 1 to 512  := 1;            -- how far apart they are
    signal pos  : integer range 0 to 511  := 0;            -- how far through this group
    signal a, b : integer range 0 to 1023 := 0;            -- the two slots

    -- The twiddle factor: how far to turn arrow b.
    signal k      : integer range 0 to 511 := 0;           -- which one in the table
    signal k_step : integer range 1 to 512 := 512;         -- how far to move along the table each time
    signal tw_re, tw_im : signed(17 downto 0) := (others => '0');

    -- The butterfly's numbers.
    signal re_a, im_a     : signed(17 downto 0) := (others => '0');        -- arrow a
    signal re_re, im_im   : signed(35 downto 0) := (others => '0');        -- the four multiplications
    signal re_im, im_re   : signed(35 downto 0) := (others => '0');
    signal top_re, top_im : signed(17 downto 0) := (others => '0');        -- a + turned b
    signal bot_re, bot_im : signed(17 downto 0) := (others => '0');        -- a - turned b

    constant ZEROS : std_logic_vector(17 downto 0) := (others => '0');

    -- The shuffle: write the number in binary, then read it backwards.
    function bit_reverse(n : integer) return integer is
        variable forwards, backwards : unsigned(9 downto 0);
    begin
        forwards := to_unsigned(n, 10);
        for i in 0 to 9 loop
            backwards(i) := forwards(9 - i);
        end loop;
        return to_integer(backwards);
    end function;

    -- Scales an answer back down, rounds it, and halves it so it can never get too big.
    function halve(v : signed(37 downto 0)) return signed is
    begin
        return resize(shift_right(v + 2**17, 18), 18);
    end function;
begin
    -- THE MEMORY. It answers one clock after it is asked.
    memory : entity work.fft_memory
        port map (clk => clk, write_on => ram_we, slot => ram_slot, data_in => ram_in, data_out => ram_out);

    -- WHAT TO ASK THE MEMORY FOR, in each step.
    process (state, count, a, b, in_valid, in_sample, top_re, top_im, bot_re, bot_im)
    begin
        ram_slot <= count;
        ram_we   <= '0';
        ram_in   <= (others => '0');
        case state is
            when LOAD =>
                ram_slot <= bit_reverse(count);                     -- WHERE: the shuffled slot
                ram_in   <= std_logic_vector(in_sample) & ZEROS;    -- WHAT: the sample, then zeros
                ram_we   <= in_valid;                               -- WHEN: a sample has arrived
            when ASK_A =>
                ram_slot <= a;
            when ASK_B =>
                ram_slot <= b;
            when WRITE_A =>                                         -- top answer goes back in slot a
                ram_slot <= a;
                ram_in   <= std_logic_vector(top_re) & std_logic_vector(top_im);
                ram_we   <= '1';
            when WRITE_B =>                                         -- bottom answer goes back in slot b
                ram_slot <= b;
                ram_in   <= std_logic_vector(bot_re) & std_logic_vector(bot_im);
                ram_we   <= '1';
            when others =>
                null;                                               -- SEND reads slots 0, 1, 2 ... in order
        end case;
    end process;

    -- Split the arrow back into its two scores.
    out_re <= signed(ram_out(35 downto 18));
    out_im <= signed(ram_out(17 downto 0));

    b <= (a + half) mod 1024;

    busy <= '0' when state = LOAD else '1';

    -- WHAT HAPPENS IN EACH STEP.
    process (clk)
        variable tr, ti         : signed(37 downto 0);     -- arrow b after turning
        variable big_a_re, big_a_im : signed(37 downto 0); -- arrow a, scaled up to match
    begin
        if rising_edge(clk) then
            out_valid <= '0';
            case state is
                when LOAD =>
                    if in_valid = '1' then
                        if count = 1023 then               -- that was the last sample
                            count <= 0;
                            state <= ASK_A;
                        else
                            count <= count + 1;
                        end if;
                    end if;

                when ASK_A =>                              -- ask for arrow a
                    tw_re <= to_signed(work.twiddle_pkg.TW_RE(k), 18);        -- look up how far to turn
                    tw_im <= to_signed(work.twiddle_pkg.TW_IM(k), 18);
                    state <= ASK_B;

                when ASK_B =>                              -- arrow a has arrived; ask for arrow b
                    re_a  <= signed(ram_out(35 downto 18));
                    im_a  <= signed(ram_out(17 downto 0));
                    state <= MULTIPLY;

                when MULTIPLY =>                           -- arrow b has arrived; start turning it
                    re_re <= signed(ram_out(35 downto 18)) * tw_re;
                    im_im <= signed(ram_out(17 downto 0))  * tw_im;
                    re_im <= signed(ram_out(35 downto 18)) * tw_im;
                    im_re <= signed(ram_out(17 downto 0))  * tw_re;
                    state <= SUMS;

                when SUMS =>
                    tr := resize(re_re, 38) - resize(im_im, 38);       -- finish turning arrow b
                    ti := resize(re_im, 38) + resize(im_re, 38);
                    big_a_re := shift_left(resize(re_a, 38), 17);      -- the table is scaled up by 2**17,
                    big_a_im := shift_left(resize(im_a, 38), 17);      -- so scale arrow a up to match

                    top_re <= halve(big_a_re + tr);                    -- top: a PLUS turned b
                    top_im <= halve(big_a_im + ti);

                    bot_re <= halve(big_a_re - tr);                    -- bottom: a MINUS turned b
                    bot_im <= halve(big_a_im - ti);
                    state  <= WRITE_A;

                when WRITE_A =>
                    state <= WRITE_B;

                when WRITE_B =>
                    state <= NEXT_PAIR;

                when NEXT_PAIR =>                          -- your slot counter
                    state <= ASK_A;
                    if b = 1023 then                       -- end of the pass
                        pos <= 0;
                        a   <= 0;
                        k   <= 0;
                        if half = 512 then                 -- that was the last pass
                            half   <= 1;
                            k_step <= 512;
                            state  <= SEND;
                        else
                            half   <= half * 2;
                            k_step <= k_step / 2;
                        end if;
                    elsif pos = half - 1 then              -- end of a group: jump
                        pos <= 0;
                        a   <= b + 1;
                        k   <= 0;
                    else                                   -- still inside a group
                        pos <= pos + 1;
                        a   <= a + 1;
                        k   <= k + k_step;
                    end if;

                when SEND =>
                    out_valid <= '1';                      -- the answer is ready on the next clock
                    if count = 511 then                    -- that was the last result
                        count <= 0;
                        state <= LOAD;
                    else
                        count <= count + 1;
                    end if;
            end case;

            if rst = '1' then
                state     <= LOAD;
                count     <= 0;
                out_valid <= '0';
                half      <= 1;
                pos       <= 0;
                a         <= 0;
                k         <= 0;
                k_step    <= 512;
            end if;
        end if;
    end process;
end architecture;
