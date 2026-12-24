@echo off
chcp 65001 >nul
title بقالی کوچیک - اجرای بازی
echo ============================================
echo    بقالی کوچیک - بازی تایکون ایرانی ۲بعدی
echo ============================================
echo.
where godot >nul 2>nul
if %errorlevel%==0 ( godot --path "%~dp0." & goto end )
where godot4 >nul 2>nul
if %errorlevel%==0 ( godot4 --path "%~dp0." & goto end )
where godot4.8 >nul 2>nul
if %errorlevel%==0 ( godot4.8 --path "%~dp0." & goto end )
echo Godot پیدا نشد! یا godot.exe را کنار این فایل بگذار،
echo یا پروژه را در Godot 4.x ایمپورت کن: Import ^> همین پوشه ^> F5
pause
:end
