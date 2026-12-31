-- Which FFT results belong to which bar.
-- Bar b uses results EDGES(b) up to EDGES(b + 1) - 1. Result 0 is skipped: it is not a note.
package bar_edges_pkg is
    type edge_array is array (0 to 64) of integer range 0 to 511;
    constant EDGES : edge_array := (
        1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13,
        14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26,
        27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39,
        40, 41, 42, 45, 49, 54, 59, 64, 70, 77, 85, 93, 102,
        112, 122, 134, 147, 161, 176, 193, 212, 232, 255, 279, 306, 336);
end package;
