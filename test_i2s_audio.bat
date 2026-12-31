@echo off
cd /d "%~dp0"
set VIVADO=C:\Xilinx\Vivado\2018.3\bin
if not exist quick_sim mkdir quick_sim
cd quick_sim
call "%VIVADO%\xvhdl.bat" ..\rtl\i2s_audio.vhd ..\tb\fft_vectors_pkg.vhd ..\tb\i2s_audio_tb.vhd > build.txt || goto failed
call "%VIVADO%\xelab.bat" work.i2s_audio_tb -s i2s_audio_test > build.txt || goto failed
call "%VIVADO%\xsim.bat" i2s_audio_test -runall > result.txt
findstr /C:"Sample " /C:"Time " /C:"PASS" /C:"FAIL" /C:"ERROR" /C:"FATAL" result.txt
pause
exit /b
:failed
findstr /I "error" build.txt
pause
