
## The Initialize Script configures several settings to prepare your computer for the installation of several applications
## Once this is done running, you can run the UpdateApps.ps1 script which will only update several apps.
## You have to run this script in an administrative shell.  The bootup_bypass_script.cmd script takes care of that for the user.
## Ideally, you would only need to run this script once.

clear

Write-Host -F White "`n Centering the window on the screen..."

##  Center the powershell window in the middle of the screen.
##  This is necessary so the PowerShell window will fit 
Add-Type -AssemblyName System.Windows.Forms
$screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$width = 1000
$height = 600
$left = ($screen.Width - $width) / 2
$top = ($screen.Height - $height) / 2

$hwnd = Get-Process -Id $PID | ForEach-Object { $_.MainWindowHandle }
$null = Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll")]
    public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
}
"@
[Win32]::MoveWindow($hwnd, $left, $top, $width, $height, $true)

clear



Write-host -f Yellow "`n Starting the Initialization Script"

##  Remove all restrictions on script execution.  This only applies to the current PowerShell session, and script running permissions will go back to normal after the script finished.
##  Also suppresses confirmation prompts so the user doesn't have to click "yes to all" every time this script is run.

## If you are testing out this script on its own, on a computer that is relatively new, you may have to run the below command in order to get this script to actually run.
Set-ExecutionPolicy Bypass -Scope Process -Force;




## Check to see if Chocolatey is installed, and if not, install it

Write-host -f White "`n Checking to see if Chocolately is already installed on this computer"
if (Test-Path "C:\ProgramData\chocolatey\bin\choco.exe") 
{
    Write-Host -f Green "`n Chocolatey is already installed on this computer.  Proceeding with the rest of the script."
} 
else 
{
    Write-Host -f cyan "`n Chocolately is not already installed.  Installing it now"
    write-host -f cyan "`n Running commands needed to prepare to use Chocolatey"
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
}






## Check to see if OneDrive is uninstalled.  If it is installed, then run the command to remove it.

Write-host -f White "`n Check to see if Microsoft OneDrive is installed, and if it is, remove it."
If (Get-AppxPackage -Name "*OneDrive*")
{
    Write-Host -f Green "`n OneDrive does not need to be removed... proceeding with script"
}

else
{
    ## This will run if OneDrive is already installed.  It will remove OneDrive.

    Write-Host -f cyan "`n OneDrive is present and needs to be uninstalled."
    C:\Windows\System32\OneDriveSetup.exe /uninstall
    Write-Host -f Green "`n OneDrive has been sucessfully removed."
}



## Set the Time Zone to the East Coast of the United States, and enable auto Davlight Saving Time option

Write-host -f White "`n Check to see if the time zone is set to Eastern Time (US & Canada)."
if ((Get-TimeZone).DisplayName -like "*Eastern Time (US & Canada)" ) 
    {
        Write-Host -f Green "`n The time zone is already set to the Eastern Time (US & Canada).  Proceeding with script"
    } 
else
    {
    Write-Host -f cyan "`n This computer is not set the Eastern time zone.  Adjusting the time zone to be (UTC-05:00) Eastern Time (US & Canada)."
    ##start ms-settings:dateandtime
    Set-TimeZone -Id "Eastern Standard Time" -PassThru
    Write-Host -F White "`n Checking to see if the time zone adjustment worked, and automatically enable Daylight Saving Time."
    
    $tz = Get-TimeZone
    $regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation'
    $dstDisabled = (Get-ItemProperty -Path $regPath -Name 'DynamicDaylightTimeDisabled' -ErrorAction SilentlyContinue).DynamicDaylightTimeDisabled
    if (-not $tz.SupportsDaylightSavingTime -or $dstDisabled -eq 1) 
        {
            Set-TimeZone -Id "Eastern Standard Time" -PassThru
            Write-Host -F Cyan "`n Daylight Saving Time adjustment is now enabled."
        }
    else 
        {
            Write-Host -F White "`n Daylight Saving Time is already supported and enabled."
        }
    } # end initial else statement
# Print out the time zone information again
Write-Host -F Green "`n Here is the current time zone information: `n"
Get-TimeZone

## Place a shortcut to the script to install and update apps on the current user's Desktop
## This way, whenever a user wants to update all applications, they just need to run the script

Write-host -f White "`n Checking to see if the C:\KindWorksScripts folder already exists"
if (Test-Path "C:\KindWorksScripts") 
{
    Write-Host -f Green "`n The folder C:\KindWorksScripts already exists on this computer.  Proceeding with the rest of the script."
} 
else 
{
    Write-Host -f Cyan "`n The folder C:\KindWorksScripts does not exist on this computer.  Creating it now."
    mkdir C:\KindWorksScripts
}


