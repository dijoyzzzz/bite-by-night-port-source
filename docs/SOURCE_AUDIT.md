# Аудит исходников Bite by Night — Phase 0

> **Статический аудит.** Документ и скрипт `tools/audit_source.py` только читают исходники.
> Ни один Roblox-ассет не был скачан, разрешён, сконвертирован или проверен в игре.
> Все внешние `rbxassetid://` считаются требующими ручного экспорта/замены.

## 1. Методика

Сканировались:

- `manifest.csv` — 1733 записи (831 Script + 902 Model);
- `scripts/**/*.lua` — **831** Lua-файл;
- `models/**/*.rbxmx` — **902** RBXMX-модели;
- `addon/bite_by_night_proto/` — legacy-прототип, **10** Lua-файлов (только как референс).

Инструмент: `tools/audit_source.py` (Python 3, только стандартная библиотека).
Результаты: `generated/source_inventory.json`, `characters.csv`, `maps.csv`, `abilities.csv`,
`animations.csv`, `assets.csv`, `missing_assets.csv`.

### Статусы ассетов

| Поле | Значения | Смысл |
|---|---|---|
| `status` | `external_id` | внешний Roblox asset id; файла в репозитории нет |
| `status` | `embedded` | локально встроенный путь (в этом репозитории не найден ни один такой mesh/texture/sound) |
| `status` | `missing` | пустая ссылка или `rbxassetid://0` |
| `status` | `unknown` | `rbxasset://` или нераспознанный URI |
| `flags` | `duplicate` | тот же `asset_type + asset_id` встречается больше одного раза |
| `flags` | `requires_manual_export` | нужен ручной экспорт из Roblox Studio / asset download |
| `flags` | `missing` / `unknown` | дублируют статус для быстрой фильтрации |

`duplicate` и `requires_manual_export` вынесены в `flags`, чтобы не терять основной статус
(`external_id`) у повторно используемых ассетов. В `missing_assets.csv` попадает одна строка
на уникальную комбинацию `asset_type + asset_id + uri`.

## 2. Итоговые числа

| Метрика | Значение |
|---|---:|
| Lua-файлов в `scripts/` | 831 |
| RBXMX-моделей в `models/` | 902 |
| Строк в `manifest.csv` | 1733 |
| Персонажи (конфиги) | 9 |
| Убийцы | 3 |
| Выжившие (включая internal-классы) | 6 |
| Варианты персонажей | 25 |
| Уникальные скины | 9 |
| Игровые карты | 2 |
| Кат-сценовые карты | 6 |
| Способности (не считая контейнеров/helper) | 25 |
| Задачи | 2 |
| Кат-сцены (FOV-модули) | 18 |
| Эмоции | 24 |
| Managers/Services/Handlers | 24 |
| ModuleScript-зависимости | 201 (все разрешены эвристикой) |
| Всего ссылок на ассеты | 40 949 |
| Уникальных asset id | 3 586 |
| `external_id` ссылок | 40 792 |
| `missing` ссылок (`id=0`) | 75 |
| `unknown` ссылок (`rbxasset://` и пр.) | 82 |
| Ошибок парсинга RBXMX | 0 |

## 3. Карты

| Карта | Тип | Файлов моделей | Двери | Камеры |
|---|---|---:|---:|---:|
| Forest | gameplay | 305 | 7 | 10 |
| Warehouse | gameplay | 255 | 5 | 16 |
| BBN WAREHOUSE MAP | cutscene | 24 | — | — |
| EnnardIntroVHS | cutscene | 1 | — | — |
| EnnardMap | cutscene | 32 | — | — |
| EnnardOutroMap | cutscene | 1 | — | — |
| MimicOutroMap | cutscene | 7 | — | — |
| SpringtrapOutroMAP | cutscene | 42 | — | — |

Карты собраны из Roblox-моделей (`models/ServerStorage/Assets/Maps/...`), а не из BSP.
Для GMod их нужно пересобрать в Hammer++ либо заменить импортированной геометрией.

## 4. Персонажи и варианты

### Убийцы

