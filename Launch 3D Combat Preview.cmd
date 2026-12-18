@echo off
cd /d "%~dp0"
start "LittleGod 3D Combat Preview" "tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." res://scenes/three_d/combat_3d_preview.tscn