Write-host -f White "`n Check to see if a shortcut to the Update Apps CMD script exists."
if (Test-Path "C:\Users\$env:USERNAME\Desktop\Update Apps.cmd.lnk") 
{
    Write-Host -f Green "`n A shortcut to the Update Apps CMD script already exists on the Desktop.  Proceeding with script"
} 
else 
{
    Write-Host -f cyan "`n A shortcut to the Update Apps CMD script does not exist on the Desktop.  Creating a shortcut now"

    #define the path to the update script
    $targetPath = "C:\KindWorksScripts\Update Apps.cmd"

    ## Create a .lnk shortcut on the Desktop 
    $shortcutPath = "C:\Users\$env:USERNAME\Desktop\Update Apps.cmd.lnk"
    
    # Point the shortcut link to the update script.
    $WshShell = New-Object -ComObject WScript.Shell
    $shortcut = $WshShell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $targetPath
    
    # Now we have to define the properties of the shortcut itself
    
    # Set the working directory of the shortcut to the bypass script's folder.
    $shortcut.WorkingDirectory = Split-Path $targetPath
    
    #Use a normal window style (you can change this if needed).
    $shortcut.WindowStyle = 1
    $shortcut.Save()
}


## Define an array of the applications you want to install

$applications=@("firefox","libreoffice-fresh", "zoom")


## Go through each application and install it with Chocolatey

foreach ($application in $applications) {
    Write-host -f Yellow "`n`n$application `n"
    Write-host -f White "`n Checking to make sure you're on the latest version of $application by checking for an upgrade `n"
    choco upgrade $application -y
    Write-host -f Green "`n $application upgrade completed"
}


## Check to see if Novabench is already installed by checking for the file "C:\Program Files\Novabench\Novabench.exe"

Write-host -f Yellow "`n Novabench `n"

Write-host -f White "`n Checking to make sure you're on the latest version of Novabench by checking for an upgrade `n"

if (Test-Path "C:\Program Files\Novabench\Novabench.exe") 
{
    Write-Host -f Green "`n Novabench has already been installed. `n"
} 

