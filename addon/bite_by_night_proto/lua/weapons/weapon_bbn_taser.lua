SWEP.Base = "weapon_base"
SWEP.PrintName = "FAZ-Tazer"
SWEP.Author = "BBN Prototype"
SWEP.Category = "Bite by Night"
SWEP.Spawnable = false
SWEP.AdminSpawnable = false

SWEP.ViewModel = "models/weapons/v_pistol.mdl"
SWEP.WorldModel = "models/weapons/w_pistol.mdl"
SWEP.UseHands = true
SWEP.ViewModelFOV = 70

SWEP.Slot = 1
SWEP.SlotPos = 1
SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false

SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.Instructions = "Удерживайте ЛКМ для заряда, отпустите для выстрела. R: камеры."

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
    self:SetHoldType("pistol")
end

function SWEP:Deploy()
    self:SetHoldType("pistol")
    self:SetNextPrimaryFire(CurTime() + 0.2)
    if SERVER and IsValid(self:GetOwner()) then
        BBN.Notify(self:GetOwner(), "Тазер: удерживайте ЛКМ. R — камеры.", 4)
    end
    return true
end

function SWEP:PrimaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    self:SetNextPrimaryFire(CurTime() + 0.2)

    if CLIENT then return end
    if not owner:Alive() then return end
    if BBN.GetRole(owner) ~= BBN.Role.SURVIVOR then return end
    if BBN.RoundState ~= BBN.State.ACTIVE then return end
    if owner.BBNStunUntil and CurTime() < owner.BBNStunUntil then return end

    if (owner.BBNTaserCooldown or 0) > CurTime() then
        BBN.Notify(owner, string.format("Тазер перезаряжается: %.0f сек.", owner.BBNTaserCooldown - CurTime()), 2)
        return
    end
    if self.ChargeStart then return end

    self.ChargeStart = CurTime()
    self:SetNWFloat("BBN_ChargeStart", CurTime())
    self:SetNextPrimaryFire(CurTime() + 0.2)
    sound.Play("weapons/physcannon/energy_sing_loop4.wav", owner:GetPos(), 60, 100, 1)
end

function SWEP:CancelCharge()
    self.ChargeStart = nil
    if SERVER then self:SetNWFloat("BBN_ChargeStart", 0) end
end

function SWEP:Think()
    if CLIENT then return end
    if not self.ChargeStart then return end

    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:Alive()
        or BBN.GetRole(owner) ~= BBN.Role.SURVIVOR
        or BBN.RoundState ~= BBN.State.ACTIVE
        or (owner.BBNStunUntil and CurTime() < owner.BBNStunUntil) then
        self:CancelCharge()
        return
    end

    local elapsed = CurTime() - self.ChargeStart
    if not owner:KeyDown(IN_ATTACK) or elapsed >= BBN.Config.Taser.MaxCharge then
        self:FireTaser()
    end
end

function SWEP:FireTaser()
    local owner = self:GetOwner()
    local startTime = self.ChargeStart
    if not startTime then return end

    local cfg = BBN.Config.Taser
    local elapsed = math.Clamp(CurTime() - startTime, 0, cfg.MaxCharge)
    self:CancelCharge()

    if not IsValid(owner) or not owner:Alive() then return end
    if BBN.GetRole(owner) ~= BBN.Role.SURVIVOR or BBN.RoundState ~= BBN.State.ACTIVE then return end
    if owner.BBNStunUntil and CurTime() < owner.BBNStunUntil then return end

    local tier = BBN.GetTaserTier(elapsed)
    local damage = cfg.Damage[tier]
    local startPos = owner:GetShootPos()
    local endPos = startPos + owner:GetAimVector() * cfg.Range

    local tr = util.TraceLine({
        start = startPos,
        endpos = endPos,
        filter = owner,
        mask = MASK_SHOT
    })

    local target = IsValid(tr.Entity) and tr.Entity:IsPlayer() and tr.Entity or nil
    local hitKiller = target and BBN.GetRole(target) == BBN.Role.KILLER
        and BBN.IsAlive(target) and not target.BBNDead

    if hitKiller then
        target:TakeDamage(damage, owner, self)
        if BBN.IsAlive(target) then
            BBN.ApplySlow(target, cfg.SlowDuration[tier], 80)
            BBN.ApplyStun(target, cfg.StunDuration[tier])
        end
        owner.BBNTaserCooldown = CurTime() + cfg.CooldownHit
        owner:SetNWFloat("BBN_TaserReady", owner.BBNTaserCooldown)
        BBN.Notify(owner, string.format("Тазер: %d урона (Tier %d).", damage, tier), 3)
        BBN.Notify(target, string.format("Вас ударило током: %d урона.", damage), 3)
        sound.Play("weapons/stunstick/stunstick_impact1.wav", tr.HitPos, 80, 100, 1)
    else
        owner.BBNTaserCooldown = CurTime() + cfg.CooldownMiss
        owner:SetNWFloat("BBN_TaserReady", owner.BBNTaserCooldown)
        BBN.Notify(owner, "Тазер: промах.", 2)
        sound.Play("weapons/slam/metal1.wav", tr.HitPos, 60, 100, 1)
    end

    util.ParticleTracer("tracer_01", tr.StartPos, tr.HitPos, true, 0, 1)
    owner:SetAnimation(PLAYER_ATTACK1)
end

function SWEP:Reload()
    if SERVER then BBN.UseCameras(self:GetOwner()) end
    return false
end

function SWEP:Holster()
    self:CancelCharge()
    return true
end

function SWEP:OnRemove()
    self:CancelCharge()
end

function SWEP:DrawHUD()
    local startTime = self:GetNWFloat("BBN_ChargeStart", 0)
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    local sw, sh = ScrW(), ScrH()
    local width, height = 320, 18
    local x, y = sw / 2 - width / 2, sh - 156

    if startTime > 0 then
        local cfg = BBN.Config.Taser
        local elapsed = math.Clamp(CurTime() - startTime, 0, cfg.MaxCharge)
        local tier = BBN.GetTaserTier(elapsed)
        local colors = {
            Color(120, 180, 255),
            Color(90, 220, 160),
            Color(255, 190, 60),
            Color(255, 70, 70)
        }
        local fraction = elapsed / cfg.MaxCharge

        surface.SetDrawColor(10, 12, 16, 210)
        surface.DrawRect(x, y, width, height)
        surface.SetDrawColor(colors[tier])
        surface.DrawRect(x + 1, y + 1, (width - 2) * fraction, height - 2)
        surface.SetDrawColor(0, 0, 0, 220)
        surface.DrawOutlinedRect(x, y, width, height, 1)

        surface.SetFont("BBN_Tiny")
        surface.SetTextColor(255, 255, 255, 255)
        local text = string.format("TASER TIER %d / 4  •  %d DMG", tier, cfg.Damage[tier])
        surface.SetTextPos(x + width / 2 - surface.GetTextSize(text) / 2, y - 18)
        surface.DrawText(text)
    else
        local readyAt = owner:GetNWFloat("BBN_TaserReady", 0)
        local remaining = readyAt - CurTime()
        if remaining > 0 then
            surface.SetFont("BBN_Tiny")
            surface.SetTextColor(255, 200, 120, 255)
            local text = string.format("TASER: %.1f сек.", remaining)
            surface.SetTextPos(sw / 2 - surface.GetTextSize(text) / 2, y)
            surface.DrawText(text)
        end
    end
end
