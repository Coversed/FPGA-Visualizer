@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\sample_buffer.vhd ..\tb\fft_vectors_pkg.vhd ..\tb\sample_buffer_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.sample_buffer_tb -s sample_buffer_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" sample_buffer_test -runall > result.txt
findstr /C:"Tray" /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
