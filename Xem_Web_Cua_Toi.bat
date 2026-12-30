@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion
title Tuan AI Hub - Xem Web Cua Toi (Cuc Bo)
cd /d "%~dp0"

echo ==============================================================
echo   SIEU THI CONG CU ^& TRI THUC AI — XEM THU TREN MAY TINH
echo   Thuong hieu: Tuan AI — Khuc Van Tuan (Tuan KTV)
echo ==============================================================
echo.

set "PORT=8080"
for %%P in (8080 8081 8082 8085 8090) do (
    netstat -ano | findstr /R /C:":%%P .*LISTENING" >nul 2>&1
    if errorlevel 1 (
        set "PORT=%%P"
        goto :FOUND_PORT
    )
)

:FOUND_PORT
where python >nul 2>&1
if not errorlevel 1 (
    echo [INFO] Dang khoi dong may chu cuc bo bang Python tai http://127.0.0.1:%PORT%/
    echo [INFO] Trinh duyet se tu dong mo trong giay lat.
    echo [INFO] Nhan Ctrl+C hoac dong cua so nay khi anh muon tat web xem thu.
    echo.
    start "" "http://127.0.0.1:%PORT%/"
    python -m http.server %PORT% --bind 127.0.0.1
    goto :END
)

echo [INFO] May khong co Python — chuyen sang may chu PowerShell tich hop san tren Windows...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\serve_local.ps1" -Port %PORT%

:END
echo.
pause
