@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\theme_colours.vhd ..\tb\theme_colours_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.theme_colours_tb -s theme_colours_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" theme_colours_test -runall > result.txt
findstr /C:"Theme " /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