else 
{
    ## The computer does not have Novabench.  Download and install Novabench
    
    Write-Host -f cyan "`n Novabench has not been installed.  Installing it now"
    
    ##Download Novabench

    Write-Host -f White "`n Downloading Novabench from the Novabench CDN, this may take awhile."
    
    Write-Host -F White "`n You will see multiple progress indicators. `n"
    
    Write-Host -f White "`n Then you'll have to wait until Novabench installs`n"

    ## Set the URL for downloading Novabench
    $uri     = 'https://cdn.novabench.com/novabench.msi'

    ## Set the temporary file location for the Novabench executable
    $outFile = 'C:\novabench.msi'

    # -f fails on HTTP errors, -L follows CDN redirects, -# shows a compact progress bar
    & curl.exe -fL -# -o $outFile $uri
    if ($LASTEXITCODE -ne 0) 
    {
        throw "curl.exe failed with exit code $LASTEXITCODE"
        Write-Host -F Magenta "`n Novabench did not download properly using a curl command "
    }

    Write-Host -ForegroundColor Cyan "`n Download of NovaBench is complete. Begin installation of NovaBench.`n"

    ## Install NovaBench silently

    ## /i installs, /qn supresses the UI, Start-Process -PassThru returns the process object immediately without waiting.
    $installer = Start-Process -FilePath "msiexec.exe" -ArgumentList "/i", "C:\novabench.msi", "/qn" -PassThru
    
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $spinner = @('|', '/', '-', '\')
    $i = 0

    while (-not $installer.HasExited) 
    {
        $spin = $spinner[$i % $spinner.Length]
        $elapsed = $stopwatch.Elapsed.ToString('mm\:ss')
        Write-Host -NoNewline "`r $spin Installing Novabench... Elapsed: $elapsed   "
        $i++
        Start-Sleep -Milliseconds 200
    }

    $stopwatch.Stop()
    Write-Host "`r                                              `r" -NoNewline

    
    Write-Host -F Green "`n Novabench installer exit code is " -NoNewline
    Write-Host -F Cyan $installer.ExitCode
    
    if ($installer.ExitCode -eq 0) 
    {
        Write-Host -f Green "`n Installation of Novabench is complete. `n"
        
        Write-Host -f Cyan "`n NovaBench installed; a reboot is required if exit code is 3010 `n"
        Write-Host -f Green "`n NovaBench installer initiated a reboot if exit code is 1641 `n"
        Read-Host "`n Temporary code check - Press Enter to Continue to see if this reboots or not."
    } 
    else 
    {
        Write-Host -f magenta "`n Installation of NovaBenach failed and exited with code $($installer.ExitCode)."
        
    }
} ## End else statement where we download and install Novabench

# Place a shortcut on the Desktop to the Edit Power Plan Settings tab of Control Panel

Write-Host -F White "`n Creating a shortcut on the Desktop labeled Edit Power Plan.lnk to enable power plan setting changes"

# Get the current user's Desktop path
$DesktopPath = [Environment]::GetFolderPath('Desktop')
$ShortcutPath = Join-Path $DesktopPath "Edit Power Plan.lnk"

# Create the WScript.Shell COM object to build the shortcut
$WScriptShell = New-Object -ComObject WScript.Shell
$Shortcut = $WScriptShell.CreateShortcut($ShortcutPath)

# Configure the shortcut properties to target the Edit Plan Settings page
$Shortcut.TargetPath = "control.exe"
$Shortcut.Arguments = "/name Microsoft.PowerOptions /page pagePlanSettings"
$Shortcut.Description = "Open Edit Plan Settings Control Panel"
$Shortcut.IconLocation = "powercpl.dll,0"

# Save the shortcut file to the desktop
$Shortcut.Save()

# Turn off the display after 10 minutes if the computer is on battery
powercfg.exe /change monitor-timeout-dc 10

Write-Host -F Green "`n Computer has been configured to turn off the monitor after 10 minutes if on battery power."

# Turn off display after 25 minutes if the computer plugged in
powercfg.exe /change monitor-timeout-ac 25

Write-Host -F Green "`n Computer has been configured to turn off the monitor after 25 minutes if plugged in."

Write-Host -F White "`n Optionally, You can manually edit the Power Plan using the shortcut on the Desktop labeled Edit Power Plan.lnk `n"

## Now change the file view settings to show file extensions
try {
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "HideFileExt" -Value 0
    Write-Host -F Green "`n File extensions are now visible in Windows File Explorer."
} catch {
    Write-Host -F Magenta "`n Failed to make file extensions visible in Windows File Explorer: $($_.Exception.Message)"
}


## Now change the file view settings to show hidden files
try {
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name Hidden -Value 1
    Write-Host -F Green "`n Hidden files are now visible in Windows File Explorer."
} catch {
    Write-Host -F Magenta "`n Failed to make hidden files visible in Windows File Explorer: $($_.Exception.Message)"
}

## We will force a restart of file explorer later, in the Bootup Bypass script, to see the last few settings take affect.  This is becasue we want to avoid starting Explorer.exe in admin mode.

Write-Host -f white "`n`n Checking to see if LibreOffice is installed."

## Adjust default file saving formats in LibreOffice
## Only run the next portion of code if LibreOffice has already been installed
if (Test-Path "C:\Program Files\LibreOffice\program\soffice.exe") 
{
    Write-Host -f white "`n LibreOffice is installed.`n"
    # Ask the user if they want to make these changes now, or skip configuring LibreOffice default file format configurations for now
    $LibreOfficeChangeNow = Read-Host "Do you want to launch LibreOffice now and adjust default file saving formats? (y/n)"
    
    if ($LibreOfficeChangeNow -eq "y")
    {
        Write-Host -F green "`n Launching LibreOffice to adjust deafult file saving formats"
        Start-Process "C:\Program Files\LibreOffice\program\soffice.exe"
        Write-Host -f cyan "`n`
     Go to Tools-> Options-> Load/Save-> General-> Default File Formats and ODF Settings `n`
     Change Document type to Text documents (writer) and change Always save as to Word 2010 *.docx `n`
     Change Document type to Spreadsheets (Calc) and change Always save as to *.xlsx `n`
     Change Document type to Presentations (Impress) and change Always save as to *.pptx `n`
     Click OK and close LibreOffice"

        Read-Host "`n Press Enter to continue"
    } 
    else
    {
        Write-Host -F white "`n User chose not to proceed with LibreOffice configuration."
    }
} 
else 
{
    Write-Host -f magenta "`n LibreOffice is not installed on this device."
}

## Dell SupportAssist Installation ##
## If the computer is a Dell, attempt to download the Dell SupportAssist application and install it.  Dell SupportAssist does the following:
## Updates Dell Security Advisories
## Updates OS recovery plugins
## Updates the memory card reader drivers
## Other data protection driver updates

Write-Host -f White "`n`n Moving on to Dell Support Assist application checking..."

$InstallerUrl = "https://downloads.dell.com/serviceability/catalog/SupportAssistBusinessInstaller.exe"
$WorkDir = "C:\Temp\DellSupportAssist"

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# 1. Confirm Administrator privileges
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "This script must be run from an elevated (Administrator) PowerShell session."
    Write-Host -F Magenta "`n The script thinks it is not running in an elevated priviledge manner, that is unusual"
}

# 2. Check hardware manufacturer
$computerSystem = Get-CimInstance -ClassName Win32_ComputerSystem
$global:manufacturer   = $computerSystem.Manufacturer.Trim()
Write-Host -F Green "`n The detected Manufacturer of this computer is: " -NoNewline
Write-Host -F Cyan "$manufacturer"

## Define global variable
$global:SupportAssistisInstalled = $False


## Check to see if the manufacturer of the computer is Dell
if ($manufacturer -notmatch "(?i)^Dell") 
{
    Write-Host -F Magenta "`n This computer is not manufactured by Dell. Skipping the Dell SupportAssist installation."
    [bool]$SkipDellSupportAssist = $true
}


## The computer is Dell, so check to see if Dell Support Assisst is already installed

else 
{
    # Check if Dell SupportAssist is already installed
    $dellpaths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )

    $global:SupportAssistisInstalled = [bool](
        Get-ItemProperty -Path $dellpaths -ErrorAction SilentlyContinue |
            Where-Object {
                $_.PSObject.Properties['DisplayName'] -and
                $_.DisplayName -like '*SupportAssist*'
            }
    )

    ## These two lines are just for error checking purposes, can delete later
    Write-Host -F Green "`n The value of SupportAssistisInstalled is " -NoNewline
    Write-Host -F Cyan $global:SupportAssistisInstalled
}


