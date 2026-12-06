BITE BY NIGHT: PROTOTYPE v0.1
Garry's Mod addon — установка и тестирование
================================================

1. ЧТО ЭТО
----------
Рабочий прототип по мотивам Roblox-экспорта Bite by Night.
Первый этап:
  • убийца: Springtrap;
  • выживший: Security Guard;
  • карта: gm_construct (Forest будет добавлен позже);
  • раунды, роли, HP, выносливость, удар, капкан, тазер, HUD;
  • временное раскрытие позиции убийцы через камеры.

Внешние библиотеки не используются. Весь код — обычный Garry's Mod Lua.


2. УСТАНОВКА
-------------
Вариант A (из ZIP):
  1) Распакуйте bite_by_night_proto.zip в папку:
     ...\steamapps\common\GarrysMod\garrysmod\addons\
  2) Должно получиться так:
     ...\garrysmod\addons\bite_by_night_proto\addon.json
     ...\garrysmod\addons\bite_by_night_proto\lua\autorun\bbn_loader.lua

Вариант B (папкой):
  Скопируйте папку bite_by_night_proto целиком в:
  ...\garrysmod\addons\

Для выделенного сервера:
  положите папку в ...\garrysmod\addons\ и перезапустите сервер.
  Клиентам нужен тот же аддон (FastDL/Workshop или установка вручную).

ВАЖНО: не переименовывайте папку bite_by_night_proto и не меняйте
структуру lua/ внутри неё.


3. ЗАПУСК НА gm_construct
--------------------------
В консоли сервера/игры:
  map gm_construct

Нужно минимум 2 участника (люди или боты) и хотя бы 1 человек.
Затем в консоли:
  bbn_start   — начать раунд (5 секунд подготовки, затем 300 секунд раунда)
  bbn_stop    — остановить раунд и вернуть всех в ожидание

Если bbn_start пишет, что участников мало — подключите второго игрока,
запустите bbn_startbot (создаст бота) или уменьшите MinPlayers в:
  lua/bbn/sh_config.lua


3.1. ОДИНОЧНЫЙ ЗАПУСК С БОТОМ
------------------------------
  bbn_startbot           — вы Security Guard, бот Springtrap
  bbn_startbot killer    — вы Springtrap, бот Security Guard
  bbn_startbot survivor  — вы Security Guard, бот Springtrap

Команда создаёт бота (если его ещё нет) и запускает раунд.
Доступна администратору/хосту сервера. Также работает обычный bbn_start,
если на сервере уже есть бот: участников минимум 2, людей минимум 1.


4. УПРАВЛЕНИЕ
-------------
SPRINGTRAP (убийца):
  ЛКМ            — удар (34 урона, дальность 105)
  ПКМ            — поставить капкан (максимум 3)
  Shift (удерж.) — бег, расходует выносливость

SECURITY GUARD (выживший):
  ЛКМ (удерж.)   — заряд тазера, отпустить — выстрел
                   урон по уровням заряда: 25 / 50 / 75 / 100
  R              — камеры: на 6 секунд показывает позицию Springtrap
  Shift (удерж.) — бег, расходует выносливость
  bbn_cams       — альтернативная команда камер

Капкан: 15 урона и 8 секунд оглушения, срабатывает при приближении.
Раунд длится 300 секунд. Выжившие побеждают, если дожили до конца
или убили Springtrap. Springtrap побеждает, если убил всех выживших.


5. HUD
------
  • роль (Springtrap / Security Guard / Spectator);
  • полоса HP;
  • полоса выносливости;
  • таймер раунда и номер раунда;
  • сообщение о победе в конце раунда;
  • красный маркер позиции убийцы после использования камер;
  • индикатор оглушения и уведомления.

HUD работает на стандартном gamemode Sandbox.


6. НАСТРОЙКИ
------------
Все числа находятся в:
  lua/bbn/sh_config.lua

Ключевые значения:
  Springtrap: HP 1750, WalkSpeed 140, RunSpeed 220, Stamina 70,
              SwingDamage 34, SwingRange 105, MaxTraps 3,
              TrapDamage 15, TrapStun 8.
  Security Guard: HP 100, WalkSpeed 120, RunSpeed 240, Stamina 100.
  Taser: 25 / 50 / 75 / 100.
  RoundTime: 300 секунд.
  MinPlayers: 2.

Временные модели:
  Springtrap      — models/player/zombie_classic.mdl
  Security Guard  — models/player/police.mdl
  Капкан          — models/props_junk/sawblade001a.mdl

Forest пока не подключён: в конфиге есть только заготовка FutureMap.


7. БЫСТРАЯ ПРОВЕРКА
--------------------
  1) Запустить gm_construct с двумя игроками.
  2) bbn_start — появляются роли и таймер 300.
  3) Springtrap бьёт ЛКМ: у Security Guard падает HP.
  4) Springtrap ставит ПКМ капкан: выживший получает 15 урона
     и оглушение 8 секунд.
  5) Выживший заряжает тазер и стреляет: у Springtrap падает HP,
     урон зависит от времени удержания.
  6) Выживший нажимает R: на 6 секунд появляется маркер Springtrap.
  7) Убить все цели или дождаться конца таймера — появляется
     сообщение о победе, затем возврат в ожидание.
  8) bbn_stop — принудительный сброс раунда.
  9) bbn_startbot — одиночная проверка: человек + бот (5 секунд подготовки).
     bbn_startbot killer — человек за Springtrap, бот за Security Guard.


8. ЕСЛИ ЧТО-ТО НЕ РАБОТАЕТ
---------------------------
  • Проверьте, что gamemode — Sandbox.
  • Откройте консоль: не должно быть Lua-ошибок BBN.
  • Проверьте, что аддон лежит именно в garrysmod/addons/bite_by_night_proto.
  • В консоли можно выполнить: lua_run print(BBN and BBN.Version or "no BBN")
  • Если bbn_start недоступен, проверьте, что addon.json и lua/autorun/bbn_loader.lua
    находятся внутри папки аддона.
  • Для теста в одиночку временно поставьте MinPlayers = 1 в sh_config.lua.
