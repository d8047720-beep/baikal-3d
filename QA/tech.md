# Техническая проверка 17 декабря 2026 года

## Выход с платформы

В журнале visual_route с --verbose до правки в 4 из 5 запусков остались AudioStreamPlaybackWAV и AudioStreamWAV. Встречались имена шин DT Journey foley и DT Journey air. Все проверки изображения при этом проходили. С обычным аудиодрайвером на 1280×720 предупреждение не повторилось в четырёх запусках. Источник связан с завершением работы игрового звука. В shutdown теперь отключается воспроизведение JourneyAudio, останавливаются четыре плеера и освобождаются ссылки на потоки перед штатной паузой выхода. После правки на тех же параметрах Dummy пройдено 5 из 5 повторов без ObjectDB и Orphan StringName. Накопление памяти во время длительной игры этим тестом не проверяется.

## Меню

Godot 4.5.1 stable, OpenGL Compatibility, RTX 3050 Laptop, отдельные чистые профили. Эталон d565e73 из baseline.md показал 7887 мс до первого кадра и медиану 165 FPS по пяти последующим отсчётам. Перед правкой звука получено 5736 мс и 165 FPS, после неё при параллельном графическом тесте 8125 мс и 165 FPS (146, 165, 166, 164, 165). Первый отсчёт включает загрузку и в медиану не входит. По единичным замерам нельзя оценить изменение скорости старта. Статическая память Godot после правки от 178067831 до 178074951 байта за шесть отсчётов, около 170 МиБ. Полная память процесса и видеопамять не измерялись. В отладочном запуске осталось 62 предупреждения скриптов, ошибок и ObjectDB нет.

## Повторение из корня проекта в PowerShell

Использовать отдельную сессию и абсолютный короткий путь без .. в APPDATA и LOCALAPPDATA. В профиле с .. Godot сообщал об ошибке кэша шейдеров.

~~~powershell
$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
$env:LOCALAPPDATA = Join-Path $env:APPDATA 'Local'
New-Item -ItemType Directory -Force $env:LOCALAPPDATA | Out-Null
godot --path outputs/Baikal3D --debug --windowed --resolution 1280x720 --quit-after 1500 --script (Resolve-Path checks/tech_menu.gd).Path -- --menu
godot --path outputs/Baikal3D --verbose --audio-driver Dummy --resolution 832x468 --quit-after 1500 --script (Resolve-Path checks/visual_route.gd).Path -- --menu --animation-check --shots
~~~

Проверено наличие в исходниках LICENSES.txt, ANIMATION_CREDITS.md, MENU_MUSIC_CREDITS.md и OneFilm/CREDITS.md. Они содержат сведения о движке, картах, моделях, анимации, музыке и заставке. Полнота прав на каждый исходный материал отдельно не проверялась.
