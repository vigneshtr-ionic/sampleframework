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
%windir%\system32\inetsrv\appcmd.exe set config -section:applicationPools -applicationPoolDefaults.recycling.periodicRestart.privateMemory:#{listenerServerMemoryLimit}#
exit /b 0