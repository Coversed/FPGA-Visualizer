@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
call "%VIVADO%\xvhdl.bat" butterfly.vhd butterfly_test.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.butterfly_test -s butterfly > build.txt || goto failed
call "%VIVADO%\xsim.bat" butterfly -runall > result.txt
findstr /C:"Test " /C:"PASS" /C:"FAIL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
