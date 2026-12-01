@echo off
cd /d "%~dp0"
if exist "build\TheUnwillingMerchant-expanded-town.exe" (
 start "" "build\TheUnwillingMerchant-expanded-town.exe"
) else (
 start "" "Tools\Godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0."
)
