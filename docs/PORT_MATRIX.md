# Матрица порта Bite by Night → Garry's Mod

Статусы:

- **Scaffold** — каркас уже создан в Phase 0;
- **Audit** — исходники изучены, кода порта ещё нет;
- **Planned** — запланировано, есть целевой путь;
- **Blocked** — нужен внешний этап (Roblox Studio / Blender / Hammer++ / ассеты);
- **Manual** — автоматический перенос невозможен или небезопасен.

Целевые пути указаны относительно
`addon/bite_by_night/gamemodes/bitebynight/gamemode/`.

| Категория | Source path | GMod target path | Status | Dependencies | Automatic / Manual | Acceptance criteria |
|---|---|---|---|---|---|---|
| **Core** | `scripts/ServerScriptService/ServerStartup.server.lua`, `ReplicatedStorage/Modules/Warp`, `ProfileStore`, `ToolKit` | `core/`, `network/` | Scaffold | — | Manual | Gamemode загружается, `BBN.FullPort` инициализирован, нет Lua-ошибок, сервис-реестр доступен обоим realm. |
| **Rounds** | `ServerStorage/Modules/Managers/RoundManager.module.lua` | `round/sv_state.lua`, `round/sv_round.lua` | Scaffold (FSM) | Core | Manual | Переходы `WAITING → INTERMISSION → ACTIVE → ENDED → WAITING`, сервер авторитетен, боевой раунд ещё не запускается. |
| **Lobby** | `StarterGui/UI`, `RoundManager` (INTERMISSION) | `ui/cl_lobby.lua`, `round/sv_lobby.lua` | Planned | Rounds, Persistence | Manual | Лобби с игроками, ready-состоянием, выбором карты; сервер не принимает клиентские решения. |
| **Characters** | `ReplicatedStorage/Characters/**/Configuration.module.lua`, `CharacterManager` | `characters/sh_*.lua`, `characters/sv_character.lua` | Audit | Core | Manual (конфиги — auto-gen) | 3 убийцы и 4 игровых класса выживших спавнятся с корректными health/speed/stamina. |
| **Abilities** | `ServerStorage/Modules/Abilities/**` | `abilities/registry.lua`, `abilities/*` | Audit | Characters, Network | Manual | Единый registry, серверная валидация, кулдауны, одинаковый API для игрока и бота. |
| **Damage** | `Configuration.module.lua` (`Damage`), `HitboxManager` | `damage/sv_damage.lua` | Planned | Abilities, Status | Manual | Урон считается только на сервере, клиент не может задать цель/урон, есть логи. |
| **Hitboxes** | `HitboxManager.module.lua`, `Hitbox` в конфигах | `hitboxes/sv_hitbox.lua` | Planned | Characters | Manual | Box-trace соответствует `Size/CFrame` из конфига, есть debug-overlay. |
| **Status effects** | `stun/slow/blind/deaf/reveal` в способностях | `status/sv_status.lua` | Planned | Core | Manual | Один status-service, правила стакинга, синхронизация на клиент, снятие по таймеру. |
| **Tasks** | `ReplicatedStorage/Tasks/FuseBox`, `Tasks/Generator` | `tasks/sv_tasks.lua`, `tasks/sh_tasks.lua` | Planned | Maps, Network | Manual | FuseBox и Generator имеют прогресс, синхронизацию, завершение и влияние на победу. |
| **Maps** | `models/ServerStorage/Assets/Maps/Forest`, `Warehouse` | `maps/*.bsp`, `maps/sh_*.lua` | Blocked | Hammer++ | Manual | Forest и Warehouse собраны в BSP, есть spawnpoints, lighting, collision, cubemaps. |
| **Doors** | `DoorManager.module.lua`, `Maps/*/Doors/*.rbxmx` | `maps/sv_doors.lua` | Planned | Maps | Manual | Двери открываются/закрываются, блокируются, проигрывают звук, состояние синхронизировано. |
| **Cameras** | `Abilities/Security Guard/Cams.module.lua`, `Maps/*/Cameras` | `maps/sv_cameras.lua`, `ui/cl_cams.lua` | Planned | Maps, UI | Manual | Список камер, переключение, просмотр только Security Guard, выход по клавише. |
| **UI** | `StarterGui/UI/**` | `ui/cl_*.lua` | Scaffold (boot) | Core | Manual | HUD, лобби, магазин, счёт, камеры; ни одного Roblox GUI-объекта. |
| **Audio** | `SoundId` в `Sound`/Lua | `sound/`, `audio/sh_audio.lua` | Blocked | Asset export | Manual | OGG/WAV лежат в `sound/`, 3D-звуки, каналы, громкость, без внешних библиотек. |
| **Chase music** | звуковые ссылки в раунде/способностях | `audio/sv_chase_music.lua` | Blocked | Audio | Manual | Музыка включается по состоянию/дистанции, плавно затухает, не наслаивается. |
| **VFX** | `ParticleEmitter`, `Beam`, `Trail`, Decal-текстуры | `vfx/`, `effects/*.lua` | Blocked | Texture export | Manual | Ключевые эффекты воссозданы GMod-партиклами/beam/trail, производительность в норме. |
| **Cutscenes** | `ServerStorage/Modules/Managers/CutsceneManager.module.lua`, `Modules/Cutscenes/FOV` | `cutscenes/sv_cutscene.lua`, `cutscenes/*` | Planned | Maps, Cameras, Animations | Manual | Intro/outro/killcam, пропуск, серверная синхронизация, без блокировки раунда навсегда. |
| **Animations** | 84 `AnimationId`, рИги в RBXMX | `models/player/*.mdl`, `animations/` | Blocked | Roblox Studio, Blender | Manual | idle/walk/run/attack/death для каждого персонажа, корректный скелет и веса. |
| **Bots** | Roblox AI не найден; legacy `addon/bite_by_night_proto/lua/bbn/sv_bots.lua` | `bots/sv_bots.lua` | Planned | Abilities, Maps (nav) | Manual | Бот использует тот же ability API, ходит по navmesh, играет одиночный раунд. |
| **Inventory** | `InventoryManager.module.lua` | `inventory/sv_inventory.lua` | Planned | Persistence | Manual | Предметы, слоты, сохранение/загрузка, серверная валидация. |
| **Shop** | `ShopManager.module.lua`, `StarterGui/UI/.../Shop` | `shop/sv_shop.lua`, `ui/cl_shop.lua` | Planned | Inventory, Persistence | Manual | Каталог, цены, атомарная покупка, защита от повторной выдачи. |
| **Skins** | `ReplicatedStorage/UniqueSkins`, `models/ReplicatedStorage/UniqueSkins` | `skins/sh_skins.lua`, `models/` | Blocked | Characters, Models | Manual | Скин применяется, владение проверяется, статы не меняются. |
| **Emotes** | `ReplicatedStorage/Modules/Emotes` | `emotes/sh_emotes.lua`, `animations/` | Planned | Animations | Manual | Колесо эмоций, проигрывание, отмена при движении, серверная валидация. |
| **Persistence** | `ProfileStore`, `PlayerData`, `Template` | `persistence/sv_store.lua` | Planned | Core | Manual | Save/load, миграции, обработка повреждённых данных, без внешних Lua-библиотек. |
| **Workshop packaging** | `addon/` | `addon/bite_by_night`, `bite_by_night_full_port.zip` | Scaffold | All | Manual | `addon.json` валиден, ZIP собирается, legacy/Roblox/generated исключены, аддон загружается. |

## Критические зависимости между категориями

```
Core
 ├─ Network
 ├─ Rounds ── Lobby
 ├─ Characters ── Abilities ── Damage ── Hitboxes
 │                              └─ Status
 ├─ Maps ── Doors
 │        ├─ Cameras ── UI
 │        └─ Tasks
 ├─ Audio ── Chase music
 ├─ VFX
 ├─ Animations ── Emotes
 │              └─ Cutscenes
 ├─ Persistence ── Inventory ── Shop ── Skins
 └─ Bots (Abilities + Maps/nav)
```

## Ближайший порядок работ (после Phase 0)

1. Network-слой и сервис-реестр (Core/Network).
2. Полный FSM раунда без боевой логики (Rounds).
3. Конфиги персонажей из `characters.csv` (Characters, auto-gen + review).
4. Ability registry и 1–2 способности-эталона (Abilities/Damage/Hitboxes).
5. Status-service (Status).
6. Одна тестовая карта-арена в Hammer++ (Maps/Doors/Cameras).
7. UI-каркас HUD и лобби (UI).
8. Только после этого — ассеты, анимации, звук, VFX.
