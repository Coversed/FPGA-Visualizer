@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\bar_edges_pkg.vhd ..\rtl\bar_groups.vhd ..\tb\fft_vectors_pkg.vhd ..\tb\bar_groups_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.bar_groups_tb -s bar_groups_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" bar_groups_test -runall > result.txt
findstr /C:"Bar " /C:"PASS" /C:"FAIL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
