@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\theme_colours.vhd ..\rtl\bar_display.vhd ..\tb\display_themes_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.display_themes_tb -s display_themes_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" display_themes_test -runall > result.txt
findstr /C:"Theme " /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
