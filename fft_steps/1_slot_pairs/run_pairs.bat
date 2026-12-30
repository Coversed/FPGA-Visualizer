@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
call "%VIVADO%\xvhdl.bat" fft_pairs.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.fft_pairs -s pairs > build.txt || goto failed
call "%VIVADO%\xsim.bat" pairs -runall > result.txt
findstr /C:"half = " result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
