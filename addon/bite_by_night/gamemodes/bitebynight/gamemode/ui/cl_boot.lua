-- Bite by Night Full Port - Phase 0 client boot screen.
-- Displays the port name and the current round state.

BBN = BBN or {}
BBN.FullPort = BBN.FullPort or {}

local FP = BBN.FullPort
FP.Round = FP.Round or {}
FP.Round.State = FP.Round.State or FP.State.WAITING
FP.Round.TimeLeft = FP.Round.TimeLeft or 0

net.Receive(FP.Net.STATE_CHANGED, function()
    FP.Round.State = net.ReadString()
    FP.Round.TimeLeft = net.ReadFloat()
end)

hook.Add("Think", "BBN.FullPort.Boot.Timer", function()
    if FP.Round.TimeLeft and FP.Round.TimeLeft > 0 then
        FP.Round.TimeLeft = math.max(0, FP.Round.TimeLeft - FrameTime())
    end
end)

hook.Add("HUDPaint", "BBN.FullPort.Boot.HUD", function()
    local w, h = ScrW(), ScrH()
    local state = tostring(FP.Round.State or "UNKNOWN")

    surface.SetDrawColor(8, 8, 12, 185)
    surface.DrawRect(0, h * 0.10, w, 96)

    surface.SetDrawColor(150, 24, 24, 220)
    surface.DrawRect(0, h * 0.10, w, 3)

    draw.SimpleText(
        FP.Name or "Bite by Night Full Port",
        "DermaLarge",
        w * 0.5,
        h * 0.112,
        Color(238, 228, 205),
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_TOP
    )

    draw.SimpleText(
        "PHASE 0 SCAFFOLD  •  STATE: " .. state,
        "DermaDefault",
        w * 0.5,
        h * 0.150,
        Color(178, 178, 188),
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_TOP
    )

    if FP.Round.TimeLeft and FP.Round.TimeLeft > 0 then
        draw.SimpleText(
            string.format("NEXT IN %.1fs", FP.Round.TimeLeft),
            "DermaDefault",
            w * 0.5,
            h * 0.170,
            Color(145, 145, 155),
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_TOP
        )
    end
end)

print("[BBN Full Port] Client scaffold loaded.")
