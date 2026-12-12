# АС-001 «Байкал»

Прототип игры от первого лица о поездке через заражённую мерзлоту. Дима едет к сестре Кристине. В текущей 3D-версии можно осмотреть жилой вагон № 15, поговорить с Санькой и пережить отключение света в тоннеле.

![Проход вагона № 15](outputs/Car15-aisle.png)

## Запуск на Windows x64

Скачайте [сборку с Godot](outputs/Baikal-3D-Car15-Windows.zip) через **Download raw file**, распакуйте целиком и запустите `Baikal3D/Play.cmd`. [Управление и подсказки](outputs/Baikal3D/README.txt).

## Разработка

Импортируйте [project.godot](outputs/Baikal3D/project.godot) в Godot 4.5.1 и нажмите F5. Геометрию создают [train.gd](outputs/Baikal3D/train.gd) и [Fifteen.gd](outputs/Baikal3D/Fifteen.gd). Для запуска через Play.cmd из исходников положите исполняемый файл движка в папку проекта под именем Godot.exe.

## Материалы

- [Замысел игры и ранние решения](outputs/concepts/Design.md) и [концепт-арты](outputs/concepts/)
- [Вагон общим планом](outputs/Car15-wide.png), [детали](outputs/Car15-close.png), [дневной свет](outputs/Car15-day.png) и [темнота](outputs/Car15-dark.png)
- Браузерные прототипы [маршрута](outputs/concepts/Baikal-route.html), [прогулки](outputs/concepts/Baikal-walk.html) и [версии 15](outputs/Baikal-v15.html). Скачайте нужный HTML и откройте локально.
