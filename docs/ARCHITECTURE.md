# Архитектура Bite by Night Full Port

## 1. Цели

- Перенести Bite by Night в Garry's Mod как самостоятельный **gamemode**, а не Sandbox-аддон.
- Сохранить legacy-прототип `addon/bite_by_night_proto` как референс, но не загружать его
  одновременно с новым gamemode.
- Сделать сервер авторитетным для урона, способностей, ролей, раунда и экономики.
- Оставить клиенту только ввод, UI, камеру, локальные эффекты и звук.
- Обеспечить одинаковый API способностей для игрока и бота.
- Не использовать внешние Lua-библиотеки и Sandbox-зависимости.

## 2. Дерево модулей

```
addon/bite_by_night/
  addon.json
  gamemodes/bitebynight/
    bitebynight.txt
    gamemode/
      shared.lua                 -- shared bootstrap
      init.lua                   -- server bootstrap
      cl_init.lua                -- client bootstrap
      core/
        sh_enums.lua             -- Phase 0: stable enums/IDs
        sh_config.lua            -- Phase 0: config tables
        sh_loader.lua            -- Phase 0: server include order
        sv_service.lua           -- service registry (planned)
        sh_util.lua              -- pure helpers (planned)
      network/
        sh_net.lua               -- net string registry (planned)
        sv_net.lua               -- server validation (planned)
        cl_net.lua               -- client dispatch (planned)
      round/
        sv_state.lua             -- Phase 0: FSM WAITING/INTERMISSION/ACTIVE/ENDED
        sv_round.lua             -- round orchestration (planned)
        sh_round_config.lua      -- role/team rules (planned)
      characters/
        sh_characters.lua        -- config registry (planned)
        sv_character.lua         -- spawn/loadout/team (planned)
        cl_character.lua         -- local model/camera (planned)
      abilities/
        sh_registry.lua          -- single ability registry (planned)
        sv_ability.lua           -- server execution/cooldowns (planned)
        cl_ability.lua           -- input/prediction (planned)
        <character>/<ability>.lua
      status/
        sh_status.lua            -- effect definitions (planned)
        sv_status.lua            -- authoritative application (planned)
        cl_status.lua            -- local feedback (planned)
      tasks/
        sh_tasks.lua             -- task definitions (planned)
        sv_tasks.lua             -- progress/validation (planned)
        cl_tasks.lua             -- UI/progress (planned)
      maps/
        sh_maps.lua              -- map metadata (planned)
        sv_maps.lua              -- spawns/doors/cameras (planned)
        sv_doors.lua
        sv_cameras.lua
      bots/
        sv_bots.lua              -- bot controller (planned)
        sh_bot_api.lua           -- same ability API (planned)
      ui/
        cl_boot.lua              -- Phase 0: boot overlay
        cl_hud.lua               -- HUD (planned)
        cl_lobby.lua             -- lobby (planned)
        cl_shop.lua              -- shop (planned)
        cl_cams.lua              -- cameras (planned)
        cl_scoreboard.lua        -- score (planned)
      audio/
        sh_audio.lua             -- sound registry (planned)
        sv_audio.lua             -- authoritative cues (planned)
        cl_audio.lua             -- local playback (planned)
      cutscenes/
        sv_cutscene.lua          -- sequences (planned)
        cl_cutscene.lua          -- camera/FOV (planned)
        sh_cutscene_data.lua
      persistence/
        sv_store.lua             -- save/load (planned)
        sh_schema.lua            -- data schema/migrations (planned)
      tests/
        sh_tests.lua             -- pure unit tests (planned)
        sv_tests.lua             -- server integration (planned)
        cl_tests.lua             -- UI smoke tests (planned)
  lua/                           -- optional shared autorun/entities (none in Phase 0)
  materials/ models/ sound/ maps/ resource/ data/ tools/
```

## 3. Правила загрузки

### Server

`init.lua`:

1. `AddCSLuaFile("shared.lua")`, `AddCSLuaFile("cl_init.lua")`, `AddCSLuaFile` для клиентских модулей.
2. `include("shared.lua")` — enums/config.
3. `include("core/sh_loader.lua")` — явный порядок серверных модулей.
4. `hook.Run("BBN.FullPort.ServerReady")`.

