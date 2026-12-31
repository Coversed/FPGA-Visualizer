@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\twiddle_pkg.vhd ..\rtl\fft.vhd ..\tb\fft_vectors_pkg.vhd ..\tb\fft_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.fft_tb -s fft_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" fft_test -runall > result.txt
findstr /C:"wrong bins" /C:"PASS" /C:"FAIL" /C:"did not finish" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
