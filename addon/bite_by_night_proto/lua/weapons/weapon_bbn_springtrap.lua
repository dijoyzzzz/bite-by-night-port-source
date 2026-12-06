SWEP.Base = "weapon_base"
SWEP.PrintName = "Springtrap Axe"
SWEP.Author = "BBN Prototype"
SWEP.Category = "Bite by Night"
SWEP.Spawnable = false
SWEP.AdminSpawnable = false

SWEP.ViewModel = "models/weapons/v_crowbar.mdl"
SWEP.WorldModel = "models/weapons/w_crowbar.mdl"
SWEP.UseHands = true
SWEP.ViewModelFOV = 70

SWEP.Slot = 1
SWEP.SlotPos = 1
SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false

SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.Instructions = "ЛКМ: удар. ПКМ: поставить капкан. Shift: бег."

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
    self:SetHoldType("melee")
end

function SWEP:Deploy()
    self:SetHoldType("melee")
    self:SetNextPrimaryFire(CurTime() + 0.3)
    self:SetNextSecondaryFire(CurTime() + 0.3)
    if SERVER and IsValid(self:GetOwner()) then
        BBN.Notify(self:GetOwner(), "Springtrap: ЛКМ — удар, ПКМ — капкан.", 4)
    end
    return true
end

function SWEP:PrimaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    self:SetNextPrimaryFire(CurTime() + BBN.Config.Killer.SwingCooldown)
    self:SendWeaponAnim(ACT_VM_HITCENTER)

    if SERVER then
        if BBN.GetRole(owner) == BBN.Role.KILLER then
            BBN.SpringtrapSwing(owner)
        end
    end
end

function SWEP:SecondaryAttack()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    self:SetNextSecondaryFire(CurTime() + BBN.Config.Killer.TrapCooldown)
    self:SendWeaponAnim(ACT_VM_HITCENTER)

    if SERVER then
        if BBN.GetRole(owner) == BBN.Role.KILLER then
            BBN.PlaceTrap(owner)
        end
    end
end

function SWEP:Holster()
    return true
end
