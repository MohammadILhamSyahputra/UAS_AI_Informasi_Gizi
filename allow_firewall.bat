@echo off
setlocal
title NutriScan - Buka Akses Firewall Windows

net session >nul 2>&1
if errorlevel 1 (
    echo Meminta izin Administrator untuk membuka akses Firewall Windows...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b 0
)

echo ==================================================
echo   NutriScan - Konfigurasi Windows Firewall
echo ==================================================
echo.
echo [1/2] Menghapus aturan BLOCK bawaan untuk python.exe (jika ada)...
powershell -NoProfile -Command "Get-NetFirewallRule -Direction Inbound -Action Block | Where-Object { $_.DisplayName -match 'python' } | Remove-NetFirewallRule -ErrorAction SilentlyContinue"

echo [2/2] Menambahkan aturan ALLOW TCP port 8000-8001 untuk HP Android di LAN/Wi-Fi...
powershell -NoProfile -Command "Remove-NetFirewallRule -DisplayName 'NutriScan Backend (TCP 8000-8001)' -ErrorAction SilentlyContinue; New-NetFirewallRule -DisplayName 'NutriScan Backend (TCP 8000-8001)' -Direction Inbound -Protocol TCP -LocalPort 8001 -Action Allow -Profile Private,Public | Format-Table DisplayName, Enabled, Action, Profile -AutoSize"

echo.
echo Selesai! Sekarang backend di port 8000/8001 sudah bisa diakses dari HP Android pada Wi-Fi yang sama.
echo.
pause
