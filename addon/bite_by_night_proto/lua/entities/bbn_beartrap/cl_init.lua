include("shared.lua")

local glowMaterial = Material("sprites/light_glow02_add")

function ENT:Draw()
    self:DrawModel()

    if not glowMaterial then return end
    local pos = self:GetPos() + Vector(0, 0, 8)
    render.SetMaterial(glowMaterial)
    render.DrawSprite(pos, 22, 22, Color(255, 45, 45, 150))
end