if ($global:SupportAssistisInstalled -eq $true)
{
    Write-Host -F White "`n Dell Support Assist is already installed on this computer `n"
}

## The below code will only be run if the computer manufacturer is determined to be Dell, and SupportAssist is not present
elseif (($global:manufacturer -like "Dell*") -and (-not $global:SupportAssistisInstalled))
    {

        Write-Host -F White "`n Since this is a Dell computer, proceeding with the Dell SupportAssist application download and installation"

        ## Prepare working directory and paths
        if (-not (Test-Path -Path $WorkDir)) 
        {
            New-Item -Path $WorkDir -ItemType Directory -Force | Out-Null
        }

        $installerPath = Join-Path -Path $WorkDir -ChildPath "SupportAssistInstaller.exe"
        $logPath       = Join-Path -Path $WorkDir -ChildPath "SupportAssist_Install.log"

        ## Enforce TLS 1.2+ for modern HTTPS endpoints
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls13

        ## Download installer reliably
        Write-Host -F White "`n Dell SupportAssist app will now be downloaded.  It is about 350MB in size.  This may take awhile."
        Write-Host -F White "`n Downloading Dell SupportAssist installer from $InstallerUrl..."
        Invoke-WebRequest -Uri $InstallerUrl -OutFile $installerPath -UseBasicParsing


        ## Test to see if the Dell SupportAssist application failed to download properly
        if (-not (Test-Path -Path $installerPath) -or ((Get-Item $installerPath).Length -eq 0)) 
        {
            Write-Error "Dell SupportAssist Download failed or produced an empty file at $installerPath."
            Write-Host -R Magenta "`n The Dell SupportAssist application failed to download, or downloaded an empty file"
        }

        ## Run this code only if the SupportAssistant downloaded sucessfully
        else
        {
            ## Execute silent installation and wait for completion
            ## Dell installers commonly accept /S (or /s) for silent execution; log output is captured for troubleshooting.
            $installArgs = "/S"
            Write-Host -F White "`n Starting silent installation of Dell SupportAssist app (Log: $logPath)..."

            $process = Start-Process -FilePath $installerPath -ArgumentList $installArgs -Wait -PassThru -NoNewWindow
            $exitCode = $process.ExitCode

            switch ($exitCode) 
            {
                0 {
                    Write-Host -F Green "`n Dell SupportAssist app installed successfully.  Next step is checking for Intel graphics drivers. "
                  }
                
                3010 {
                        Write-Warning "Dell SupportAssist installed successfully, but a system reboot is required (Exit Code 3010)."
                     }

                default {
                            Write-Error "Dell SupportAssist installation exited with code $exitCode. Check $logPath or Dell installer logs for details."
                            
                        }
            } ## End the switch statement

        ## Now we have to run supportassist and run a system scan and check for new Dell drivers

        Set-StrictMode -Version Latest
        $ErrorActionPreference = "Stop"

        $workDir   = "C:\Temp\SupportAssistScan"
        $saExePath = "C:\Program Files\Dell\SupportAssistAgent\bin\SupportAssist.exe"

        # 1. Verify Dell manufacturer
        $manufacturer = (Get-CimInstance -ClassName Win32_ComputerSystem).Manufacturer.Trim()
        Write-Output "Detected Manufacturer: $manufacturer"

        if ($manufacturer -notmatch "(?i)^Dell") {
            Write-Output "Not a Dell workstation. Exiting without action."
        }

        # 2. Verify SupportAssist CLI exists
        if (-not (Test-Path -Path $saExePath)) {
            Write-Warning "SupportAssist.exe not found at '$saExePath'."
        }

        if (-not (Test-Path -Path $workDir)) {
            New-Item -Path $workDir -ItemType Directory -Force | Out-Null
        }

        # 3. Run scan and write XML output to $workDir
        Write-Output "Running SupportAssist driver/update scan..."
        $scanProc = Start-Process -FilePath $saExePath `
            -ArgumentList "--driverscan --resultpath `"$workDir`"" `
            -Wait -PassThru -NoNewWindow

        if ($scanProc.ExitCode -ne 0) {
            Write-Error "SupportAssist scan exited with code $($scanProc.ExitCode)."
            ## do we need this final line??
            ## exit $scanProc.ExitCode
        }

        # 4. Inspect scan result XML to see if updates were discovered
        $latestReport = Get-ChildItem -Path $workDir -Filter "*DriverScanResult*.xml" -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 1

        $updatesFound = $false
        if ($latestReport) 
        {
            [xml]$scanXml = Get-Content -Path $latestReport.FullName
            # Inspect XML content/nodes for available updates; fallback to text check if schema varies
            $rawXml = Get-Content -Path $latestReport.FullName -Raw
            if ($scanXml.SelectNodes("//Update").Count -gt 0 -or $rawXml -match "<Update\b") {
                $updatesFound = $true
            }
        }

        else 
        {
            Write-Warning "No Dell Supportassist scan result XML found in '$workDir'. Proceeding to check/apply updates."
            $updatesFound = $true
        }


        if (-not $updatesFound) {
            Write-Output "Dell SupportAssist Scan completed: no software updates discovered. Nothing to install."
        }

        
        # 5. Install discovered updates (SupportAssist CLI does not expose a dedicated no-reboot flag)
        Write-Host -F Green "`n Dell SupportAssist software updates detected. Starting SupportAssist update installation..."
        $installProc = Start-Process -FilePath $saExePath `
            -ArgumentList "--driverupdate --resultpath `"$workDir`"" `
            -Wait -PassThru -NoNewWindow

        Write-Host -F Green "`n SupportAssist update process finished with exit code: $($installProc.ExitCode)."
        ## exit $installProc.ExitCode

        ## Delete the SupportAssistBusinessInstaller.exe temporary exe file that was downloaded to install Dell SupportAssist
        Write-Host -F White "'n Deleting SupportAssistBusinessInstaller.exe in C:\Temp\DellSupportAssist "
        Remove-Item -Path "C:\Temp\DellSupportAssist" -Recurse -Force
        Write-Host -F Green "'n All files in C:\Temp\DellSupportAssist have been sucessfully deleted"
        
        ## Done with Dell SupportAssist software installation and updates

    }## End else statement - run this code only if the SupportAssist downloaded sucessfully

} ## End Else statement  - the above code in the else statement will only run if the manufacturer is Dell


