@echo off
cd /d "%~dp0"
start "LittleGod 3D Template" "tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0client3d" -- --host --local-test --port=18080 --nick=Arden
