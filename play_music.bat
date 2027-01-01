@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim\music mkdir quick_sim\music
cd quick_sim\music
del frames.txt spectrum.gif spectrum.png result.txt 2>nul
echo Building...
call "%VIVADO%\xvhdl.bat" ..\..\rtl\twiddle_pkg.vhd ..\..\rtl\hann_pkg.vhd ..\..\rtl\bar_edges_pkg.vhd ..\..\rtl\sample_buffer.vhd ..\..\rtl\window.vhd ..\..\rtl\fft.vhd ..\..\rtl\magnitude.vhd ..\..\rtl\bar_groups.vhd ..\..\rtl\bar_height.vhd ..\..\rtl\bar_motion.vhd ..\..\rtl\visualiser.vhd ..\..\rtl\vga_sync.vhd ..\..\rtl\theme_colours.vhd ..\..\rtl\bar_display.vhd ..\..\tb\display_vectors_pkg.vhd ..\..\tb\visualiser_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.visualiser_tb -s music > build.txt || goto failed
echo Playing 48 pictures of music. This takes a few minutes...
call "%VIVADO%\xsim.bat" music -runall > result.txt
findstr /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
echo Making the animation...
py ..\..\scripts\make_gif.py frames.txt
if exist spectrum.gif start "" spectrum.gif
pause
exit /b
:failed
findstr /I "error" build.txt
pause
