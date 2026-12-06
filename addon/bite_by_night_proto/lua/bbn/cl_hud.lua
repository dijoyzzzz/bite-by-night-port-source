-- Bite by Night: Prototype - client HUD

BBN = BBN or {}

BBN.Client = {
    state = BBN.State.WAITING,
    timeLeft = 0,
    round = 0,
    message = "",
    notices = {},
    revealPos = nil,
    revealUntil = 0,
    revealName = "Springtrap"
}

net.Receive("BBN_State", function()
    local state = net.ReadString()
    local timeLeft = net.ReadUInt(16)
    local message = net.ReadString()
    local round = net.ReadUInt(16)

    BBN.Client.state = state
    BBN.Client.timeLeft = timeLeft
    BBN.Client.message = message
    BBN.Client.round = round

    if state ~= BBN.State.ACTIVE and state ~= BBN.State.ENDED then
        BBN.Client.revealUntil = 0
    end
end)

net.Receive("BBN_Notice", function()
    local text = net.ReadString()
    local duration = net.ReadFloat()
    table.insert(BBN.Client.notices, {
        text = text,
        expire = CurTime() + (duration or 4)
    })
    while #BBN.Client.notices > 5 do table.remove(BBN.Client.notices, 1) end
end)

net.Receive("BBN_Reveal", function()
    BBN.Client.revealPos = net.ReadVector()
    BBN.Client.revealUntil = CurTime() + net.ReadFloat()
    BBN.Client.revealName = net.ReadString()
end)

local fontsReady = false
local function ensureFonts()
    if fontsReady then return end
    fontsReady = true

    surface.CreateFont("BBN_Title", {
        font = "Arial", size = 24, weight = 800, antialias = true
    })
    surface.CreateFont("BBN_Big", {
        font = "Arial", size = 54, weight = 800, antialias = true
    })
    surface.CreateFont("BBN_Med", {
        font = "Arial", size = 20, weight = 700, antialias = true
    })
    surface.CreateFont("BBN_Small", {
        font = "Arial", size = 16, weight = 600, antialias = true
    })
    surface.CreateFont("BBN_Tiny", {
        font = "Arial", size = 13, weight = 500, antialias = true
    })
end

local function drawText(text, font, x, y, color, align)
    surface.SetFont(font)
    local width, height = surface.GetTextSize(text)
    if align == "center" then
        x = x - width / 2
    elseif align == "right" then
        x = x - width
    end
    surface.SetTextColor(0, 0, 0, math.min(220, color.a or 255))
    surface.SetTextPos(x + 1, y + 1)
    surface.DrawText(text)
    surface.SetTextColor(color)
    surface.SetTextPos(x, y)
    surface.DrawText(text)
end

local function drawPanel(x, y, width, height)
    surface.SetDrawColor(8, 10, 14, 210)
    surface.DrawRect(x, y, width, height)
    surface.SetDrawColor(180, 40, 40, 160)
    surface.DrawOutlinedRect(x, y, width, height, 1)
end

local function drawBar(x, y, width, height, fraction, fillColor, label, valueText)
    surface.SetDrawColor(20, 22, 28, 230)
    surface.DrawRect(x, y, width, height)
    surface.SetDrawColor(fillColor)
    surface.DrawRect(x + 1, y + 1, math.max(0, (width - 2) * math.Clamp(fraction or 0, 0, 1)), height - 2)
    surface.SetDrawColor(0, 0, 0, 220)
    surface.DrawOutlinedRect(x, y, width, height, 1)
    drawText(label, "BBN_Tiny", x + 7, y + 2, Color(255, 255, 255), "left")
    drawText(valueText, "BBN_Tiny", x + width - 7, y + 2, Color(255, 255, 255), "right")
end

local function countHumans()
    local count = 0
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and not ply:IsBot() then count = count + 1 end
    end
    return count
end

local function drawReveal(ply, sw, sh)
    local left = BBN.Client.revealUntil - CurTime()
    local pos = BBN.Client.revealPos
    if left <= 0 or not pos then return end

    local cx, cy = sw / 2, sh / 2
    local screen = pos:ToScreen()
    local distance = math.floor(ply:EyePos():Distance(pos) / 40)
    local name = BBN.Client.revealName or "Springtrap"

    if screen.visible then
        local x, y = screen.x, screen.y
        surface.SetDrawColor(255, 40, 40, 230)
        surface.DrawOutlinedRect(x - 15, y - 15, 30, 30, 2)
        surface.DrawOutlinedRect(x - 8, y - 8, 16, 16, 1)
        drawText(name:upper(), "BBN_Small", x, y - 38, Color(255, 80, 80), "center")
        drawText(distance .. " м", "BBN_Tiny", x, y + 20, Color(255, 210, 210), "center")
    else
        local eyeAngles = ply:EyeAngles()
        local targetAngles = (pos - ply:EyePos()):Angle()
        local yawDiff = math.AngleDifference(targetAngles.y, eyeAngles.y)
        local radius = math.min(sw, sh) * 0.33
        local x = cx + math.sin(math.rad(yawDiff)) * radius
        local y = cy - math.cos(math.rad(yawDiff)) * radius
        drawText("▲", "BBN_Med", x, y, Color(255, 50, 50), "center")
        drawText(name:upper() .. " " .. distance .. "м", "BBN_Tiny", x, y + 22, Color(255, 90, 90), "center")
    end

    drawText(string.format("КАМЕРЫ: %s  %dс", name:upper(), math.ceil(left)), "BBN_Small", sw - 24, 24, Color(255, 80, 80), "right")
