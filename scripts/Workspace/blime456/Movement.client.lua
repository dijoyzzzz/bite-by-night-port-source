-- Saved by UniversalSynSaveInstance (Join to Copy Games) https://discord.gg/wx4ThpAsmw

local v1 = game:GetService("ReplicatedStorage")
local v_u_2 = game:GetService("TweenService")
local v3 = game:GetService("RunService")
local v4 = game:GetService("Players")
game:GetService("Stats")
local v_u_5 = v1:WaitForChild("Requests")
local v_u_6 = v4.LocalPlayer
local v_u_7 = v_u_6.Character or v_u_6.CharacterAdded:Wait()
local v_u_8 = v_u_7:WaitForChild("Humanoid")
local v_u_9 = v_u_7:WaitForChild("HumanoidRootPart")
for _, v10 in v_u_7:GetDescendants() do
	if v10:IsA("BasePart") then
		v10.Massless = v_u_9 ~= v10
	end
end
v_u_8:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
v_u_8:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, true)
v_u_8:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
v_u_8:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
local v_u_11 = Instance.new("BodyVelocity")
v_u_11.Name = "MovementBodyVelocity"
v_u_11.MaxForce = Vector3.new(2000, -5, 2000)
v_u_11.P = (1 / 0)
v_u_11.Velocity = Vector3.new(0, 0, 0)
v_u_11.Parent = v_u_9
v_u_8.WalkSpeed = 0.01
v_u_8.JumpPower = 0
local v_u_12 = 16
local v_u_13 = Vector3.new(0, 0, 0)
local v_u_14 = Vector3.new(0, 0, 0)
local v_u_15 = false
local v_u_16 = false
local v_u_17 = {}
v3.Heartbeat:Connect(function(_)
	-- upvalues: (copy) v_u_17, (copy) v_u_9
	local v18 = workspace:GetServerTimeNow()
	v_u_17[v18] = v_u_9.Position
	for v19 in next, v_u_17 do
		if v19 < v18 - 1 then
			v_u_17[v19] = nil
		end
	end
end)
v3:IsStudio()
local function v_u_29()
	-- upvalues: (copy) v_u_7, (copy) v_u_8, (ref) v_u_12, (copy) v_u_9, (ref) v_u_13, (ref) v_u_16, (ref) v_u_15, (ref) v_u_14, (copy) v_u_5
	local v20 = v_u_7:GetAttribute("WalkSpeed") or 0
	local v21 = v_u_7:GetAttribute("RunSpeed") or 0
	local v22 = v_u_8.MoveDirection
	if v_u_7:HasTag("Confusion") then
		v22 = v22 * -1
	end
	local v23 = v_u_7:GetAttribute("Crouching")
	local v24 = v_u_7:GetAttribute("Running")
	local v25 = v_u_7:HasTag("SlowStop")
	local v26 = v_u_7:GetAttribute("Stamina") or 0
	local v27 = v_u_7:HasTag("CantMove") or (v_u_7:HasTag("CustomSpeed") and v_u_7:GetAttribute("CustomSpeed") or v23 and v20 / 2)
	if v27 then
		v20 = v27
	elseif v24 and v26 > 0 then
		v20 = v_u_9.CFrame.LookVector:Dot(v_u_13.Magnitude > 0 and v_u_13.Unit or Vector3.new(0, 0, 0)) > 0.45 and v21 and v21 or v20
	end
	v_u_12 = v20
	local v28 = v_u_15
	if v28 then
		if v22.Magnitude > 0 and (v_u_16 and v_u_9.CFrame.LookVector:Dot(v22) < 0.45) or v22.Magnitude == 0 then
			if v_u_9.CFrame.LookVector:Dot(v_u_13.Magnitude > 0 and v_u_13.Unit or Vector3.new(0, 0, 0)) > 0.45 then
				v28 = not v23
			else
				v28 = false
			end
		else
			v28 = false
		end
	end
	v_u_16 = v28
	if v_u_16 then
		v22 = v_u_9.CFrame.LookVector
	end
	if v22.Magnitude > 0 then
		v_u_13 = v22 * v_u_12
		if not v_u_16 then
			v_u_14 = v_u_13
		end
		if not v24 or (v21 > v_u_12 or not v25) then
			v25 = v_u_16
		end
		v_u_15 = v25
	else
		v_u_13 = Vector3.new(0, 0, 0)
	end
	v_u_5.Movement:FireServer(v_u_9.CFrame, workspace:GetServerTimeNow(), v_u_7)
end
v3.Heartbeat:Connect(function(p30)
	-- upvalues: (copy) v_u_6, (copy) v_u_29, (ref) v_u_16, (ref) v_u_14, (ref) v_u_13, (ref) v_u_15, (copy) v_u_9, (copy) v_u_11, (copy) v_u_7, (copy) v_u_2
	v_u_6:GetAttribute("Mouselocked")
	v_u_29()
	if v_u_16 then
		v_u_14 = ((v_u_13.Magnitude > 0 and v_u_13.Unit or Vector3.new(0, 0, 0)) * v_u_14.Magnitude):Lerp(Vector3.new(0, 0, 0), 1.8 * p30)
		if v_u_14.Magnitude <= 1 then
			v_u_16 = false
			v_u_15 = false
		end
	else
		v_u_14 = v_u_13
	end
	local v_u_31 = v_u_9:FindFirstChild("Velocity") or v_u_9:FindFirstChild("BodyVelocity")
	if v_u_31 and v_u_11.Parent ~= nil then
		v_u_31.Parent = nil
		task.delay(0.05, function()
			-- upvalues: (copy) v_u_31, (ref) v_u_9
			v_u_31.Parent = v_u_9
		end)
	end
	if v_u_7:GetAttribute("Ragdoll") or (v_u_7:HasTag("CantMove") or (v_u_7:HasTag("Ragdoll") or v_u_31)) then
		v_u_11.MaxForce = Vector3.new(0, 0, 0)
		v_u_11.Parent = nil
	elseif v_u_11.MaxForce == Vector3.new(0, 0, 0) then
		v_u_11.MaxForce = Vector3.new(2000, -5, 2000)
		v_u_11.Parent = v_u_9
	end
	v_u_11.Velocity = v_u_14
	local v32 = v_u_9:FindFirstChildOfClass("BodyVelocity")
	if v32 and (v32:GetAttribute("Update") and v32:GetAttribute("Update") == "Root") then
		local v33 = v32:GetAttribute("Tween") or 0
		local v34 = v32:GetAttribute("Speed") or 0
		v_u_2:Create(v32, TweenInfo.new(v33), {
			["Velocity"] = v_u_9.CFrame.LookVector * v34
		}):Play()
	end
	local v35 = v_u_9:FindFirstChildOfClass("BodyGyro")
	if v35 and (v35:GetAttribute("Update") and v35:GetAttribute("Update") == "Cam") then
		v35.CFrame = workspace.CurrentCamera.CFrame
	end
end)
v_u_7:GetAttributeChangedSignal("Running"):Connect(v_u_29)
v_u_7:GetAttributeChangedSignal("Crouching"):Connect(v_u_29)
v_u_8:GetPropertyChangedSignal("MoveDirection"):Connect(v_u_29)