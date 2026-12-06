-- Bite by Night: Prototype - bot support and simple bot AI

BBN = BBN or {}

function BBN.AddBot()
    local bots = player.GetBots()
    if #bots > 0 then
        return bots[1]
    end

    if not player.CreateNextBot then
        return nil
    end

    return player.CreateNextBot("BBN Bot")
end

local function findNearestSurvivor(bot)
    local best, bestDistance

    for ply, role in pairs(BBN.RoundPlayers or {}) do
        if role == BBN.Role.SURVIVOR and IsValid(ply) and BBN.IsAlive(ply) and not ply.BBNDead then
            local distance = ply:GetPos():DistToSqr(bot:GetPos())
            if not bestDistance or distance < bestDistance then
                best = ply
                bestDistance = distance
            end
        end
    end

    return best
end

-- bbn_startbot            -> человек выживший, бот убийца
-- bbn_startbot killer     -> человек убийца, бот выживший
-- bbn_startbot survivor   -> человек выживший, бот убийца
concommand.Add("bbn_startbot", function(ply, _, args)
    if IsValid(ply) and not ply:IsAdmin() and not ply:IsListenServerHost() then
        BBN.Notify(ply, "Команда доступна только администратору или хосту сервера.", 4)
        return
    end

    local humanRole = args[1] == "killer" and "killer" or "survivor"

    BBN.AddBot()

    timer.Simple(0.5, function()
        BBN.StartRound(humanRole)
    end)
end)

hook.Add("StartCommand", "BBNBotAI", function(bot, cmd)
    if not IsValid(bot) or not bot:IsBot() then
        return
    end

    cmd:ClearMovement()
    cmd:SetButtons(0)

    if BBN.RoundState ~= BBN.State.ACTIVE or not bot:Alive() then
        return
    end

    local role = BBN.GetRole(bot)
    local target

    if role == BBN.Role.KILLER then
        target = findNearestSurvivor(bot)
    elseif role == BBN.Role.SURVIVOR then
        target = BBN.FindKiller()
    else
        return
    end

    if not IsValid(target) or not target:Alive() then
        return
    end

    local botPos = bot:GetPos()
    local targetPos = target:GetPos()
    local toTarget = targetPos - botPos
    local dist = toTarget:Length()

    local moveDir

    if role == BBN.Role.SURVIVOR then
        moveDir = botPos - targetPos
    else
        moveDir = toTarget
    end

    moveDir.z = 0
    if moveDir:LengthSqr() < 0.01 then return end
    moveDir:Normalize()

    local yaw = moveDir:Angle().yaw

    cmd:SetViewAngles(Angle(0, yaw, 0))
    bot:SetEyeAngles(Angle(0, yaw, 0))
    cmd:SetForwardMove(400)

    local buttons = IN_SPEED

    if role == BBN.Role.KILLER and dist < 110 then
        if (bot.BBNBotNextAttack or 0) < CurTime() then
            buttons = bit.bor(buttons, IN_ATTACK)
            bot.BBNBotNextAttack = CurTime() + 1
            -- Надёжный удар даже если оружие бота не обработало IN_ATTACK.
            if BBN.SpringtrapSwing then BBN.SpringtrapSwing(bot) end
        end
    end

    cmd:SetButtons(buttons)
end)