| Персонаж | Варианты | Health | Speed | RunSpeed | Stamina | Regen | Основной урон |
|---|---|---:|---:|---:|---:|---:|---|
| Springtrap | Normal, spingtap, Hoax, Spartan, Toon | 1750 | 14 | 22–23 | 70 | 16 | Swing 34 / Axeless 28 / Grab 0.4 / Cleaver 20 / Beartrap 12–15 |
| Ennard | Normal, Anomaly, Mime, Molten, Spaghetti | 2500 (Normal); 100 (Disguise) | 12 | 23–24 | 70–100 | 18 | Swing 32 / Explode 25; Disguise: Stab 38 |
| Mimic | Normal, Aftermath, Ruined | 3000 | 12 | 22 | 65 | 16 | Swing-Strength 40 / Speed 6 / Stealth 25 / DigOut 32 / Grab 25 / Jump 25 |

### Выжившие

| Класс | Варианты | Health | Speed | RunSpeed | Stamina | Regen | Dodges | Особое |
|---|---|---:|---:|---:|---:|---:|---:|---|
| Security Guard | Normal | 100 | 12 | 24 | 100 | 20 | 25 | Taser 25/50/75/100, Cams |
| Fighter | Normal, American, TestDummy | 100 | 12 | 24 | 100–110 | 20 | 0–50 | Swing 75; Parry; American: Fire 0.1 |
| Medic | Normal | 90 | 12 | 24 | 100 | 20 | 0 | Heal 5, SelfHeal 5 |
| Customer | Normal | 100 | 12 | 24 | 100 | 20 | 0 | HealPercentage 0.2, Drink, Pizza |
| Corpse | Normal | 1 | 0 | 0 | 0 | 0 | 0 | internal non-playable |
| Lobby | Normal | 99999 | 12 | 0 | 0 | 20 | 0 | internal lobby class |

Игровых классов выживших: **4** (Security Guard, Fighter, Medic, Customer).
`Corpse` и `Lobby` — внутренние классы, `TestDummy` — тестовый вариант.

### Уникальные скины

`Butterflies and Embers`, `End`, `Galaxy`, `Galaxy Antlers`, `Nebula`, `Party`, `Rig`, `Star`, `Toast`.

Скины представлены папками `ReplicatedStorage/UniqueSkins` в `models/` и `scripts/`.
Это косметические hat/effect-модели, а не отдельные игровые персонажи.

## 5. Способности по персонажам

| Персонаж | Способности |
|---|---|
| Springtrap | `Swing`, `AxeThrow`, `Beartrap`, `Charge`, `Scream` |
| Ennard | `Grab`, `SkinStealer`, `SkinStealerExplode`, `SkinStealerStab`, `SkinStealerThrow`, `Swing`, `WireEyes` |
| Mimic | `Drill`, `Grab`, `Leap`, `ModeSwitch`, `Swing` |
| Security Guard | `Cams`, `Taser` |
| Fighter | `Parry`, `Swing` |
| Medic | `Heal`, `SelfHeal` |
| Customer | `Drink`, `Pizza` |
| Shared | `Ability`, `AbilityUtil`, `Universal` |

Полные пути — в `generated/abilities.csv`.

## 6. Системы игрового цикла

`ServerScriptService/ServerStartup.server.lua` и
`ServerStorage/Modules/Managers/RoundManager.module.lua`:

- состояния: `WAITING`, `INTERMISSION`, `GAME`;
- `IntermissionTime = 35`;
- `StartGameMinPlayers = 2`;
- `OverTime = 30`;
- `SixAmTime = 360` — условие победы «6 AM»;
- `LMSForceTime = 300` — принудительный Last Man Standing;
- `RoundTimeSpeed = 1.5`, `NormalTimeSpeed = 1`;
- `CutsceneTimeoutTime = 20`;
- выбор убийцы по `KillerChance` из `PlayerData.Stats`;
- выбор карты через `MapManager` (Forest/Warehouse);
- спавн карты, задач, дверей, камер, кат-сцен.

## 7. Задачи и объекты карт

