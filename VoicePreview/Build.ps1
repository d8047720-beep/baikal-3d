param([switch]$Verify)
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (!(Test-Path -LiteralPath $compiler)) { $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
if (!(Test-Path -LiteralPath $compiler)) { throw "Windows .NET Framework C# compiler not found." }
$exe = Join-Path $PSScriptRoot 'DeathTrain-Voice-Preview.exe'
$target = if ($Verify) { '/target:exe' } else { '/target:winexe' }
& $compiler /nologo $target /optimize+ "/out:$exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll (Join-Path $PSScriptRoot 'Preview.cs')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
if ($Verify) { & $exe --verify; exit $LASTEXITCODE }
Write-Host $exe
