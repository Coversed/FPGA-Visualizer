@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
call "%VIVADO%\xvhdl.bat" fft8.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.fft8 -s fft8 > build.txt || goto failed
call "%VIVADO%\xsim.bat" fft8 -runall > result.txt
findstr /C:"wiggles" /C:"Clock ticks" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
