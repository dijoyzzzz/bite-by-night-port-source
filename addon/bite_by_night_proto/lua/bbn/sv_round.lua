-- Bite by Night: Prototype - server round system, roles, movement and abilities

BBN = BBN or {}

local CFG = BBN.Config
local STATE = BBN.State
local ROLE = BBN.Role

BBN.RoundState = STATE.WAITING
BBN.TimeLeft = 0
BBN.RoundNumber = 0
BBN.Winner = nil
BBN.WinnerMessage = ""
BBN.RoundPlayers = {}
BBN.SpawnAssignments = {}

local function sendNotice(ply, text, duration)
    duration = duration or 4
    if IsValid(ply) then
        ply:ChatPrint("[BBN] " .. text)
        if not ply:IsBot() then
            net.Start("BBN_Notice")
            net.WriteString(text)
            net.WriteFloat(duration)
            net.Send(ply)
        end
    else
        for _, target in ipairs(player.GetAll()) do
            target:ChatPrint("[BBN] " .. text)
        end
        net.Start("BBN_Notice")
        net.WriteString(text)
        net.WriteFloat(duration)
        net.Broadcast()
    end
end

BBN.Notify = sendNotice

function BBN.NotifyAll(text, duration)
    sendNotice(nil, text, duration)
end

local function clearTraps()
    for _, ent in ipairs(ents.FindByClass("bbn_beartrap")) do
        if IsValid(ent) then ent:Remove() end
    end
end

local function broadcastState()
    net.Start("BBN_State")
    net.WriteString(BBN.RoundState)
    net.WriteUInt(math.max(0, math.floor(BBN.TimeLeft + 0.5)), 16)
    net.WriteString(BBN.WinnerMessage or "")
    net.WriteUInt(math.max(0, math.floor(BBN.RoundNumber or 0)), 16)
    net.Broadcast()
end

function BBN.FindKiller()
    for ply, role in pairs(BBN.RoundPlayers) do
        if role == ROLE.KILLER and BBN.IsAlive(ply) and not ply.BBNDead then
            return ply
        end
    end
end

function BBN.ClearStun(ply)
    if not IsValid(ply) then return end
    ply.BBNStunUntil = nil
    ply:SetNWBool("BBN_Stunned", false)
    if ply:Alive() then ply:SetJumpPower(200) end
end

function BBN.ApplyStun(ply, duration)
    if not BBN.IsAlive(ply) or not duration or duration <= 0 then return end
    local untilTime = CurTime() + duration
    if not ply.BBNStunUntil or untilTime > ply.BBNStunUntil then
        ply.BBNStunUntil = untilTime
    end
    ply:SetNWBool("BBN_Stunned", true)
    ply:SetNWBool("BBN_Sprinting", false)
    ply:SetJumpPower(0)
    ply:SetWalkSpeed(0)
    ply:SetRunSpeed(0)
    ply:SetSlowWalkSpeed(0)
    ply:SetCrouchedWalkSpeed(0)

    timer.Simple(duration + 0.05, function()
        if not IsValid(ply) then return end
        if ply.BBNStunUntil and CurTime() >= ply.BBNStunUntil then
            ply.BBNStunUntil = nil
            ply:SetNWBool("BBN_Stunned", false)
            if ply:Alive() then ply:SetJumpPower(200) end
            BBN.UpdateMovement(ply)
        end
    end)
end

function BBN.ApplySlow(ply, duration, speed)
    if not BBN.IsAlive(ply) or not duration or duration <= 0 then return end
    ply.BBNSlowUntil = math.max(ply.BBNSlowUntil or 0, CurTime() + duration)
    ply.BBNSlowSpeed = speed or 80
end

function BBN.GetSpawnPositions()
    local raw = {}
    local classes = {
        "info_player_start",
        "info_player_deathmatch",
        "info_player_combine",
        "info_player_rebel"
    }

    for _, class in ipairs(classes) do
        for _, ent in ipairs(ents.FindByClass(class)) do
            if IsValid(ent) then table.insert(raw, ent:GetPos()) end
        end
    end

    local positions = {}
    for _, pos in ipairs(raw) do
        local duplicate = false
        for _, other in ipairs(positions) do
            if pos:DistToSqr(other) < 4096 then
                duplicate = true
                break
            end
        end
        if not duplicate then table.insert(positions, pos) end
    end

    if #positions >= 2 then return positions end

    local fallback = {}
    local center = Vector(0, 0, 0)
    for i = 1, 8 do
        local angle = math.rad((i - 1) * 45)
        local startPos = center + Vector(math.cos(angle) * 700, math.sin(angle) * 700, 1200)
        local tr = util.TraceLine({
            start = startPos,
            endpos = startPos - Vector(0, 0, 2400),
            mask = MASK_SOLID_BRUSHONLY
        })
        if tr.Hit then table.insert(fallback, tr.HitPos + Vector(0, 0, 36)) end
    end

    if #fallback >= 2 then return fallback end
    return { Vector(0, 0, 100), Vector(256, 256, 100) }
