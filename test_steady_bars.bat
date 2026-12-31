@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\steady_bars.vhd ..\tb\steady_bars_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.steady_bars_tb -s steady_bars_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" steady_bars_test -runall > result.txt
findstr /C:"Bars " /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
