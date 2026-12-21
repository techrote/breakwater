@echo off
setlocal
pushd "%~dp0"
set "GAME=%CD%"
if defined BREAKWATER_GODOT (
  set "ENGINE=%BREAKWATER_GODOT%"
) else if exist "%GAME%\Godot_v4.7-stable_win64_console.exe" (
  set "ENGINE=%GAME%\Godot_v4.7-stable_win64_console.exe"
) else if exist "C:\Tools\Godot\Godot_v4.7-stable_win64_console.exe" (
  set "ENGINE=C:\Tools\Godot\Godot_v4.7-stable_win64_console.exe"
) else if exist "C:\Godot47\Godot_v4.7-stable_win64_console.exe" (
  set "ENGINE=C:\Godot47\Godot_v4.7-stable_win64_console.exe"
) else (
  set "ENGINE=godot.exe"
  where.exe godot.exe >nul 2>&1
  if errorlevel 1 (
    echo Godot 4.7 stable not found. Open project.godot in Godot, or put the console
    echo executable in this folder. You can also set BREAKWATER_GODOT to its path.
    pause
    exit /b 1
  )
)
if not exist "%GAME%\.godot\extension_list.cfg" (
  "%ENGINE%" --headless --path "%GAME%" --import
  if errorlevel 1 (
    echo Breakwater could not initialize the Godot project.
    pause
    exit /b 1
  )
)
"%ENGINE%" --path "%GAME%" %*
exit /b %ERRORLEVEL%
