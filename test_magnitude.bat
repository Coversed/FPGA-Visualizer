@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\magnitude.vhd ..\tb\fft_vectors_pkg.vhd ..\tb\magnitude_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.magnitude_tb -s magnitude_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" magnitude_test -runall > result.txt
findstr /C:"Arrow" /C:"Furthest" /C:"PASS" /C:"FAIL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
