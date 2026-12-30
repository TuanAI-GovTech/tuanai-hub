@echo off
chcp 65001 >nul
setlocal
title Tuan AI Hub - Dua Web Len Mang (Quet Bao Mat & Push GitHub)
cd /d "%~dp0"

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\publish_safe.ps1"
set "EXIT_CODE=%ERRORLEVEL%"

echo.
if not "%EXIT_CODE%"=="0" (
    echo [LOI] Qua trinh day web da dung lai de dam bao an toan. Xem thong bao o tren.
) else (
    echo [XONG] Anh co the dong cua so nay.
)
echo.
pause
exit /b %EXIT_CODE%
