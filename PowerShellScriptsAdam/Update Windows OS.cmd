REM Windows OS Update Script
REM The purpose of this script is to update the Windows operating system to the most recent version.
REM Since this script requires a reboot, the computer will reboot when done. 
REM The user is given the option to exit at the beginning, if the user does not want to reboot.

@echo off
setlocal

REM Displays prompt on the screen and halt execution until user types a response and presses Enter.
echo.
echo NOTICE - This script will automatically REBOOT your computer when it's done running.
echo.
set /p "choice=Enter "y" if rebooting is okay and you want to proceed.  Enter any other key to cancel:  "

REM Compare user input case-insensitively, so "choice" matches both Y and y, and yes, YES, or Yes
REM Any other input (including pressing Enter with a blank line) prints The script was halted. and exits the batch file via exit /b 1.

if /i "%choice%"=="Y" goto :proceed
if /i "%choice%"=="yes" goto :proceed

echo.
echo User chose not to proceed.  The script was halted.
exit /b 1

:proceed
echo.
echo User chose to proceed with the Windows update script...program is continuing on

REM modify the excution policy to allow PowerShell scripts running with admin priviledges, and then run the .ps1 script
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ^
"Start-Process PowerShell.exe -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File ""C:\KindWorksScripts\Update Windows OS.ps1""'"

echo The Update Windows OS.ps1 script is done
pause
