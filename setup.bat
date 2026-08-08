@echo off
chcp 65001 >nul
title SparkMessenger — Установка
echo.
echo  ============================================
echo   SparkMessenger - установка на ваш ПК
echo  ============================================
echo.

rem --- Определяем папку установки ---
set "INSTALL_DIR=%LOCALAPPDATA%\SparkMessenger"
set "ZIP=%~dp0SparkMessenger-Windows.zip"

if not exist "%ZIP%" (
    echo [ОШИБКА] Не найден файл SparkMessenger-Windows.zip рядом с setup.bat
    pause
    exit /b 1
)

echo  Куда устанавливаем: %INSTALL_DIR%
echo.

rem --- Закрываем запущенное приложение ---
taskkill /IM SparkMessenger.exe /F >nul 2>&1

rem --- Распаковка ---
echo  [1/3] Распаковка файлов...
if exist "%INSTALL_DIR%" (
    rmdir /s /q "%INSTALL_DIR%"
)
mkdir "%INSTALL_DIR%" >nul 2>&1
tar -xf "%ZIP%" -C "%INSTALL_DIR%" 2>nul
if not exist "%INSTALL_DIR%\SparkMessenger\SparkMessenger.exe" (
    echo  [ОШИБКА] Не удалось распаковать архив.
    pause
    exit /b 1
)

echo  [2/3] Создание ярлыка на рабочем столе...
powershell -NoProfile -Command "$ws = New-Object -ComObject WScript.Shell; $s = $ws.CreateShortcut([Environment]::GetFolderPath('Desktop') + '\SparkMessenger.lnk'); $s.TargetPath = '%INSTALL_DIR%\SparkMessenger\SparkMessenger.exe'; $s.WorkingDirectory = '%INSTALL_DIR%\SparkMessenger'; $s.Description = 'SparkMessenger'; $s.Save()" >nul 2>&1

echo  [3/3] Готово!
echo.
echo  ============================================
echo   SparkMessenger установлен!
echo   Ярлык создан на рабочем столе.
echo.
echo   Запустить сейчас? (Y/N)
echo  ============================================
echo.
set /p RUN="> "
if /i "%RUN%"=="Y" (
    start "" "%INSTALL_DIR%\SparkMessenger\SparkMessenger.exe"
)
echo.
echo   Важно: чтобы войти в мессенджер, сервер должен быть запущен.
echo   Как запустить сервер: в папке проекта (server) выполните  node server.js
echo   Если сервер на этом ПК - в приложении оставьте адрес  http://localhost:8080
exit /b 0