## Intel Graphics Driver Installation ##
## If the computer is a specific make of Dell, attempt to download the Intel graphics drivers and install them


Write-host -F White "`n Moving on to checking for Intel graphics drivers.  First we need to check the make and model of the CPU"

$ComputerInfo = Get-CimInstance -ClassName Win32_ComputerSystem
$Make  = $ComputerInfo.Manufacturer
$Model = $ComputerInfo.Model

Write-Host -F White "`n     The make of the laptop is " -NoNewline
Write-Host -F Green "$Make"
Write-Host -F White "`n     The model is " -NoNewline
Write-Host -F Green "$Model"

## Determine what generation of Intel processor you have

$CpuName = (Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1).Name

if ($CpuName -match '\bi[3579]-(\d{2})\d{3}') {
    $IntelGen = [int]$matches[1]
}
elseif ($CpuName -match '\bi[3579]-(\d{1})\d{3}') {
    $IntelGen = [int]$matches[1]
}
else {
    $IntelGen = $null
    Write-Host -F Magenta "`n Your computer may be using a newer Intel Core or Core Ultra naming scheme, a Celeron/Pentium/Xeon chip, or a non-Intel processor.  Skip downloading Intel GPU drivers"
}

Write-Host -F White "`n     The CPU name is " -NoNewline
Write-Host -F Green "$CpuName"
Write-Host -F White "`n     The Intel CPU generation is " -NoNewline
Write-Host -F Green "$IntelGen"

Write-host -F White "`n Check if the graphics processor - the GPU - maps to one of Intel's processor graphics families"

$IntelGraphicsFamily = (Get-CimInstance -ClassName Win32_VideoController |
    Where-Object { $_.AdapterCompatibility -like '*Intel*' -or $_.Name -like '*Intel*' } |
    Select-Object -ExpandProperty Name -First 1)

if ($IntelGraphicsFamily)
{
    Write-host -F White "`n     This computer uses the " -NoNewline
    Write-Host -F Green  $IntelGraphicsFamily -NoNewline
    Write-host -F White " family of graphics processors `n"
}

else
{
    Write-Host -F Magenta "`n This computer does not use a GPU that is part of the Intel graphics processor family `n"
}

## If the computer meets the multiple criteria for downloading specific Intel Graphics drivers, then download the drivers and install them

## This is the old IF statement in case the one Gemini suggested on Dec 12th screws up
##if ($Make -eq 'Dell Inc.' -and $Model -eq 'Latitude 5590' -and $IntelGraphicsFamily -eq 'Intel(R) UHD Graphics 620' -and $IntelGen -ge 7 -and $IntelGen -le 10)  

## This is the new IF statement to identify if a computer can download the latest Intel graphics drivers
## The goal here is to simply identify any Dell machine with a 7thâ€“10th Gen Intel processor running Intel integrated graphics supported by 31.0.101.2145
## Checking $Make, $IntelGen, and an Intel graphics prefix avoids havling to list all Dell models, because Win32_VideoController.Name strings vary

## Check to see if Intel graphics drivers are already installed

# Check if Intel graphics driver / installer software is installed
$intelPaths = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)

$hasIntelUninstallEntry = [bool](
    Get-ItemProperty -Path $intelPaths -ErrorAction SilentlyContinue |
        Where-Object {
            $_.PSObject.Properties['DisplayName'] -and
            $_.DisplayName -like '*Intel*Graphics*'
        }
)

