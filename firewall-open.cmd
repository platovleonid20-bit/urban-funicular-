@echo off
netsh advfirewall firewall add rule name="SparkMessenger 8080" dir=in action=allow protocol=TCP localport=8080
echo.
echo Rule added. Exit code: %ERRORLEVEL%
pause