end

hook.Add("HUDPaint", "BBN_HUDPaint", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    ensureFonts()

    local sw, sh = ScrW(), ScrH()
    local cx = sw / 2
    local state = BBN.Client.state
    local role = ply:GetNWString("BBN_Role", "")
    local roleName = ply:GetNWString("BBN_RoleName", "")
    local panelWidth = 430

    drawPanel(cx - panelWidth / 2, 16, panelWidth, 88)

    local stateText
    if state == BBN.State.WAITING then
        stateText = string.format("ОЖИДАНИЕ • bbn_start (%d/%d)", countHumans(), BBN.Config.MinPlayers)
    elseif state == BBN.State.STARTING then
        stateText = "ПОДГОТОВКА • " .. math.max(0, BBN.Client.timeLeft) .. " сек."
    elseif state == BBN.State.ACTIVE then
        stateText = "ДО УТРА • " .. BBN.FormatTime(BBN.Client.timeLeft)
    else
        stateText = "РАУНД ОКОНЧЕН • " .. math.max(0, BBN.Client.timeLeft)
    end

    drawText("BITE BY NIGHT", "BBN_Title", cx, 23, Color(255, 215, 120), "center")
    drawText(stateText, "BBN_Med", cx, 52, Color(235, 235, 235), "center")

    local roleColor = Color(180, 180, 180)
    if role == BBN.Role.KILLER then roleColor = Color(255, 75, 75)
    elseif role == BBN.Role.SURVIVOR then roleColor = Color(90, 180, 255) end
    local roleText = roleName ~= "" and roleName:upper() or "НЕТ РОЛИ"
    if BBN.Client.round > 0 then
        roleText = roleText .. "  •  РАУНД #" .. BBN.Client.round
    end
    drawText(roleText, "BBN_Small", cx, 78, roleColor, "center")

    if role == BBN.Role.KILLER or role == BBN.Role.SURVIVOR then
        local barX, barY = 24, sh - 116
        drawPanel(barX - 8, barY - 8, 316, 100)

        local health = math.max(0, ply:Health())
        local maxHealth = math.max(1, ply:GetMaxHealth())
        local healthFraction = health / maxHealth
        local healthColor = Color(210, 55, 55)
        if healthFraction > 0.5 then healthColor = Color(70, 190, 90)
        elseif healthFraction > 0.25 then healthColor = Color(220, 180, 60) end
        drawBar(barX, barY, 300, 20, healthFraction, healthColor,
            "HP", string.format("%d / %d", health, maxHealth))

        local stamina = ply:GetNWInt("BBN_Stamina", 0)
        local maxStamina = math.max(1, ply:GetNWInt("BBN_StaminaMax", 100))
        local staminaColor = Color(220, 175, 60)
        if ply:GetNWBool("BBN_Sprinting", false) then staminaColor = Color(255, 130, 40) end
        drawBar(barX, barY + 36, 300, 20, stamina / maxStamina, staminaColor,
            "STAMINA", string.format("%d / %d", stamina, maxStamina))

        local hint = role == BBN.Role.KILLER
            and "ЛКМ: удар   ПКМ: капкан   Shift: бег"
            or "ЛКМ: тазер   R: камеры   Shift: бег"
        drawText(hint, "BBN_Tiny", barX, barY + 64, Color(190, 190, 190), "left")
    elseif role == BBN.Role.SPECTATOR then
        drawText("SPECTATOR", "BBN_Med", 24, sh - 54, Color(160, 160, 160), "left")
    end

    if ply:GetNWBool("BBN_Stunned", false) then
        local pulse = 160 + math.floor(math.abs(math.sin(CurTime() * 5)) * 95)
        drawText("ВЫ ОГЛУШЕНЫ", "BBN_Big", cx, sh * 0.62, Color(255, 50, 50, pulse), "center")
    end

    drawReveal(ply, sw, sh)

    local noticeY = sh - 190
    for i = #BBN.Client.notices, 1, -1 do
        local notice = BBN.Client.notices[i]
        local remaining = notice.expire - CurTime()
        if remaining <= 0 then
            table.remove(BBN.Client.notices, i)
        else
            local alpha = math.Clamp(remaining / 0.6, 0, 1) * 255
            drawText(notice.text, "BBN_Small", cx + 1, noticeY + 1, Color(0, 0, 0, alpha), "center")
            drawText(notice.text, "BBN_Small", cx, noticeY, Color(245, 220, 160, alpha), "center")
            noticeY = noticeY - 20
        end
    end

    if state == BBN.State.ENDED then
        surface.SetDrawColor(0, 0, 0, 140)
        surface.DrawRect(0, 0, sw, sh)
        drawText(BBN.Client.message ~= "" and BBN.Client.message or "Раунд окончен.", "BBN_Big",
            cx, sh * 0.38, Color(255, 220, 130), "center")
        drawText(string.format("Возврат в лобби через %d сек.", math.max(0, BBN.Client.timeLeft)),
            "BBN_Med", cx, sh * 0.38 + 66, Color(235, 235, 235), "center")
    end
end)

ensureFonts()
