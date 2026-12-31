@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist chip_build mkdir chip_build
cd chip_build
echo Building for the real chip. This can take 5 to 15 minutes...
call "%VIVADO%\vivado.bat" -mode batch -nojournal -nolog -source ..\board\build.tcl > build.txt
findstr /B /C:"RESULT" /C:"ERROR" build.txt
pause