end

function BBN.PlaceAtSpawn(ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local pos = BBN.SpawnAssignments[ply]
    if not pos then return end
    ply:SetPos(pos + Vector(0, 0, 8))
    ply:SetVelocity(Vector(0, 0, 0))
    ply:SetEyeAngles(Angle(0, math.random(0, 359), 0))
end

function BBN.ApplyRoleLoadout(ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local role = BBN.RoundPlayers[ply]
    local cfg = BBN.GetConfigForRole(role)
    if not cfg then return end

    ply.BBNRole = role
    ply.BBNDead = false
    ply.BBNStunUntil = nil
    ply.BBNSlowUntil = nil
    ply.BBNStamina = cfg.Stamina
    ply.BBNCamReady = 0
    ply.BBNTaserCooldown = 0
    ply.BBNNextSwing = 0
    ply.BBNNextTrap = 0
    ply:SetNWFloat("BBN_TaserReady", 0)
    ply:SetNWString("BBN_Role", role)
    ply:SetNWString("BBN_RoleName", cfg.Name)
    ply:SetNWBool("BBN_Stunned", false)
    ply:SetNWBool("BBN_Sprinting", false)
    ply:SetNWInt("BBN_Stamina", cfg.Stamina)
    ply:SetNWInt("BBN_StaminaMax", cfg.Stamina)

    if role == ROLE.KILLER then
        ply:SetModel(CFG.Models.Springtrap)
    else
        ply:SetModel(CFG.Models.SecurityGuard)
    end

    ply:SetMaxHealth(cfg.HP)
    ply:SetHealth(cfg.HP)
    ply:SetArmor(0)
    ply:StripWeapons()

    ply:SetWalkSpeed(cfg.WalkSpeed)
    ply:SetRunSpeed(cfg.RunSpeed)
    ply:SetSlowWalkSpeed(cfg.WalkSpeed)
    ply:SetCrouchedWalkSpeed(cfg.WalkSpeed)
    ply:SetJumpPower(200)

    if role == ROLE.KILLER then
        ply:Give("weapon_bbn_springtrap")
    else
        ply:Give("weapon_bbn_taser")
    end

    timer.Simple(0.1, function()
        if not IsValid(ply) or not ply:Alive() then return end
        local weaponClass = role == ROLE.KILLER and "weapon_bbn_springtrap" or "weapon_bbn_taser"
        if ply:HasWeapon(weaponClass) then ply:SelectWeapon(weaponClass) end
    end)
end

function BBN.MakeSpectator(ply)
    if not IsValid(ply) then return end
    if BBN.GetRole(ply) == ROLE.SPECTATOR and ply.BBNDead then return end

    ply.BBNRole = ROLE.SPECTATOR
    ply.BBNDead = true
    ply.BBNStunUntil = nil
    ply.BBNSlowUntil = nil
    ply:SetNWString("BBN_Role", ROLE.SPECTATOR)
    ply:SetNWString("BBN_RoleName", "Spectator")
    ply:SetNWBool("BBN_Stunned", false)
    ply:SetNWBool("BBN_Sprinting", false)
    ply:StripWeapons()

    if ply:Alive() then ply:KillSilent() end
    ply:Spectate(OBS_MODE_ROAMING)
    BBN.Notify(ply, "Раунд уже идёт. Вы наблюдаете.", 5)
end

local function resetPlayer(ply)
    if not IsValid(ply) then return end

    ply.BBNRole = nil
    ply.BBNDead = false
    ply.BBNStunUntil = nil
    ply.BBNSlowUntil = nil
    ply.BBNStamina = 100
    ply.BBNCamReady = 0
    ply.BBNTaserCooldown = 0
    ply.BBNNextSwing = 0
    ply.BBNNextTrap = 0
    ply:SetNWString("BBN_Role", "")
    ply:SetNWString("BBN_RoleName", "")
    ply:SetNWBool("BBN_Stunned", false)
    ply:SetNWBool("BBN_Sprinting", false)
    ply:SetNWInt("BBN_Stamina", 100)
    ply:SetNWInt("BBN_StaminaMax", 100)
    ply:SetNWFloat("BBN_TaserReady", 0)
    ply:StripWeapons()
    ply:UnSpectate()

    if not ply:Alive() then ply:Spawn() end

    local model = "models/player/kleiner.mdl"
    if player_manager and player_manager.TranslatePlayerModel then
        local ok, translated = pcall(player_manager.TranslatePlayerModel, ply:GetInfo("cl_playermodel"))
        if ok and isstring(translated) and translated ~= "" then model = translated end
    end
    ply:SetModel(model)

    ply:SetMaxHealth(100)
    ply:SetHealth(100)
    ply:SetArmor(0)
    ply:SetWalkSpeed(200)
    ply:SetRunSpeed(400)
    ply:SetSlowWalkSpeed(100)
    ply:SetCrouchedWalkSpeed(80)
    ply:SetJumpPower(200)
end

function BBN.ResetToWaiting()
    clearTraps()
    BBN.RoundState = STATE.WAITING
    BBN.TimeLeft = 0
    BBN.Winner = nil
    BBN.WinnerMessage = ""
    BBN.RoundPlayers = {}
    BBN.SpawnAssignments = {}

    for _, ply in ipairs(player.GetAll()) do
        resetPlayer(ply)
    end

    broadcastState()
end

function BBN.StartRound(initiator, forcedHumanRole)
    -- bbn_startbot вызывает BBN.StartRound(humanRole)
    if isstring(initiator) then
        forcedHumanRole = initiator
        initiator = nil
    end

    if BBN.RoundState ~= STATE.WAITING then
        BBN.Notify(initiator, "Раунд уже идёт. Используйте bbn_stop для остановки.", 4)
        return false
    end

    local players = {}
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:IsPlayer() then
            table.insert(players, ply)
        end
    end

    local humans = player.GetHumans()
    local minPlayers = math.max(2, CFG.MinPlayers or 2)

    if #players < minPlayers or #humans < 1 then
        BBN.Notify(initiator, string.format(
            "Нужно минимум %d участника (люди или боты) и хотя бы 1 человек (сейчас участников: %d, людей: %d).",
            minPlayers, #players, #humans), 6)
        return false
    end

    local killer

    if (forcedHumanRole == ROLE.KILLER or forcedHumanRole == ROLE.SURVIVOR) and #humans == 1 then
        local human = humans[1]
        local opposite

        for _, ply in ipairs(players) do
            if ply ~= human and ply:IsBot() then
                opposite = ply
                break
            end
        end

        if not opposite then
            for _, ply in ipairs(players) do
                if ply ~= human then
                    opposite = ply
                    break
                end
            end
        end

        if forcedHumanRole == ROLE.KILLER then
            killer = human
        else
            killer = opposite
        end
    else
        killer = players[math.random(#players)]
    end

    if not IsValid(killer) then
        BBN.Notify(initiator, "Не удалось выбрать убийцу.", 4)
        return false
    end

    BBN.RoundNumber = (BBN.RoundNumber or 0) + 1
    BBN.RoundState = STATE.STARTING
    BBN.TimeLeft = CFG.StartDelay
    BBN.Winner = nil
    BBN.WinnerMessage = ""
    BBN.RoundPlayers = {}
    BBN.SpawnAssignments = {}

    local survivorCount = 0
    for _, ply in ipairs(players) do
        local role = ply == killer and ROLE.KILLER or ROLE.SURVIVOR
        local cfg = BBN.GetConfigForRole(role)
        if role == ROLE.SURVIVOR then survivorCount = survivorCount + 1 end
        BBN.RoundPlayers[ply] = role
        ply.BBNRole = role
        ply.BBNDead = false
        ply.BBNStunUntil = nil
        ply.BBNSlowUntil = nil
        ply.BBNStamina = cfg.Stamina
        ply:StripWeapons()
        ply:SetNWString("BBN_Role", role)
        ply:SetNWString("BBN_RoleName", cfg.Name)
        ply:SetNWInt("BBN_Stamina", cfg.Stamina)
        ply:SetNWInt("BBN_StaminaMax", cfg.Stamina)
        ply:SetNWBool("BBN_Stunned", false)
        ply:SetNWBool("BBN_Sprinting", false)
    end

    BBN.NotifyAll(string.format("Раунд #%d: Springtrap — %s. Выживших: %d. Старт через %d сек.",
        BBN.RoundNumber, killer:Nick(), survivorCount, CFG.StartDelay), 6)
    if not killer:IsBot() then
        BBN.Notify(killer, "Вы — SPRINGTRAP. ЛКМ: удар, ПКМ: капкан. Shift: бег.", 7)
    end

    for _, ply in ipairs(players) do
        if BBN.RoundPlayers[ply] == ROLE.SURVIVOR and not ply:IsBot() then
            BBN.Notify(ply, "Вы — SECURITY GUARD. ЛКМ: тазер (удерживайте), R: камеры. Shift: бег.", 7)
        end
    end

    broadcastState()
    return true
end

function BBN.BeginActive()
    if BBN.RoundState ~= STATE.STARTING then return end

    BBN.RoundState = STATE.ACTIVE
    BBN.TimeLeft = CFG.RoundTime
    BBN.Winner = nil
    BBN.WinnerMessage = ""

    local points = BBN.GetSpawnPositions()
    local killer = nil
    for ply, role in pairs(BBN.RoundPlayers) do
        if role == ROLE.KILLER then
            killer = ply
            break
        end
    end
    local killerIndex = math.random(#points)
    local killerSpawn = points[killerIndex]

    if IsValid(killer) then BBN.SpawnAssignments[killer] = killerSpawn end

    local others = {}
    for i, pos in ipairs(points) do
        if i ~= killerIndex then table.insert(others, pos) end
    end
    if #others == 0 then others = { killerSpawn + Vector(300, 0, 0) } end
    table.sort(others, function(a, b)
        return a:DistToSqr(killerSpawn) > b:DistToSqr(killerSpawn)
    end)

    local survivorIndex = 1
    for ply, role in pairs(BBN.RoundPlayers) do
        if role == ROLE.SURVIVOR then
            BBN.SpawnAssignments[ply] = others[((survivorIndex - 1) % #others) + 1]
            survivorIndex = survivorIndex + 1
        end
    end

    for ply, _ in pairs(BBN.RoundPlayers) do
        if IsValid(ply) then
            ply.BBNDead = false
            ply.BBNRole = BBN.RoundPlayers[ply]
            ply:UnSpectate()
            ply:Spawn()
        end
    end

    timer.Simple(0.35, function()
        for ply, _ in pairs(BBN.RoundPlayers) do
            if IsValid(ply) and ply:Alive() then
                BBN.ApplyRoleLoadout(ply)
                BBN.PlaceAtSpawn(ply)
            end
        end
    end)

    BBN.NotifyAll("Раунд начался! Springtrap охотится. Продержитесь 300 секунд.", 6)
    broadcastState()
end

function BBN.EndRound(winner, message)
    if BBN.RoundState ~= STATE.ACTIVE then return end

    clearTraps()
    BBN.RoundState = STATE.ENDED
    BBN.TimeLeft = CFG.EndDelay
    BBN.Winner = winner
    BBN.WinnerMessage = message or "Раунд окончен."
    BBN.NotifyAll(BBN.WinnerMessage, CFG.EndDelay)
    broadcastState()
end

function BBN.EvaluateRound()
    if BBN.RoundState ~= STATE.ACTIVE then return end

    local killerAlive = false
    local survivorsAlive = 0
    local participants = 0

    for ply, role in pairs(BBN.RoundPlayers) do
        if IsValid(ply) then
            participants = participants + 1
            if role == ROLE.KILLER then
                if BBN.IsAlive(ply) and not ply.BBNDead then killerAlive = true end
            elseif role == ROLE.SURVIVOR then
                if BBN.IsAlive(ply) and not ply.BBNDead then survivorsAlive = survivorsAlive + 1 end
            end
        end
    end

    if participants == 0 then
        BBN.ResetToWaiting()
    elseif not killerAlive then
        BBN.EndRound("survivors", "Выжившие победили! Springtrap уничтожен.")
    elseif survivorsAlive <= 0 then
        BBN.EndRound("killer", "Springtrap победил! Все выжившие мертвы.")
    end
end

function BBN.UseCameras(ply)
    if not IsValid(ply) then return end
    if ply.BBNStunUntil and CurTime() < ply.BBNStunUntil then
        BBN.Notify(ply, "Вы оглушены и не можете использовать камеры.", 3)
        return
    end
    if BBN.RoundState ~= STATE.ACTIVE then
        BBN.Notify(ply, "Камеры доступны только во время раунда.", 3)
        return
    end
    if BBN.GetRole(ply) ~= ROLE.SURVIVOR or not BBN.IsAlive(ply) then
        BBN.Notify(ply, "Камеры доступны только живому Security Guard.", 3)
        return
    end
    if (ply.BBNCamReady or 0) > CurTime() then
        BBN.Notify(ply, string.format("Камеры перезаряжаются: %.0f сек.", ply.BBNCamReady - CurTime()), 3)
        return
    end

    local killer = BBN.FindKiller()
    if not IsValid(killer) then
        BBN.Notify(ply, "Камеры не нашли сигнал.", 3)
        return
    end

    local targets = {}
    for target, role in pairs(BBN.RoundPlayers) do
        if role == ROLE.SURVIVOR and IsValid(target) and BBN.IsAlive(target) and not target.BBNDead then
            table.insert(targets, target)
        end
    end
    if #targets == 0 then return end

    ply.BBNCamReady = CurTime() + CFG.Cameras.Cooldown

    net.Start("BBN_Reveal")
    net.WriteVector(killer:GetPos() + Vector(0, 0, 60))
    net.WriteFloat(CFG.Cameras.RevealDuration)
    net.WriteString(CFG.Killer.Name)
    net.Send(targets)

    for _, target in ipairs(targets) do
        BBN.Notify(target, string.format("КАМЕРЫ: %s обнаружен на %d сек.", CFG.Killer.Name, CFG.Cameras.RevealDuration), 5)
    end
end

function BBN.SpringtrapSwing(ply)
    if not IsValid(ply) or BBN.RoundState ~= STATE.ACTIVE then return end
    if BBN.GetRole(ply) ~= ROLE.KILLER or not BBN.IsAlive(ply) then return end
    if ply.BBNStunUntil and CurTime() < ply.BBNStunUntil then return end
    if (ply.BBNNextSwing or 0) > CurTime() then return end
    ply.BBNNextSwing = CurTime() + CFG.Killer.SwingCooldown

    local eyePos = ply:GetShootPos()
    local aim = ply:GetAimVector()
    local bestTarget = nil
    local bestDistance = nil
    local cosArc = math.cos(math.rad(CFG.Killer.SwingArc))

    for _, target in ipairs(player.GetAll()) do
        if target ~= ply and BBN.GetRole(target) == ROLE.SURVIVOR
            and BBN.IsAlive(target) and not target.BBNDead then
            local targetPos = target:GetPos() + Vector(0, 0, 40)
            local delta = targetPos - eyePos
            local distance = delta:Length()
            if distance > 0 and distance <= CFG.Killer.SwingRange then
                local dot = aim:Dot(delta:GetNormalized())
                if dot >= cosArc then
                    local tr = util.TraceLine({
                        start = eyePos,
                        endpos = targetPos,
                        filter = ply,
                        mask = MASK_SOLID
                    })
                    if not tr.Hit or tr.Entity == target then
                        if not bestDistance or distance < bestDistance then
                            bestTarget = target
                            bestDistance = distance
                        end
                    end
                end
            end
        end
    end

    sound.Play("Weapon_Crowbar.Single", ply:GetPos(), 75, 100, 1)
    ply:ViewPunch(Angle(-4, math.random(-2, 2), 0))

    if IsValid(bestTarget) then
        bestTarget:TakeDamage(CFG.Killer.SwingDamage, ply, ply:GetActiveWeapon())
        BBN.Notify(ply, string.format("Удар: %d урона.", CFG.Killer.SwingDamage), 2)
        if BBN.IsAlive(bestTarget) then
            bestTarget:SetVelocity(aim * 180 + Vector(0, 0, 80))
        end
    end
end

function BBN.PlaceTrap(ply)
    if not IsValid(ply) or BBN.RoundState ~= STATE.ACTIVE then return end
    if BBN.GetRole(ply) ~= ROLE.KILLER or not BBN.IsAlive(ply) then return end
    if ply.BBNStunUntil and CurTime() < ply.BBNStunUntil then return end
    if (ply.BBNNextTrap or 0) > CurTime() then return end

    local trapCount = 0
    for _, ent in ipairs(ents.FindByClass("bbn_beartrap")) do
        if IsValid(ent) and ent.GetTrapOwner and ent:GetTrapOwner() == ply then
            trapCount = trapCount + 1
        end
    end
    if trapCount >= CFG.Killer.MaxTraps then
        BBN.Notify(ply, string.format("Максимум капканов: %d.", CFG.Killer.MaxTraps), 3)
        return
    end

    local aim = ply:GetAimVector()
    local flat = Vector(aim.x, aim.y, 0)
    if flat:Length() < 1 then flat = ply:GetForward() end
    flat:Normalize()

    local startPos = ply:GetPos() + flat * 70 + Vector(0, 0, 48)
    local tr = util.TraceLine({
        start = startPos,
        endpos = startPos - Vector(0, 0, 180),
        filter = ply,
        mask = MASK_SOLID
    })
    if not tr.Hit or tr.HitNormal.z < 0.55 then
        BBN.Notify(ply, "Капкан нужно ставить на ровную поверхность.", 3)
        return
    end

    local trap = ents.Create("bbn_beartrap")
    if not IsValid(trap) then return end

    trap:SetPos(tr.HitPos + Vector(0, 0, 3))
    trap:SetAngles(Angle(0, ply:EyeAngles().y, 0))
    trap:SetTrapOwner(ply)
    trap:Spawn()

    ply.BBNNextTrap = CurTime() + CFG.Killer.TrapCooldown
    sound.Play("buttons/blip1.wav", trap:GetPos(), 70, 100, 1)
    BBN.Notify(ply, string.format("Капкан установлен (%d/%d).", trapCount + 1, CFG.Killer.MaxTraps), 3)
end

function BBN.UpdateMovement(ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local role = BBN.GetRole(ply)
    local cfg = BBN.GetConfigForRole(role)
    if not cfg then return end

    local stunned = ply.BBNStunUntil and CurTime() < ply.BBNStunUntil
    if not stunned and ply.BBNStunUntil then
        ply.BBNStunUntil = nil
        ply:SetNWBool("BBN_Stunned", false)
        ply:SetJumpPower(200)
    end

    if stunned then
        ply:SetWalkSpeed(0)
        ply:SetRunSpeed(0)
        ply:SetSlowWalkSpeed(0)
        ply:SetCrouchedWalkSpeed(0)
        ply:SetNWBool("BBN_Sprinting", false)
        return
    end

    local stamina = ply.BBNStamina or cfg.Stamina
    local moving = ply:GetVelocity():Length2D() > 10
    local wantSprint = moving and ply:KeyDown(IN_SPEED) and stamina > 0
    local speed = wantSprint and cfg.RunSpeed or cfg.WalkSpeed

    if ply.BBNSlowUntil and CurTime() < ply.BBNSlowUntil then
        speed = math.min(speed, ply.BBNSlowSpeed or 80)
    end

    ply:SetWalkSpeed(speed)
    ply:SetRunSpeed(speed)
    ply:SetSlowWalkSpeed(speed)
    ply:SetCrouchedWalkSpeed(speed)
    ply:SetJumpPower(200)

    if wantSprint then
        stamina = math.max(0, stamina - cfg.StaminaDrain * 0.1)
    else
        stamina = math.min(cfg.Stamina, stamina + cfg.StaminaRegen * 0.1)
    end
    ply.BBNStamina = stamina

    local displayStamina = math.floor(stamina + 0.5)
    if ply:GetNWInt("BBN_Stamina", -1) ~= displayStamina then
        ply:SetNWInt("BBN_Stamina", displayStamina)
    end
    ply:SetNWBool("BBN_Sprinting", wantSprint)
end

hook.Add("PlayerInitialSpawn", "BBN_PlayerInitialSpawn", function(ply)
    ply.BBNStamina = 100
    ply.BBNDead = false
    ply:SetNWInt("BBN_Stamina", 100)
    ply:SetNWInt("BBN_StaminaMax", 100)
    ply:SetNWBool("BBN_Stunned", false)
    ply:SetNWBool("BBN_Sprinting", false)
    ply:SetNWString("BBN_Role", "")
    ply:SetNWString("BBN_RoleName", "")

    if BBN.RoundState == STATE.ACTIVE or BBN.RoundState == STATE.STARTING then
        timer.Simple(0.3, function()
            if IsValid(ply) and not BBN.RoundPlayers[ply] then BBN.MakeSpectator(ply) end
        end)
    end
end)

hook.Add("PlayerSpawn", "BBN_PlayerSpawn", function(ply)
    if BBN.RoundState == STATE.WAITING then return end

    if BBN.RoundState == STATE.STARTING then
        ply:StripWeapons()
        return
    end

    if BBN.RoundState == STATE.ENDED then
        ply:StripWeapons()
        if not ply:Alive() then timer.Simple(0.1, function()
            if IsValid(ply) and BBN.RoundState == STATE.ENDED then ply:Spectate(OBS_MODE_ROAMING) end
        end) end
        return
    end

    local role = BBN.RoundPlayers[ply]
    if not role or ply.BBNDead then
        timer.Simple(0.1, function()
            if IsValid(ply) and (not BBN.RoundPlayers[ply] or ply.BBNDead) then BBN.MakeSpectator(ply) end
        end)
        return
    end

    BBN.ApplyRoleLoadout(ply)
    timer.Simple(0.25, function()
        if IsValid(ply) and ply:Alive() and BBN.RoundPlayers[ply] then
            BBN.PlaceAtSpawn(ply)
        end
    end)
end)

hook.Add("PlayerDeath", "BBN_PlayerDeath", function(ply)
    if BBN.RoundState ~= STATE.ACTIVE and BBN.RoundState ~= STATE.ENDED then return end
    if not BBN.RoundPlayers[ply] then return end

    ply.BBNDead = true
    BBN.ClearStun(ply)
    ply.BBNSlowUntil = nil
    ply:StripWeapons()
    timer.Simple(0.2, BBN.EvaluateRound)

    timer.Simple(2.5, function()
        if IsValid(ply) and not ply:Alive() and BBN.RoundState == STATE.ACTIVE then
            BBN.MakeSpectator(ply)
        end
    end)
end)

hook.Add("PlayerDeathThink", "BBN_BlockRespawn", function(ply)
    if BBN.RoundState ~= STATE.WAITING and not ply:Alive() then
        return false
    end
end)

hook.Add("PlayerDisconnected", "BBN_PlayerDisconnected", function(ply)
    local wasParticipant = BBN.RoundPlayers[ply] ~= nil
    BBN.RoundPlayers[ply] = nil
    BBN.SpawnAssignments[ply] = nil

    if not wasParticipant then return end

    if BBN.RoundState == STATE.STARTING then
        BBN.NotifyAll("Игрок вышел. Раунд отменён.", 5)
        BBN.ResetToWaiting()
    elseif BBN.RoundState == STATE.ACTIVE then
        timer.Simple(0.2, BBN.EvaluateRound)
    end
end)

concommand.Add("bbn_start", function(ply)
    BBN.StartRound(ply)
end)

concommand.Add("bbn_stop", function(ply)
    if BBN.RoundState == STATE.WAITING then
        BBN.Notify(ply, "Раунд не идёт.", 3)
        return
    end
    local who = IsValid(ply) and ply:Nick() or "Консоль"
    BBN.NotifyAll(who .. " остановил раунд.", 5)
    BBN.ResetToWaiting()
end)

concommand.Add("bbn_cams", function(ply)
    BBN.UseCameras(ply)
end)

timer.Create("BBN_RoundTick", 1, 0, function()
    if BBN.RoundState == STATE.STARTING then
        BBN.TimeLeft = BBN.TimeLeft - 1
        if BBN.TimeLeft <= 0 then
            BBN.BeginActive()
        else
            broadcastState()
        end
    elseif BBN.RoundState == STATE.ACTIVE then
        BBN.TimeLeft = BBN.TimeLeft - 1
        if BBN.TimeLeft <= 0 then
            BBN.EndRound("survivors", "Выжившие продержались до утра!")
        else
            broadcastState()
        end
    elseif BBN.RoundState == STATE.ENDED then
        BBN.TimeLeft = BBN.TimeLeft - 1
        if BBN.TimeLeft <= 0 then
            BBN.ResetToWaiting()
        else
            broadcastState()
        end
    end
end)

timer.Create("BBN_MovementTick", 0.1, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        if BBN.IsAlive(ply) then BBN.UpdateMovement(ply) end
    end
end)