### Client

`cl_init.lua`:

1. `include("shared.lua")` — enums/config.
2. `include("ui/cl_boot.lua")`.
3. Клиентские модули подключаются только через `cl_init.lua`/`AddCSLuaFile`.

`shared.lua` защищён от двойного include флагом `BBN.FullPort.SharedLoaded`.

### Legacy isolation

`addon/bite_by_night_proto/lua/autorun/bbn_loader.lua` содержит guard:

```lua
if engine and engine.ActiveGamemode and engine.ActiveGamemode() == "bitebynight" then
    return
end
```

Поэтому старый прототип не грузится внутри нового gamemode. Удалять legacy-папку нельзя:
она остаётся референсом.

## 4. Авторитет и сеть

| Домен | Авторитет | Клиент |
|---|---|---|
| Урон | Server | только отображение |
| Способности | Server | ввод + локальная анимация |
| Роли/команды | Server | отображение |
| Раунд | Server | HUD |
| Двери/камеры/задачи | Server | UI/камера |
| Экономика/инвентарь | Server | UI |
| Движение | Server + клиентская симуляция | ввод |

Правила:

- Клиент **никогда** не присылает урон, цель, роль, цену или результат способности.
- Клиент присылает только намерение: «использовать ability X», «купить item Y», «переключить камеру».
- Сервер проверяет: жив ли игрок, роль, кулдаун, дистанцию, LOS, состояние, цену, владение.
- Каждое `net`-сообщение имеет строковый ID из `BBN.FullPort.Net`.
- Все `util.AddNetworkString` регистрируются один раз в `network/sh_net.lua` (Phase 0 — в `sv_state.lua`).
- Payload ограничен: числа/строки/энты с проверкой `IsValid`.
- Rate limit на клиентские запросы (например, не чаще 10/сек на игрока).

## 5. Раунд как конечный автомат

```
WAITING
  │  минимум игроков
  ▼
INTERMISSION (35s)
  │  выбор карты/ролей
  ▼
ACTIVE (360s, 6 AM / LMS / overtime)
  │  победа/поражение/таймаут
  ▼
ENDED (10s)
  │
  └──► WAITING
```

Phase 0 реализует только FSM и таймеры (`round/sv_state.lua`):

- `BBN.FullPort.Round.SetState(state, reason)` — валидированный переход;
- `BBN.FullPort.Round.GetState()`;
- `BBN.FullPort.Round.GetRemaining()`;
- `hook.Run("BBN.FullPort.StateChanged", old, new, reason)`;
- `bbn_full_state <STATE>` — admin/concommand;
- `bbn_full_status` — текущее состояние.

Боевой раунд, спавн ролей и карты в Phase 0 **не запускаются**.

## 6. Конфигурации персонажей

Конфиги отделены от логики:

- `characters/sh_characters.lua` — реестр `BBN.FullPort.Characters[ID]`;
- поля: `id`, `name`, `team`, `health`, `speed`, `runSpeed`, `stamina`, `regen`,
  `dodges`, `damage`, `hitboxes`, `cooldowns`, `abilities`, `model`, `sounds`;
- значения импортируются из `generated/characters.csv` (Phase 1) и проверяются вручную;
- способности не хранят балансные числа — только ссылки на конфиг;
- клиент получает только безопасный срез конфига (без скрытых статов убийцы).

## 7. Ability registry

Единая точка регистрации:

```lua
BBN.FullPort.Abilities.Register("springtrap_swing", {
    character = "Springtrap",
    cooldown = 1.2,
    server = function(ply, ctx) ... end,
    client = function(ctx) ... end,
    bot = function(bot, ctx) ... end,
})
```

Требования:

- имя уникально; повторная регистрация — ошибка;
- `server` обязателен, `client`/`bot` опциональны;
- сервер вызывает `CanUse(ply, abilityID)` до `server`;
- бот вызывает тот же `CanUse` и `server`, а не отдельную копию логики;
- способность не пишет напрямую в `ply:Health()` — только через `damage` service.

## 8. Status service

