@echo off
cd /d "%~dp0"
if exist "build\TheUnwillingMerchant-trade-map.exe" (
 start "" "build\TheUnwillingMerchant-trade-map.exe"
) else (
 start "" "Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0."
)
