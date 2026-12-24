@echo off
chcp 65001 >nul
title سیمرغ افسانه‌ای - اجرای بازی
echo ============================================
echo    سیمرغ افسانه‌ای - بازی ۲بعدی ایرانی
echo ============================================
echo.
echo در حال اجرای بازی با Godot...
echo.

where godot >nul 2>nul
if %errorlevel%==0 (
    godot --path "%~dp0."
    goto end
)
where godot4 >nul 2>nul
if %errorlevel%==0 (
    godot4 --path "%~dp0."
    goto end
)
where godot4.8 >nul 2>nul
if %errorlevel%==0 (
    godot4.8 --path "%~dp0."
    goto end
)

echo Godot در PATH پیدا نشد!
echo.
echo یکی از این کارها را انجام بده:
echo  1^) فایل godot.exe را کنار همین فایل بگذار و دوباره اجرا کن
echo  2^) یا پروژه را در Godot 4.8 ایمپورت کن:
echo     Project Manager ^> Import ^> همین پوشه ^> F5
echo.
pause

:end