$hasIntelGraphicsDevice = [bool](
    Get-PnpDevice -ErrorAction SilentlyContinue |
        Where-Object {
            ($_.PSObject.Properties['Class'] -and $_.Class -in @('Display', 'SoftwareComponent')) -and
            ($_.PSObject.Properties['Manufacturer'] -and $_.Manufacturer -like '*Intel*') -and
            ($_.PSObject.Properties['FriendlyName'] -and $_.FriendlyName -like '*Graphics*')
        }
)

## Set this variable to true if it is likely Intel graphics drivers are already installed
$IntelGraphicsDriverInstalled = $hasIntelUninstallEntry -or $hasIntelGraphicsDevice

## These statements are needed for error checking, and can be safely deleted
## Write-Host -F Green "`n The value of IntelGraphicsDriverInstalled is " -NoNewline
## Write-Host -F Cyan $IntelGraphicsDriverInstalled

if ($IntelGraphicsDriverInstalled -eq $True)
{
    Write-Host -F White "`n Intel graphics drivers are already installed on this computer"
}


elseif (
    $Make -eq 'Dell Inc.' -and
    $IntelGraphicsFamily -like 'Intel*' -and
    $IntelGraphicsFamily -notlike '*Arc*' -and
    $IntelGen -ge 7 -and
    $IntelGen -le 10
)
{
    Write-Host -F White "`n Criteria matches - begin download and install of Intel graphics drivers"
    $DownloadDir = 'C:\Temp\IntelDriver'
    New-Item -Path $DownloadDir -ItemType Directory -Force | Out-Null
    
    ## Note, this is the very specific Intel graphics drivers URL as of 11/28/2026 for the Dell Latitude 5590 running the Intel(R) UHD Graphics 620 family of graphics processors 
    $Url = 'https://downloadmirror.intel.com/929187/gfx_win_101.2145.exe'
    $OutFile = Join-Path -Path $DownloadDir -ChildPath 'gfx_win_101.2145.exe'

    Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing

    Write-Host -F White "`n Begin installation of Intel graphics driver app"

    Start-Process -FilePath $OutFile -Wait

    Write-Host -F White "`n Intel graphics driver app installation completed"
}

## These are just extra debug statements for Intel Graphics driver checking
##else {
##    Write-host -F Magenta "`n Conditions for automatically downloading the Intel graphics driver were not met so we are skipping it."
##    Write-host -F Magenta "`n Make='$Make', Model='$Model', IntelGraphicsFamily='$IntelGraphicsFamily'"
##}

Write-Host -F White "`n Check to see if you have an NVIDIA MX130 GPU.  If so, download the latest driver and install it"

## Check for NVIDIA graphics drivers

## Queriy Win32_VideoController using Get-CimInstance for a display adapter matching GeForce MX130.  This is for some Dell Latitude laptops in Nov 2026
$gpu = Get-CimInstance -ClassName Win32_VideoController | Where-Object { $_.Name -like '*GeForce MX130*' } | Select-Object -First 1;
 if ($gpu) 
 {
  
  ## Windows reports NVIDIA driver versions in XX.XX.15.8278 format (where the last five digits stripped of dots map to 582.78).
  ## Converting that parsed string to [version] lets PowerShell compare it accurately against [version]'582.78' instead of doing a string comparison.

  $ver = [version](($gpu.DriverVersion -replace '\.', '').Substring(($gpu.DriverVersion -replace '\.', '').Length - 5).Insert(3, '.'));
   if ($ver -lt [version]'582.78') 
   { 
    Write-Host -F White "`n This laptop needs to download the latest NVIDIA graphics drivers, which as of Nov 2026 is version 582.78"
    $out = "$env:TEMP\582.78-notebook-win10-win11-64bit-international-dch-whql.exe"; 
    
    ## Download and run: If the MX130 GPU is present and its driver version is less than 582.78, Start-BitsTransfer downloads the installer to %TEMP% and Start-Process -Wait launches it and waits for the installer process to finish.
    Write-Host -F White "`n Start downloading NVIDIA graphics drivers"
    Start-BitsTransfer -Source "https://us.download.nvidia.com/Windows/582.78/582.78-notebook-win10-win11-64bit-international-dch-whql.exe" -Destination $out; 
    
    ## -ArgumentList -s is for an unattended install, with noreboot.  If you don't want reboot, then delete the -noreboot argument
    Write-Host -F White "`n Start installing the NVIDIA graphics drivers.  You will need to reboot the computer then scripts are complete for this to kick in"
    Start-Process -FilePath $out -Wait -ArgumentList "-s -noreboot"
   }
  } 
else
{
    Write-Host -F Magenta "`n It appears as though this computer does not have an Nvidia graphics processor.  Skipping Nvidia GPU driver app download. `n"
}

## Create folders on the Desktop with shortcuts to specific applications.  The folder names organize the shortcuts by application category



## Create shortcuts for all apps in the INTERNET category

Write-host -f White "`n Create shortcuts to the apps installed in a folder called INTERNET"

$WshShell = New-Object -ComObject WScript.Shell

# Hard code the shortcut folder
$ShortcutFolder = "C:\Users\User\Desktop\INTERNET"

