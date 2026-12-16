@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "project.godot" goto :problem
echo FLOOR 13 - Phase 9
echo Godot 4.8 uygulamasini sec. / Select the Godot 4.8 executable.
powershell.exe -NoProfile -STA -Command "Add-Type -AssemblyName System.Windows.Forms; $dialog=New-Object System.Windows.Forms.OpenFileDialog; $dialog.Title='Godot 4.8'; $dialog.Filter='Godot (Godot*.exe)|Godot*.exe'; if ($dialog.ShowDialog() -ne 'OK') {exit 0}; $engine=$dialog.FileName; Write-Host 'Import...'; $p=Start-Process -FilePath $engine -ArgumentList '--headless --path . --import' -PassThru -Wait; if ($p.ExitCode -ne 0) {exit 1}; Start-Process -FilePath $engine -ArgumentList '--path .' -ErrorAction Stop"
if errorlevel 1 goto :problem
popd
exit /b 0
:problem
echo Godot Import: project.godot - F5
pause
popd
exit /b 1
