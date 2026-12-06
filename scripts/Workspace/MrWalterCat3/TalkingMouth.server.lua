-- Saved by UniversalSynSaveInstance (Join to Copy Games) https://discord.gg/wx4ThpAsmw

local v_u_1 = game:GetService("Players"):GetPlayerFromCharacter(script.Parent)
local v_u_2 = CFrame.new
local v_u_3 = CFrame.Angles
local v_u_4 = math.asin
function castRay(p5, p6, p7)
	local v8 = RaycastParams.new()
	v8.FilterDescendantsInstances = {
		p5,
		workspace.IGNORE,
		workspace.PLAYERS,
		workspace.Terrain
	}
	local v9 = workspace:Raycast(p6, p7, v8)
	local v10 = v9 and v9.Position or p6 + p7
	return (p6 - v10).Magnitude, p6, v10, v9
end
if v_u_1 then
	script:WaitForChild("AudioDeviceInput", 100).Player = v_u_1
	local v_u_11 = v_u_1.Character:WaitForChild("VoiceBox").AudioAnalyzer
	if game:GetService("Players").LocalPlayer == v_u_1 then
		script:WaitForChild("AudioDeviceInput", 100).Volume = 0
	end
	local v_u_12 = script.Parent:FindFirstChild("LowerJaw", true)
	local v_u_13 = script.Parent:FindFirstChild("OsLowerJaw", true)
	local v_u_14 = v_u_13.CFrame
	local v_u_15 = v_u_12.CFrame
	local v_u_16 = script.Parent:FindFirstChild("Neck", true)
	local v_u_17 = v_u_16.CFrame.Y
	game:GetService("RunService"):BindToRenderStep("CameraOffset", Enum.RenderPriority.Camera.Value - 1, function()
		-- upvalues: (copy) v_u_1
		local v18 = (workspace.CurrentCamera.CFrame.p - workspace.CurrentCamera.Focus.p).magnitude
		if game:GetService("UserInputService").MouseBehavior == Enum.MouseBehavior.LockCenter and v18 > 2 then
			local v19 = script.Parent.RootPart.CFrame.RightVector * 1.75
			game:GetService("TweenService"):Create(script.Parent.Humanoid, TweenInfo.new(0.3), {
				["CameraOffset"] = (script.Parent.HumanoidRootPart.CFrame + Vector3.new(0, 1.5, 0)):pointToObjectSpace(script.Parent:FindFirstChild("HeadAttachment", true).WorldCFrame.p + v19)
			}):Play()
			return
		elseif game:GetService("UserInputService").MouseBehavior == Enum.MouseBehavior.LockCenter and v18 <= 2 then
			local v20 = script.Parent.RootPart.Position
			local v21 = script.Parent:FindFirstChild("HeadAttachment", true).WorldCFrame.p
			local v22 = v21 - v20
			local _, _, v23, v24 = castRay(v_u_1.Character, v20, v22)
			if v24 then
				v21 = v23 - (v22.Magnitude == 0 and Vector3.new(0, 0, 0) or v22.Unit) * 0.1
			end
			game:GetService("TweenService"):Create(script.Parent.Humanoid, TweenInfo.new(0), {
				["CameraOffset"] = (script.Parent.HumanoidRootPart.CFrame + Vector3.new(0, 1.5, 0)):pointToObjectSpace(v21)
			}):Play()
		else
			game:GetService("TweenService"):Create(script.Parent.Humanoid, TweenInfo.new(0.3), {
				["CameraOffset"] = (script.Parent.HumanoidRootPart.CFrame + Vector3.new(0, 1.5, 0)):pointToObjectSpace(script.Parent:FindFirstChild("HeadAttachment", true).WorldCFrame.p)
			}):Play()
		end
	end)
	local v_u_25 = 0
	local function v_u_29(p26)
		-- upvalues: (copy) v_u_16, (copy) v_u_2, (copy) v_u_17, (copy) v_u_3, (ref) v_u_25, (copy) v_u_12, (copy) v_u_13, (copy) v_u_4
		if game:GetService("Players"):GetPlayerFromCharacter(script.Parent) == game:GetService("Players").LocalPlayer then
			if script.Parent:HasTag("Cutscene") then
				v_u_16.CFrame = v_u_2(0, v_u_17, 0) * v_u_3(-0.45451864380436335, 0, -0)
				v_u_25 = v_u_25 + p26
				if v_u_25 > 0.25 then
					v_u_25 = 0
					script:WaitForChild("Replicator"):FireServer({ v_u_16, v_u_12, v_u_13 }, { v_u_16.CFrame, v_u_12.CFrame, v_u_13.CFrame })
				end
			else
				local v27 = script.Parent:FindFirstChild("HeadDefaultAttachment", true).WorldCFrame:toObjectSpace(game:GetService("Workspace").CurrentCamera.CFrame).lookVector
				if v_u_16 then
					local v28 = v_u_2(0, v_u_17, 0) * v_u_3(-0.45451864380436335, 0, -0) * v_u_3(0, -v_u_4(v27.x), 0) * v_u_3(v_u_4(v27.y), 0, 0)
					v_u_16.CFrame = v_u_16.CFrame:Lerp(v28, 0.9 * p26 * 15)
				end
				v_u_25 = v_u_25 + p26
				if v_u_25 > 0.25 then
					v_u_25 = 0
					script:WaitForChild("Replicator"):FireServer({ v_u_16, v_u_12 }, { v_u_16.CFrame, v_u_12.CFrame })
				end
			end
		else
			return
		end
	end
	game:GetService("RunService").Stepped:Connect(function(_, p30)
		-- upvalues: (copy) v_u_29, (copy) v_u_11, (copy) v_u_13, (copy) v_u_14, (copy) v_u_12, (copy) v_u_15
		v_u_29(p30)
		local v31 = v_u_11.RmsLevel * 15
		local v32 = math.clamp(v31, 0, 45)
		v_u_13.CFrame = v_u_14 * CFrame.fromEulerAnglesXYZ(-math.rad(v32), 0, 0)
		v_u_12.CFrame = v_u_15 * CFrame.fromEulerAnglesXYZ(-math.rad(v32), 0, 0)
	end)
end