# Create the INTERNET folder if it does not already exist
if (-not (Test-Path $ShortcutFolder))
{
    Write-host -f green "`n INTERNET folder not found.  Creating it now"
    New-Item -Path $ShortcutFolder -ItemType Directory | Out-Null 
}
else
{
    Write-host -f green "`n INTERNET folder already exists on the Desktop"
}

# Shortcut: Firefox
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\Firefox.lnk")
$Shortcut.TargetPath = "C:\Program Files\Mozilla Firefox\firefox.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\Mozilla Firefox"
$Shortcut.IconLocation = ",0"
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: Microsoft Edge
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\Microsoft Edge.lnk")
$Shortcut.TargetPath = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
$Shortcut.WorkingDirectory = "C:\Program Files (x86)\Microsoft\Edge\Application"
$Shortcut.IconLocation = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe,0"
$Shortcut.Description = "Browse the web"
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: Zoom
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\Zoom.lnk")
$Shortcut.TargetPath = "C:\Program Files\Zoom\bin\Zoom.exe"
$Shortcut.IconLocation = "C:\Program Files\Zoom\bin\Zoom.exe,0"
$Shortcut.Description = "Zoom"
$Shortcut.WindowStyle = 1
$Shortcut.Save()

Write-host -f Yellow "`n Finished creating the INTERNET folder on the Desktop.  Thee foler is located here: $ShortcutFolder"

## Create shortcuts for all apps in the OFFICE category

Write-host -f White "`n Create shortcuts to the apps installed in a folder called OFFICE"

# PowerShell script to recreate shortcuts in 'C:\Users\User\Shortcuts\OFFICE'
$WshShell = New-Object -ComObject WScript.Shell

# Hard code the shortcut folder
$ShortcutFolder = "C:\Users\User\Desktop\OFFICE"
if (-not (Test-Path $ShortcutFolder))
{
    Write-host -f green "`n OFFICE folder not found.  Creating it now"
    New-Item -Path $ShortcutFolder -ItemType Directory | Out-Null
}
else
{
    Write-host -f green "`n OFFICE folder already exists on the Desktop"
}


# Shortcut: LibreOffice Base (Database program like Microsoft Access)
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\LibreOffice Base (Database program like Microsoft Access).lnk")
$Shortcut.TargetPath = "C:\Program Files\LibreOffice\program\sbase.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\LibreOffice\program\"
$Shortcut.IconLocation = ",0"
$Shortcut.Description = "Manage databases, create queries and reports to track and manage your information by using Base."
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: LibreOffice Calc (Spreadsheet program like Microsoft Excel)
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\LibreOffice Calc (Spreadsheet program like Microsoft Excel).lnk")
$Shortcut.TargetPath = "C:\Program Files\LibreOffice\program\scalc.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\LibreOffice\"
$Shortcut.IconLocation = ",0"
$Shortcut.Description = "Perform calculations, analyze information and manage lists in spreadsheets by using Calc."
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: LibreOffice Draw (Graphics program like Microsoft Publisher)
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\LibreOffice Draw (Graphics program like Microsoft Publisher).lnk")
$Shortcut.TargetPath = "C:\Program Files\LibreOffice\program\sdraw.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\LibreOffice\"
$Shortcut.IconLocation = ",0"
$Shortcut.Description = "Create and edit drawings, flow charts, and logos by using Draw."
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: LibreOffice Impress (Presentation program like Microsoft PowerPoint)
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\LibreOffice Impress (Presentation program like Microsoft PowerPoint).lnk")
$Shortcut.TargetPath = "C:\Program Files\LibreOffice\program\simpress.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\LibreOffice\"
$Shortcut.IconLocation = ",0"
$Shortcut.Description = "Create and edit presentations for slideshows, meeting and Web pages by using Impress."
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: LibreOffice Math (Mathematical equation program)
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\LibreOffice Math (Mathematical equation program).lnk")
$Shortcut.TargetPath = "C:\Program Files\LibreOffice\program\smath.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\LibreOffice\program\"
$Shortcut.IconLocation = ",0"
$Shortcut.Description = "Create and edit scientific formulas and equations by using Math."
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: LibreOffice Writer (Document program like Microsoft Word)
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\LibreOffice Writer (Document program like Microsoft Word).lnk")
$Shortcut.TargetPath = "C:\Program Files\LibreOffice\program\swriter.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\LibreOffice\"
$Shortcut.IconLocation = ",0"
$Shortcut.Description = "Create and edit text and images in letters, reports, documents and Web pages by using Writer."
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: LibreOffice
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\LibreOffice.lnk")
$Shortcut.TargetPath = "C:\Program Files\LibreOffice\program\soffice.exe"
$Shortcut.WorkingDirectory = "C:\Program Files\LibreOffice\"
$Shortcut.IconLocation = ",0"
$Shortcut.Description = "LibreOffice, the office productivity suite provided by The Document Foundation. See https://www.documentfoundation.org"
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: Notepad
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\Notepad.lnk")
$Shortcut.TargetPath = "C:\Windows\System32\notepad.exe"
$Shortcut.WorkingDirectory = "%HOMEDRIVE%%HOMEPATH%"
$Shortcut.IconLocation = "%windir%\system32\notepad.exe,0"
$Shortcut.Description = "Creates and edits text files using basic text formatting."
$Shortcut.WindowStyle = 1
$Shortcut.Save()

