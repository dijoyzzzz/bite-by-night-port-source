AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
include("shared.lua")

function ENT:SetTrapOwner(owner)
    self.OwnerPlayer = owner
end

function ENT:GetTrapOwner()
    return self.OwnerPlayer
end

function ENT:Initialize()
    local cfg = BBN and BBN.Config and BBN.Config.Killer or {}

    self:SetModel(BBN and BBN.Config.Models.BearTrap or "models/props_junk/sawblade001a.mdl")
    self:SetSolid(SOLID_NONE)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
    self:DrawShadow(true)

    self.Damage = cfg.TrapDamage or 15
    self.StunTime = cfg.TrapStun or 8
    self.Radius = cfg.TrapRadius or 54
    self.ArmedAt = CurTime() + (cfg.TrapArmDelay or 0.8)
    self.LifeTime = CurTime() + (cfg.TrapLifetime or 180)
    self.NextScan = 0
    self.Triggered = false
end

function ENT:Trigger(target)
    if self.Triggered or not IsValid(target) then return end
    self.Triggered = true

    local owner = self:GetTrapOwner()
    local attacker = IsValid(owner) and owner or self

    target:TakeDamage(self.Damage, attacker, self)
    if BBN and BBN.ApplyStun then
        BBN.ApplyStun(target, self.StunTime)
    end

    sound.Play("ambient/energy/zap1.wav", self:GetPos(), 80, 100, 1)

    if BBN and BBN.Notify then
        BBN.Notify(target, string.format("Вы попали в капкан: %d урона и %d сек. оглушения.", self.Damage, self.StunTime), 5)
        if IsValid(owner) then
            BBN.Notify(owner, "Капкан сработал.", 3)
        end
    end

    timer.Simple(0.5, function()
        if IsValid(self) then self:Remove() end
    end)
end

function ENT:Think()
    if self.Triggered then return end

    if CurTime() > self.LifeTime then
        self:Remove()
        return
    end

    self:SetAngles(self:GetAngles() + Angle(0, 2, 0))

    if CurTime() < self.ArmedAt or CurTime() < self.NextScan then return end
    self.NextScan = CurTime() + 0.1

    local trapPos = self:GetPos()
    local owner = self:GetTrapOwner()

    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply ~= owner and BBN and BBN.GetRole(ply) == BBN.Role.SURVIVOR
            and BBN.IsAlive(ply) and not ply.BBNDead then
            local delta = ply:GetPos() - trapPos
            if delta:Length2D() <= self.Radius and math.abs(delta.z) <= 64 then
                self:Trigger(ply)
                break
            end
        end
    end
end