| Задача | Скрипты | Модели |
|---|---|---|
| FuseBox | `ReplicatedStorage/Tasks/FuseBox/Server.server.lua` | `models/ReplicatedStorage/Tasks/FuseBox.rbxmx` |
| Generator | `Generator/Server.server.lua`, `Generator/Animation.server.lua`, `Gen/GeneratorMain.client.lua`, `WireClient.client.lua` | `models/ReplicatedStorage/Tasks/Generator.rbxmx` |

Объекты карт: двери (`Doors`), камеры (`Cameras`), double doors, gate doors,
Faz-Terminal, вентиляция/вентиляционные решётки, заборы, контейнеры, палатки,
фонари, вода, камни и т.д. Полный список — в `source_inventory.json` (`maps`, `model_item_classes`).

## 8. Кат-сцены

18 FOV-модулей:

`Bear5Intro`, `ElevatorAlone`, `ElevatorFullWin`, `EnnardIntro`, `EnnardKill`,
`EnnardKillLMS`, `EnnardOutro`, `GrabSpringtrap`, `HoaxOutro`,
`KillCamSpringtrap Axeless`, `KillCamSpringtrap`, `MimicIntro`, `MimicKill`,
`MimicLMSKill`, `MimicOutro`, `SpringtrapIntro`, `SpringtrapKillCamLMS`, `SpringtrapOutro`.

Модели кат-сцен: `CutscenesFolder/Intro` (46 моделей), `Outro` (22 модели),
`CutsceneMaps` (108 моделей). В GMod это камеры + последовательности + локальные модели.

## 9. Эмоции

24 эмоции:

`A Dare`, `Birdbrain`, `Boat Dance`, `Clown`, `Down`, `Flex`, `Friendly Stance`,
`Good for You`, `Hardstyle`, `Heroic Dance`, `Join us for a Bite`, `Jump for Joy`,
`Low Cortisol`, `Low Cortisol-Ennard`, `Math`, `Mystery`, `Oh Yeah`, `Panic`,
`PBJ`, `Pop Dat`, `Prince of Egypt`, `RAAHH`, `Smile`, `Yoink Sploinky`.

## 10. Анимации

- ссылок `AnimationId`: **232**;
- уникальных ID: **84**;
- статус: все `external_id`, требуется экспорт/ретarget.

<details>
<summary>84 уникальных AnimationId</summary>

```
100389251126349
101254950864884
102043644269478
102450487804514
102829786058360
104995906417169
107924622991975
109706429111414
110121583512747
114021911466041
114939963316087
115354857498589
115703716021490
116322120545909
116451651618969
117171603585587
119114424090351
120543639383927
121793920947939
123257254618110
125292677171355
125750702
126043840787728
128154671706159
128280009323851
128494212849578
129501899171237
129772382659290
130455695857251
130841005826112
131976683216254
133319354050779
133424646518971
134587190317475
134667900866000
136388875960771
136994322168950
137503531133319
137585618260271
139389913574594
139478130904033
178130996
180426354
180435571
180435792
180436148
180436334
182393478
70598851042524
71065107974273
71270020798825
71426226915947
71621283107842
71774440101403
72445816359465
73208966259237
73269386367490
73807845706567
74000033976196
77230639860658
77966517575708
78617163932307
79269928494703
79379925405078
81235627720365
82314275984683
82368770429767
83361020564963
83552859191695
86056247279662
87100316970470
88002002899876
88107991004416
89028121035772
89567681885606
90928184913881
91182982646911
91648373208056
91754431392303
92875047236054
95059029182045
95626978793503
96627294413171
97658086423795
```
</details>

## 11. Звуки

- ссылок `SoundId`: **248**;
- уникальных ID: **100**, из них 99 валидных и один `0` (placeholder);
- статус: `external_id` / `missing`.

<details>
<summary>100 уникальных SoundId (включая 0)</summary>

