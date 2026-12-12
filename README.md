# АС-001 «Байкал»

Прототип игры от первого лица о поездке через заражённую мерзлоту. Дима едет к сестре Кристине. В текущей 3D-версии можно осмотреть жилой вагон № 15, поговорить с Санькой и защитить переход при нападении на крышу в тоннеле.

![Санька за столом](outputs/Car15-sanka.png)

## Персонажи вагона № 15

Нажмите пробел у стола и E для разговора. Посмотрите в окно слева и нажмите G. Горелый появится за стеклом на несколько секунд.

![Горелый снаружи](outputs/Car15-burned.png)

[Посмотреть сцену в движении](outputs/Car15-characters.mp4) · 24 секунды, без звука.

Если не начинать разговор, Санька пьёт из собственной кружки, поправляет шапку и смотрит в окно. Для движения руки используются две кости с расчётом положения локтя. Во время диалога Санька поворачивается к Диме. Первый удар по крыше прерывает спокойные движения. В тоннеле и при отключённом питании виден пар от дыхания. Горелый удерживается снаружи, смотрит через стекло и резко уходит вверх.

[Санька](outputs/characters/Sanka.blend) и [Горелый](outputs/characters/Burned.blend) сделаны в Blender 5.1. У каждого 21 кость, четырёхсекундный цикл дыхания и встроенная текстура лица. В Godot к анимации добавляются повороты головы, моргание, движения челюсти и реакции на стук. Пальцы пока без индивидуальных костей.

Для правок вручную откройте нужный файл Blender, затем экспортируйте модель в формате GLB вместе с арматурой и анимацией в папку Baikal3D под исходным именем. Сохраните имена костей. [Скрипт генерации](outputs/characters/build.py) запускается через Python 3.13 с bpy 5.1.2 и zstandard. Он заново создаёт обе модели из Denim.glb, base_body.glb, hair_short02.glb, hair_short04.glb и anatomy.json, перезаписывая файлы Blender и GLB. Перед запуском сохраните ручные правки отдельно.

Головы, глаза, зубы и волосы адаптированы из [CharacterCreator](https://github.com/kblood/CharacterCreator) по [CC0](https://github.com/kblood/CharacterCreator/blob/master/LICENSE-NOTES.md). Формы век и глаз управляют морганием и взглядом. Арматура управляет челюстью. Основа курток взята из [Man in Denim Jacket](https://mint.gg/free-3d-models/man-in-denim-jacket) от Mint по CC0. Для вагона изменены пропорции лиц, окраска и посадка одежды, добавлены шапка, шарфы и трещины. Материалы кожи и полосу экипажа задаёт [шейдер Godot](outputs/Baikal3D/actor.gdshader).

Геометрия кистей в [anatomy.json](outputs/Baikal3D/anatomy.json) адаптирована из [MakeHuman HM08](https://github.com/makehumancommunity/makehuman/blob/master/makehuman/data/3dobjs/base.obj) по [CC0 1.0](https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.md).

## На крыше

Завершите разговор с Санькой за столом или нажмите G в вагоне № 15. Шаги пройдут по крыше к стыку вагонов. Когда погаснет свет, идите к красной лампе и удерживайте E на двери № 16, чтобы опустить бронештору. Если не успеете, ищите щит в № 25. Клавиша F включает фонарь.

[Проход в аварийном освещении](outputs/Car15-alarm.png) · [Бронештора](outputs/Car15-lock.png) · [Сценарий нападения](outputs/Baikal3D/Breach.gd)

## Запуск на Windows x64

Скачайте [сборку с Godot](outputs/Baikal-3D-Car15-Windows.zip) через **Download raw file**, распакуйте целиком и запустите `Baikal3D/Play.cmd`. [Управление и подсказки](outputs/Baikal3D/README.txt).

## Разработка

Импортируйте [project.godot](outputs/Baikal3D/project.godot) в Godot 4.5.1 и нажмите F5. Геометрию создают [train.gd](outputs/Baikal3D/train.gd) и [Fifteen.gd](outputs/Baikal3D/Fifteen.gd). Для запуска через Play.cmd из исходников положите исполняемый файл движка в папку проекта под именем Godot.exe.

## Материалы

- [Замысел игры и ранние решения](outputs/concepts/Design.md) и [концепт-арты](outputs/concepts/)
- [Вагон общим планом](outputs/Car15-wide.png), [детали](outputs/Car15-close.png), [дневной свет](outputs/Car15-day.png) и [темнота](outputs/Car15-dark.png)
- Браузерные прототипы [маршрута](outputs/concepts/Baikal-route.html), [прогулки](outputs/concepts/Baikal-walk.html) и [версии 15](outputs/Baikal-v15.html). Скачайте нужный HTML и откройте локально.
