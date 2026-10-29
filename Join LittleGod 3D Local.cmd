@echo off
cd /d "%~dp0"
start "LittleGod 3D Client" "tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0client3d" -- --join=127.0.0.1 --port=18080 --nick=Misafir --skin=red