```
0
100453270098446
100875250564784
102950967465340
103070413777671
103694509919158
103891858802168
104893912642319
107802990206219
108170003564947
108826304938054
108829215256142
109063788865019
109111453212000
109271916453108
109672964790291
110038112776545
110472153443677
111386799075011
111968057473900
112425129842673
116469951572197
117080488436832
117142006085862
117254868952768
117538999518514
118552616415186
118650283932124
118966333025708
119130361276797
119335622755144
119459637014253
120702843290014
121101150195116
121961501355468
124359469837941
126064991981553
126771271664677
126900540912031
127069544674998
127678151274310
127741270301902
127869408373697
129132087680123
132405267389594
134490176065988
134870011423197
135641024189946
135817247018164
135863205244742
136128007074351
137326052365300
137442724102075
138254150016029
138269694368715
140119436370615
140166597658442
4398922591
70668362401294
71822512786436
72106288979581
73385220105919
73816610680653
74354547170307
74951766704501
75212394985995
75927989927482
75956283560463
76316232803681
77282141223914
77445200551246
77590395823319
79657659240589
79796609578187
80167168732710
80640598091752
81403728020226
81711714879395
82910734577680
83127235161687
83499276629499
86038361899551
86336414771408
86437641456366
87664898648032
89261832542740
89359768853790
9070807695
91424398292363
92509857179495
93253009529028
93278674363509
94900338410088
95197950238273
95253274252111
95726041089111
96071203271536
98232578647671
98299096420910
98906711352509
```
</details>

## 12. Прочие ассеты

| Тип | Ссылок | Уникальных |
|---|---:|---:|
| SurfaceAppearanceTexture (PBR-карты) | 28 734 | 2 030 |
| MeshId | 6 794 | 979 |
| ParticleTexture | 4 239 | 165 |
| SoundId | 248 | 100 |
| AnimationId | 232 | 84 |
| BeamTexture | 196 | 12 |
| LuaAssetRef (из Lua) | 153 | 95 |
| ImageId | 129 | 68 |
| TextureId | 64 | 47 |
| DecalTexture | 43 | 4 |
| TrailTexture | 44 | 2 |
| Unknown | 73 | 2 |

Классы объектов в RBXMX: `MeshPart` 6750, `SurfaceAppearance` 5804, `ParticleEmitter` 1413,
`Sound` 244, `Animation` 232, `Beam` 196, `Decal` 59, `Trail` 45.
`MeshId`/`TextureId`/`SoundId`/`AnimationId` как отдельные XML-поля не встречаются —
используются `Content`-узлы (`MeshContent`, `TextureContent`, `AudioContent`, `AnimationContent`).

## 13. Магазин, валюта, инвентарь, ежедневные награды

Найдены:

- `ShopManager.module.lua` — покупки, цены, скины, эмоции;
- `InventoryManager.module.lua` — инвентарь;
- `PlayerData.module.lua` + `Template` — профиль игрока;
- `ProfileStore` — persistence;
- UI: `StarterGui/UI/.../Currency`, `DailyRewards`, `Shop`, `EmoteWheel`;
- `ArcadeManager`, `EventManager` — ивенты/аркады.

Широкий текстовый поиск дал 97 файлов с shop/price/cost, 23 с currency/coin,
27 с inventory, 4 с daily/reward/login/streak. Это **не** 97 отдельных магазинов:
многие файлы лишь упоминают сущности. Точные точки входа — в `source_inventory.json`
(раздел `systems`).

## 14. Server Managers и Services

`RoundManager`, `MapManager`, `DoorManager`, `CutsceneManager`, `HitboxManager`,
`EventManager`, `EmoteManager`, `AssetManager`, `CharacterManager`, `PlayerManager`,
`ShopManager`, `InventoryManager`, `ArcadeManager`, `AbilityManager`,
`MovementManager`, `StaminaManager`.

Плюс supporting: `ServerUtil`, `PlayerData`, `ProfileStore`, `Template`, `Warp`,
`VFXHandler`, `ClientTweenService`, `ReplicationHandler`, `TagHandler`, `CutsceneHandler`.

## 15. Зависимости ModuleScript

`require()`-связей: **201**. Эвристический резолвер сопоставил **201/201**.
Учитывались алиасы `@self/...`, `@game/...`, относительные `./` и `../`,
суффиксы `.module.lua`, `.server.lua`, `.client.lua`, `.lua`, `init.module.lua`.
Это статическая эвристика, а не гарантия рантайма Roblox.

