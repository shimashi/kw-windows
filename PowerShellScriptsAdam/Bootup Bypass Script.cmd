@echo off
REM There should be a shortcut to this file located in C:\Users\User\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup
REM This script must be saved in UTF-8 mode, not "UTF-8 wth BOM"
REM When you save the file in notepad, make sure the "Encoding" option at the bottom of the "Save As" menu has UTF-8 selected
REM Otherwise it will display every single line in the terminal which will not look good.


Echo BEGIN THE BOOTUP BYPASS SCRIPT
Echo.


Echo Check to see if the C:\KindworksScripts folder exists, and if not, create it
Echo.
if not exist "C:\KindworksScripts" (
    mkdir "C:\KindworksScripts"
)


Echo Check to see if the PowerShellScriptsAdam folder exists on the Desktop, and if so, move all files over to C:\KindworksScripts
Echo.
set "DesktopFolder=%USERPROFILE%\Desktop\PowerShellScriptsAdam"
if exist "%DesktopFolder%" (
    copy "%DesktopFolder%\*" "C:\KindworksScripts" >nul 2>&1
)

REM Pop up the KindworksScripts window to the user, if necessary
REM explorer "C:\KindworksScripts"

endlocal


Echo Allow unsigned powershell scripts to be run
Echo.
Echo The upcoming command temporarily changes the execution policy to "bypass" for the "C:\KindWorksScripts\Initialize Script.ps1" file to run this unsigned PowerShell script
Echo.
Echo The upcoming command also runs the PowerShell script "C:\KindWorksScripts\Initialize Script.ps1" to configure first-time-use settings
Echo. 


powershell -Command "Start-Process PowerShell -ArgumentList '-ExecutionPolicy','Bypass','-File','\"C:\KindWorksScripts\Initialize Script.ps1"' -Verb RunAs"




powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -Wait -ArgumentList '-NoProfile','-NoExit','-ExecutionPolicy','Bypass','-File','\"C:\KindWorksScripts\Initialize Script.ps1\"'"




@echo off
REM Erase the original downloaded GitHub files off the desktop if they exist

set "GithubfolderPath=C:\Users\User\Desktop\PowerShellScriptsAdam"
set "GithubfilePath=C:\Users\User\Desktop\InstallScripts.zip"

REM Remove folder if it exists
if exist "%GithubfolderPath%" (
    echo.
    echo Deleting the PowerShellScriptsAdam folder off the Desktop
    rd /s /q "%GithubfolderPath%"
)

REM Remove file if it exists
if exist "%GithubfilePath%" (
    echo.
    echo Deleting the InstallScripts.zip file off the Desktop
    del /f /q "%GithubfilePath%"
)

REM close all open File Explorer windows and reset the Desktop
@echo off
Echo Closing all File Explorer windows and refreshing the desktop and taskbar
Echo.

taskkill /f /im explorer.exe >nul 2>&1 & start "" explorer.exe

@echo off
Echo The Bootup Bypass Script is complete
Echo.
Echo Press any key to close the window

@echo off
pause >nul