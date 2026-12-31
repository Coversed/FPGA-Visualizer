@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\bar_motion.vhd ..\tb\music_heights_pkg.vhd ..\tb\display_vectors_pkg.vhd ..\tb\bar_motion_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.bar_motion_tb -s bar_motion_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" bar_motion_test -runall > result.txt
findstr /C:"Picture" /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
