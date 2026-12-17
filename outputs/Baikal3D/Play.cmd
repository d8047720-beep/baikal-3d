@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist "Godot.exe" (
  powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem; $z=[IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath '..\WindowsRuntime.zip').Path); $tmp=Join-Path $pwd.Path ([IO.Path]::GetRandomFileName()); try { [IO.Compression.ZipFileExtensions]::ExtractToFile($z.GetEntry('Baikal3D/Godot.exe'),$tmp); if ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([IO.File]::ReadAllBytes($tmp))).Replace('-','') -ne 'a829242096d640007de9fa93ea923d0f666d13d6a3b472a0231c820be6dc7627') { throw 'Invalid runtime' }; Rename-Item -LiteralPath $tmp -NewName 'Godot.exe' } finally { $z.Dispose() }"
  if errorlevel 1 (
    echo Check WindowsRuntime.zip and folder permissions.
    pause
    exit /b 1
  )
)
start "" "%~dp0Godot.exe" --path "%~dp0." -- --menu
