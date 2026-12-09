@echo off
chcp 65001 >nul
set "VBS_PATH=%~dp0start_windows_hidden.vbs"
set "STARTUP_DIR=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup"

echo 正在创建开机自启快捷方式...
powershell -NoProfile -Command "$ws = New-Object -ComObject WScript.Shell; $s = $ws.CreateShortcut('%STARTUP_DIR%\LANRemoteShutdown.lnk'); $s.TargetPath = '%VBS_PATH%'; $s.WorkingDirectory = '%~dp0'; $s.Save()"

echo 已添加到开机启动项：%STARTUP_DIR%\LANRemoteShutdown.lnk
echo 正在立即静默启动服务...
wscript "%VBS_PATH%"
echo 完成！请确保 Windows 防火墙允许 Python 访问专用网络。
pause