## 16. Отсутствующие данные

1. **Нет локальных mesh/texture/audio-файлов.** В репозитории только RBXMX-описания
   и `rbxassetid://`-ссылки. Нельзя собрать MDL/VTF/VMT/OGG без экспорта.
2. **Нет BSP/VMF.** Forest и Warehouse — наборы Roblox-моделей, не карты Source.
3. **Нет keyframe-данных анимаций.** В RBXMX лежат `Animation`-объекты с ID,
   а не сами KeyframeSequence; для GMod нужен экспорт из Studio и retarget.
4. **Нет GMod-хитбоксов.** Конфиги дают числовые `Hitbox`-размеры и CFrame,
   но не collision-меши.
5. **Нет UI-разметки, пригодной для GMod.** Roblox GUI нужно перерисовать на Derma/Panel.
6. **Нет материалов Source.** PBR `SurfaceAppearance` (28 734 ссылки) не поддерживается
   стандартным GMod-рендером; нужны VMT/VTF и упрощение.
7. **Нет проверки доступности Roblox ID.** Часть ID может быть приватной/удалённой.
8. **Нет локального аудио.** 99 валидных SoundId требуют легального скачивания/конвертации.
9. **Нет данных о правах.** Лицензия на ассеты и IP Bite by Night требует отдельной проверки.

## 17. Что можно перенести автоматически

- числовые конфиги персонажей (health/speed/stamina/regen/damage/hitbox/cooldowns);
- список карт, дверей, камер, задач, спавнов;
- список способностей и их имена;
- FSM раунда и тайминги;
- таблицы shop/currency/inventory (структуры, не UI);
- список asset id и отчёт о недостающих файлах;
- генерацию Lua-таблиц из CSV/JSON;
- статическую валидацию структуры проекта.

## 18. Что требует Roblox Studio

- экспорт mesh/texture (MeshPart, SurfaceAppearance, Decal);
- экспорт ригов и анимаций;
- проверка/выгрузка звуков;
- камеры и тайминги кат-сцен;
- иерархия карт, дверей, камер, task-объектов;
- эталонные скриншоты UI и VFX.

## 19. Что требует Blender

- очистка и масштабирование мешей;
- retarget анимаций на GMod-скелет;
- LOD и collision-меши;
- экспорт SMD/DMX/FBX;
- подготовка материалов и UV.

## 20. Что требует Hammer++ и компиляции BSP

- планировка Forest и Warehouse;
- геометрия и тригонометрия;
- collision, areaportals, hint/skip;
- spawnpoints, lights, cubemaps;
- nav mesh для ботов;
- упаковка карт в `.bsp`.

## 21. Главные технические риски

1. **Масштаб.** Roblox studs ≠ Source units; карты и персонажи нужно пересчитывать.
2. **Анимации.** 84 ID без keyframe-данных; retarget — самая дорогая часть.
3. **PBR.** `SurfaceAppearance` не имеет прямого аналога в GMod.
4. **Сеть.** Roblox `RemoteEvent`/`Warp` нельзя перенести 1:1; нужен собственный net-слой.
5. **Авторитет.** В Roblox много клиентской логики; в GMod всё критичное должно быть серверным.
6. **UI.** Roblox GUI и GMod Derma — разные парадигмы.
7. **Ассеты.** 40 792 внешних ссылки; часть недоступна, часть требует прав.
8. **Карты.** Две карты — это сотни моделей; BSP-пересборка вручную.
9. **Боты.** Нужна navmesh-навигация, а не прямые векторы, как в legacy-прототипе.
10. **Юридические права.** IP и ассеты Bite by Night — отдельный риск публикации в Workshop.

## 22. Ограничение проверки

Garry's Mod в этом окружении не установлен, Roblox Studio недоступен.
Поэтому аудит и валидация — **только статические**. Ни один вывод не подтверждает
рантайм-поведение gamemode, моделей, анимаций или сетевых сообщений.
