-- Squeezes 512 note strengths into 64 bars, by keeping the loudest note in each bar.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.bar_edges_pkg.all;

entity bar_groups is
    port (
        clk       : in  std_logic;
        in_valid  : in  std_logic;                      -- high for each strength, notes 0 to 511 in order
        length    : in  unsigned(17 downto 0);          -- the strength of this note
        out_valid : out std_logic;                      -- high when a bar is finished
        bar       : out integer range 0 to 63;          -- which bar it is
        strength  : out unsigned(17 downto 0)           -- the loudest note in it
    );
end entity;

architecture rtl of bar_groups is
    signal note    : integer range 0 to 511 := 0;                   -- which note is arriving
    signal bar_num : integer range 0 to 64  := 0;                   -- which bar we are filling (64 = all done)
    signal loudest : unsigned(17 downto 0)  := (others => '0');     -- loudest so far in this bar
begin
    process (clk)
        variable best : unsigned(17 downto 0);
    begin
        if rising_edge(clk) then
            out_valid <= '0';
            if in_valid = '1' then

                if note > 0 and bar_num < 64 then
                    best := loudest;                    -- the loudest before this note

                    -- Keep whichever is louder.
                    if length > best then
                        best := length;
                    end if;

                    if note = EDGES(bar_num + 1) - 1 then      -- last note in this bar
                        bar       <= bar_num;
                        strength  <= best;
                        out_valid <= '1';
                        loudest   <= (others => '0');          -- start the next bar from nothing
                        bar_num   <= bar_num + 1;
                    else                                       -- more notes to come
                        loudest <= best;
                    end if;
                end if;

                if note = 511 then                      -- that was the last note: start again
                    note    <= 0;
                    bar_num <= 0;
                else
                    note <= note + 1;
                end if;
            end if;
        end if;
    end process;
end architecture;
