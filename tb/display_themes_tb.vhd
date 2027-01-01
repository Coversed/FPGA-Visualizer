-- Checks that bar_display.vhd uses the theme picked by the switches, draws the marker white in
-- every theme, and keeps the gaps and the rest of the screen black.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity display_themes_tb is
end entity;

architecture sim of display_themes_tb is
    signal clk, pixel_ce : std_logic := '0';
    signal theme  : std_logic_vector(1 downto 0) := "00";
    signal x      : integer range 0 to 799 := 0;
    signal y      : integer range 0 to 524 := 0;
    signal bar    : integer range 0 to 63;
    signal red, green, blue : std_logic_vector(3 downto 0);
    signal hs, vs : std_logic;
    signal done   : boolean := false;
    constant LEVEL : integer := 400;                -- every bar is 400 pixels tall
    constant PEAK  : integer := 440;                -- with its marker above it
begin
    clk <= not clk after 5 ns when not done else '0';

    process (clk)
    begin
        if rising_edge(clk) then
            pixel_ce <= not pixel_ce;
        end if;
    end process;

    dut : entity work.bar_display
        port map (clk => clk, pixel_ce => pixel_ce, theme => theme, x => x, y => y,
                  hsync_in => '1', vsync_in => '1', bar => bar, level => LEVEL, peak => PEAK,
                  red => red, green => green, blue => blue, hsync_out => hs, vsync_out => vs);

    process
        -- Three hex digits per colour, from the top of the screen down.
        type colour_list is array (0 to 3) of std_logic_vector(59 downto 0);
        constant THEMES : colour_list := (
            x"FFAFC0F80F40A10",
            x"DFF6DF0AF06D038",
            x"FFFF6FF0C90F40C",
            x"FE8FA5F57B39528");
        type name_list is array (0 to 3) of string(1 to 6);
        constant NAMES : name_list := ("Fire  ", "Ocean ", "Neon  ", "Sunset");
        variable want  : std_logic_vector(11 downto 0);
        variable z, total, wrong, all_wrong : integer := 0;
        variable row   : line;
    begin
        for t in 0 to 3 loop
            theme <= std_logic_vector(to_unsigned(t, 2));
            wrong := 0;
            for r in 0 to 524 loop
                if r mod 5 = 0 or r mod 96 = 95 or r mod 96 = 1 or (r > 35 and r < 46) then
                    for c in 0 to 799 loop
                        x <= c;
                        y <= r;
                        wait until rising_edge(clk) and pixel_ce = '1';
                        wait for 1 ns;
                        want := x"000";
                        if c < 640 and r < 480 and c mod 10 < 8 then
                            if 480 - r <= LEVEL then
                                z := r / 96;
                                want := THEMES(t)(59 - 12 * z downto 48 - 12 * z);
                            elsif 480 - r <= PEAK and 480 - r > PEAK - 3 then
                                want := x"FFF";
                            end if;
                        end if;
                        total := total + 1;
                        if (red & green & blue) /= want then
                            wrong := wrong + 1;
                        end if;
                    end loop;
                end if;
            end loop;
            write(row, "Theme " & NAMES(t) & ": " & integer'image(wrong) & " pixels wrong");
            writeline(output, row);
            all_wrong := all_wrong + wrong;
        end loop;
        if all_wrong = 0 then
            write(row, "PASS: all " & integer'image(total) & " pixels have the right colour.");
        else
            write(row, "FAIL: " & integer'image(all_wrong) & " of " & integer'image(total) & " pixels are wrong.");
        end if;
        writeline(output, row);
        done <= true;
        wait;
    end process;
end architecture;
