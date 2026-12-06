-- Bite by Night: Prototype - shared configuration
-- All gameplay numbers in one place.

BBN = BBN or {}

BBN.Name = "Bite by Night: Prototype"
BBN.Version = "0.1.0"

BBN.State = {
    WAITING = "waiting",
    STARTING = "starting",
    ACTIVE = "active",
    ENDED = "ended"
}

BBN.Role = {
    KILLER = "killer",
    SURVIVOR = "survivor",
    SPECTATOR = "spectator"
}

BBN.Config = {
    RoundTime = 300,
    MinPlayers = 2,
    StartDelay = 5,
    EndDelay = 8,

    -- Forest is planned later. The prototype always uses gm_construct.
    DefaultMap = "gm_construct",
    FutureMap = "bbn_forest",

    Models = {
        Springtrap = "models/player/zombie_classic.mdl",
        SecurityGuard = "models/player/police.mdl",
        BearTrap = "models/props_junk/sawblade001a.mdl"
    },

    Killer = {
        Name = "Springtrap",
        HP = 1750,
        WalkSpeed = 140,
        RunSpeed = 220,
        Stamina = 70,
        StaminaDrain = 12,
        StaminaRegen = 9,

        SwingDamage = 34,
        SwingRange = 105,
        SwingArc = 70,
        SwingCooldown = 0.85,

        MaxTraps = 3,
        TrapDamage = 15,
        TrapStun = 8,
        TrapRadius = 54,
        TrapCooldown = 1.5,
        TrapArmDelay = 0.8,
        TrapLifetime = 180
    },

    Survivor = {
        Name = "Security Guard",
        HP = 100,
        WalkSpeed = 120,
        RunSpeed = 240,
        Stamina = 100,
        StaminaDrain = 14,
        StaminaRegen = 11
    },

    Taser = {
        Damage = { 25, 50, 75, 100 },
        Thresholds = { 0, 1, 2, 3 },
        MaxCharge = 4,
        Range = 600,
        CooldownHit = 12,
        CooldownMiss = 6,
        SlowDuration = { 1.0, 1.5, 2.0, 2.5 },
        StunDuration = { 0.25, 0.45, 0.7, 1.0 }
    },

    Cameras = {
        Cooldown = 20,
        RevealDuration = 6
    }
}

if SERVER then
    util.AddNetworkString("BBN_State")
    util.AddNetworkString("BBN_Notice")
    util.AddNetworkString("BBN_Reveal")
end

function BBN.GetRole(ply)
    if not IsValid(ply) then return nil end
    if SERVER and ply.BBNRole then return ply.BBNRole end
    local role = ply:GetNWString("BBN_Role", "")
    if role == "" then return nil end
    return role
end

function BBN.IsAlive(ply)
    return IsValid(ply) and ply:IsPlayer() and ply:Alive() and ply:Health() > 0
end

function BBN.GetConfigForRole(role)
    if role == BBN.Role.KILLER then return BBN.Config.Killer end
    if role == BBN.Role.SURVIVOR then return BBN.Config.Survivor end
    return nil
end

function BBN.GetTaserTier(elapsed)
    local thresholds = BBN.Config.Taser.Thresholds
    if elapsed >= thresholds[4] then return 4 end
    if elapsed >= thresholds[3] then return 3 end
    if elapsed >= thresholds[2] then return 2 end
    return 1
end

function BBN.FormatTime(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end
