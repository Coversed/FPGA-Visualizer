@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\hann_pkg.vhd ..\rtl\window.vhd ..\tb\fft_vectors_pkg.vhd ..\tb\window_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.window_tb -s window_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" window_test -runall > result.txt
findstr /C:"Place" /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
