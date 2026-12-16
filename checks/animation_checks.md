# Анимации персонажей и опора в Чите

В исходном проекте обновлены движения штатных пассажиров, экипажа и существ, а также видовые руки у кружки, радио, фонаря и других подходящих предметов. На перроне опускание корпуса проходит перед решением опоры стоп, а не сдвигает персонажа после него. Модели, озвучка, заставка, игровые условия и штатный путь сохранений не заменялись.

[Источники новых кривых движения](../outputs/Baikal3D/ANIMATION_CREDITS.md). Обновление относится к исходному проекту; Windows-архив не пересобирался.

## Проверка на Godot 4.5.1

`animation_motion.gd` проходит участок штатной сцены Читы с наклонами двух персонажей, затем выполняет захват кружки по нативному лучу, глоток и раннее `R`. Проверка отслеживает видимость одного экземпляра кружки и доступность CC0-банка. Другие сценарии используют уже существующие `play.gd`, `world.gd`, `horde_wave.gd` и `onefilm_smoke.gd`.

Запускать в отдельной копии проекта, не из открытой игры. Указать Godot 4.5.1 с консольным выводом. Пример для новой сессии PowerShell в корне репозитория:

```powershell
$qa = Join-Path ([System.IO.Path]::GetTempPath()) ('death-train-qa-' + [guid]::NewGuid().ToString('N'))
$env:APPDATA = Join-Path $qa 'roaming'
$env:LOCALAPPDATA = Join-Path $qa 'local'
$env:DT_ANIMATION_QA_PROFILE = $env:APPDATA
New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
$project = (Resolve-Path -LiteralPath 'outputs/Baikal3D').Path
$check = (Resolve-Path -LiteralPath 'checks/animation_motion.gd').Path
godot --headless --audio-driver Dummy --path $project --script $check -- --menu --animation-check
```

Godot должен завершиться с кодом `0` и `failures: 0`. Временный профиль не читает и не перезаписывает существующий сейв пользователя.
