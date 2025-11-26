if "%EMULATED%"=="true" goto :EOF
%windir%\system32\inetsrv\appcmd.exe set config -section:urlCompression -doStaticCompression:true -doDynamicCompression:true
%windir%\system32\inetsrv\appcmd.exe set config -section:system.webServer/httpCompression /+"dynamicTypes.[mimeType='application/json',enabled='True']" /commit:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:system.webServer/httpCompression /+"dynamicTypes.[mimeType='application/json; charset=utf-8',enabled='True']" /commit:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:system.webServer/httpCompression /+"staticTypes.[mimeType='application/x-javascript',enabled='True']" /commit:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:system.webServer/httpCompression /+"staticTypes.[mimeType='text/javascript',enabled='True']" /commit:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:system.webServer/httpCompression /+"staticTypes.[mimeType='application/vnd.openxmlformats-officedocument.wordprocessingml.document',enabled='True']" /commit:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:system.webServer/httpCompression /+"staticTypes.[mimeType='application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',enabled='True']" /commit:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:system.webServer/httpCompression /+"staticTypes.[mimeType='application/vnd.openxmlformats-officedocument.presentationml.presentation',enabled='True']" /commit:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:serverruntime /frequentHitThreshold:1 /commit:APPHOST
%windir%\system32\inetsrv\appcmd.exe set config -section:staticContent /+"[fileExtension='.xhd',mimeType='text/plain']" 
%windir%\system32\inetsrv\appcmd.exe set config -section:staticContent /+"[fileExtension='.ttf',mimeType='application/octet-stream']" 
%windir%\system32\inetsrv\appcmd.exe set config -section:staticContent /+"[fileExtension='.woff',mimeType='application/octet-stream']" 
%windir%\system32\inetsrv\appcmd.exe set config -section:staticContent /+"[fileExtension='.eot',mimeType='application/octet-stream']" 
%windir%\system32\inetsrv\appcmd.exe set config -section:staticContent /+"[fileExtension='.json',mimeType='application/json']" 
%windir%\system32\inetsrv\appcmd.exe set config -section:requestFiltering -requestLimits.maxAllowedContentLength:1048576000 -commitpath:apphost
%windir%\system32\inetsrv\appcmd.exe set config -section:applicationPools -applicationPoolDefaults.processModel.idleTimeout:00:00:00
%windir%\system32\inetsrv\appcmd.exe set config -section:applicationPools -applicationPoolDefaults.recycling.periodicRestart.privateMemory:#{serverMemoryLimit}# 


:: ---------------------------
:: Configure Windows Update Policy
:: ---------------------------
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" /v NoAutoUpdate /t REG_DWORD /d 0 /f
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" /v AUOptions /t REG_DWORD /d 4 /f
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" /v ScheduledInstallDay /t REG_DWORD /d 7 /f
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" /v ScheduledInstallTime /t REG_DWORD /d 23 /f


for /f %%i in ('powershell -command "(Get-Date).ToString(\"yyyy-MM-ddTHH:mm:ss\")"') do set STARTDATE=%%i
for /f %%i in ('powershell -command "(Get-Date).AddDays(90).ToString(\"yyyy-MM-ddTHH:mm:ss\")"') do set ENDDATE=%%i

:: Write registry keys
reg add "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseUpdatesStartTime /t REG_SZ /d %STARTDATE% /f
reg add "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseUpdatesExpiryTime /t REG_SZ /d %ENDDATE% /f
reg add "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseFeatureUpdatesStartTime /t REG_SZ /d %STARTDATE% /f
reg add "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v PauseFeatureUpdatesExpiryTime /t REG_SZ /d %ENDDATE% /f

:: Configure Active Hours (12 AM - 6 PM)
reg add "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v ActiveHoursStart /t REG_DWORD /d #{activeHoursStartTime}# /f
reg add "HKLM\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings" /v ActiveHoursEnd /t REG_DWORD /d #{activeHoursEndTime}# /f

:: Force Windows Update to reload settings
net stop wuauserv /y
net start wuauserv

exit /b 0