Все эффекты `stun`, `slow`, `blind`, `deaf`, `reveal` проходят через один сервис:

```lua
BBN.FullPort.Status.Apply(ply, "stun", duration, source)
BBN.FullPort.Status.Remove(ply, "stun", source)
BBN.FullPort.Status.Has(ply, "stun")
BBN.FullPort.Status.Get(ply)
```

Правила:

- сервер хранит источники и таймеры;
- повторное применение обновляет длительность по явному правилу (refresh/stack/ignore);
- клиент получает только визуальные/звуковые флаги;
- смерть/выход/смена роли очищают все эффекты;
- `stun` блокирует ввод, но не серверную логику раунда.

## 9. Боты

Бот — не отдельная система способностей, а контроллер, который:

1. выбирает цель по роли/видимости/дистанции;
2. вызывает `Abilities.CanUse` и `Abilities.Execute` с `isBot = true`;
3. использует navmesh (`navmesh.GetNearestNavArea`) для перемещения;
4. не имеет клиентского HUD и не получает скрытые данные;
5. подчиняется тем же кулдаунам и status-эффектам.

Legacy-бот из прототипа использует прямые векторы и не подходит для финальной версии.

## 10. UI

- Только Derma/Panel/Surface, без Roblox GUI.
- Клиент не хранит авторитетные значения: здоровье, патроны, деньги, роли приходят с сервера.
- HUD обновляется по net-событиям, а не опросом сервера каждый кадр.
- Камера безопасности — отдельный режим с серверной валидацией дистанции/роли.
- Все шрифты и материалы — локальные, без `http.Fetch`.

## 11. Аудио и VFX

- Звуки: `sound/` + `audio/sh_audio.lua` (реестр), `sv_audio` (кью), `cl_audio` (проигрывание).
- Chase music: отдельный канал, приоритет, плавное затухание, запрет наложения.
- VFX: `effects/` + `vfx/`; параметры эффектов в конфиге, а не в способности.
- Roblox `ParticleEmitter`/`Beam`/`Trail` не переносятся 1:1; воссоздаются вручную.

## 12. Persistence

- `persistence/sh_schema.lua` — версия схемы и миграции.
- `persistence/sv_store.lua` — атомарное сохранение (tmp + rename), backup, обработка ошибок.
- Данные: валюта, инвентарь, скины, эмоции, статистика, настройки.
- Никаких внешних Lua-библиотек; только `file`/`util`/`sql` (если доступен) или JSON.
- Валидация на сервере: клиент не присылает баланс.

## 13. Тесты

`gamemode/tests/`:

- `sh_tests.lua` — чистые функции (FSM, конфиги, статусы, цены);
- `sv_tests.lua` — серверные сценарии (роли, урон, кулдауны, сохранение);
- `cl_tests.lua` — smoke-тесты UI и net-диспетчера.

Также:

- `tools/validate_project.py` — статическая проверка структуры;
- `tools/audit_source.py` — аудит исходников;
- `tools/build_full_port.ps1` — сборка ZIP.

Статическая валидация **не** заменяет запуск GMod.

## 14. Запреты

- Не использовать Sandbox-функции (`sandbox.*`, `player_manager` из Sandbox) — только базовый GMod API.
- Не подключать внешние Lua-библиотеки (`require` запрещён).
- Не копировать `.rbxmx/.rbxm/.rbxl` в финальный аддон.
- Не создавать пустые `.mdl/.vtf/.vmt/.bsp` как «заглушки».
- Не переносить клиентскую логику Roblox в клиент GMod без серверной проверки.
- Не загружать legacy-прототип одновременно с `bitebynight`.

## 15. Phase 0: что уже работает

- `gamemode bitebynight` запускается на `gm_construct`.
- Загружаются `shared.lua`, `init.lua`, `cl_init.lua`.
- Работают `WAITING`, `INTERMISSION`, `ACTIVE`, `ENDED`.
- На экране — «Bite by Night Full Port» и текущее состояние.
- Боевой раунд не запускается.
- Нет Lua-ошибок при загрузке (статическая проверка; рантайм не проверялся).
- Legacy-прототип не грузится внутри нового gamemode.