# Shortcut: Sticky Notes
$Shortcut = $WshShell.CreateShortcut("$ShortcutFolder\Sticky Notes.lnk")
$Shortcut.TargetPath = "explorer.exe"
$Shortcut.Arguments = "shell:AppsFolder\Microsoft.MicrosoftStickyNotes_8wekyb3d8bbwe!App"
$Shortcut.Description = "Sticky Notes"
$Shortcut.WindowStyle = 1
$Shortcut.Save()


Write-host -f Yellow "`n Finished creating shortcuts for the OFFICE folder on the Desktop.  The folder is located here: $ShortcutFolder"

## Let's delete the extra shortcut links off of the Desktop
Write-host -f White "`n Cleaning up icons off the Desktop... `n"
 
# Directories to clean.  We need two directories becasue some links are located in the \Users\Public\Desktop folder becasue that allows all users on a computer to use the application
$desktopPaths = @(
    "$env:USERPROFILE\Desktop",
    "C:\Users\Public\Desktop"
)

# We want to keep the Update Apps and Edit Power Plan shortcuts for users to use in the future to easily update their apps
$keepShortcut = "Update Apps.cmd.lnk"
$keepshortcut2 = "Edit Power Plan.lnk"

foreach ($path in $desktopPaths) 
{

    # Get all .lnk files, including hidden/system
    $lnkFiles = Get-ChildItem -Path $path -Filter *.lnk -Force -ErrorAction SilentlyContinue

    foreach ($file in $lnkFiles) 
    {

        # Skip folders (shouldn't match *.lnk, but extra safety)
        if ($file.PSIsContainer) {
            continue
        }

        # Skip the protected shortcuts
        if ($file.Name -ieq $keepShortcut -or $file.Name -ieq $keepShortcut2) {
            continue
        }

        # Skip the Recycle Bin (it is not a .lnk, but safety check)
        if ($file.Name -match "Recycle Bin") {
            continue
        }

        # Delete the file
        try {
            Remove-Item -Path $file.FullName -Force
            Write-Host "Deleted: $($file.FullName)"
        }

        catch 
        {
            Write-Warning "Could not delete: $($file.FullName) - $_"
        }
        
    } ## End for each loop
}

## Erase the original downloaded GitHub files off the desktop if they exist

$GithubfolderPath = "C:\Users\User\Desktop\PowerShellScriptsAdam"
$GithubfilePath   = "C:\Users\User\Desktop\InstallScripts.zip"


# Remove folder if it exists
if (Test-Path $GithubfolderPath) {
    Write-Host -ForegroundColor White "`n Deleting the PowerShellScriptsAdam folder off the Desktop"
    Remove-Item $GithubfolderPath -Recurse -Force
}

# Remove file if it exists
if (Test-Path $GithubfilePath) {
    Write-Host -ForegroundColor White "`n Deleting the InstallScripts.zip file off the Desktop"
    Remove-Item $GithubfilePath -Force
}

## Delete the Novabench installation file
if (Test-Path C:\novabench.msi)
{
    Write-Host -ForegroundColor White "`n Deleting the Novabench.msi from the C drive"
    Remove-Item C:\novabench.msi -Force
}


# Save a copy of the Windows license key in the C:\KindworksScripts folder
Write-Host -F White "`n Saving a copy of the Windows License key to C:\KindworksScripts\WindowsLicenseKey.txt"
(Get-CimInstance -ClassName SoftwareLicensingService).OA3xOriginalProductKey > C:\KindworksScripts\WindowsLicenseKey.txt
Write-Host -F Green "`n Windows License key successfully saved to C:\KindworksScripts\WindowsLicenseKey.txt `n"

## Give instructions on how to shift folders onto the left side of the Desktop if you want to clean up Desktop icons.
## Apparently these actions cannnot be performed programmatically
Write-Host -F White "`n If you want to re-arrange the remaining Desktop icons, perform the following actions:"
Write-Host -F Cyan "`n `t Step 1: Right click on Desktop-> View -> " -NoNewline
Write-Host -F Green " check " -NoNewline
Write-Host -F Cyan " Auto Arrange icons"
Write-Host -F Cyan "`n `t Step 2: Right click on Desktop-> View -> " -NoNewline
Write-Host -F Magenta " uncheck " -NoNewline
Write-Host -F Cyan " Auto Arrange icons"
Write-Host -F White "`n You should see the Desktop folders moved over to the far left side of the screen`n "


## Let's set the execution policy back to restricted to prevent the user from running unsigned scripts in the future
set-executionpolicy restricted -Scope Process -Force;
Write-Host -F White "`n Setting the Windows Execution Policy back to $(Get-ExecutionPolicy)"

write-host -F Yellow "`n End of the Initialization Script.`n`n"
write-host -F Yellow "`n This window will close and you will see your Desktop refresh to update setting changes made in this script."
Read-Host "`n `n Press Enter to continue.  "
