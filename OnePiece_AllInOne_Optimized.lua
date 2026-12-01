local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local lp = Players.LocalPlayer

local GATHER_RANGE = 1000
local ABOVE_HEIGHT = 12      -- Độ cao nhân vật đứng phía trên tâm quái (thử 10 - 16)
local ATTACK_RANGE = 45
local SKILL_KEYS = { "Z", "X", "C", "V" }

local farming = false
local anchorPos = nil
local mobCache = {}
local lastScan = 0

local function getChar()
	local char = lp.Character
	if not char or not char.Parent then return nil, nil, nil end
	return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function getMobRoot(model)
	return model:FindFirstChild("HumanoidRootPart")
		or model.PrimaryPart
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("UpperTorso")
end

local function scanMobs(originPos)
	table.clear(mobCache)
	for _, obj in ipairs(Workspace:GetChildren()) do
		if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
			local hum = obj:FindFirstChildOfClass("Humanoid")
			local root = hum and hum.Health > 0 and hum.MaxHealth < 1e9 and getMobRoot(obj)
			if root and root:IsA("BasePart") and (root.Position - originPos).Magnitude <= GATHER_RANGE then
				mobCache[#mobCache + 1] = { model = obj, hum = hum, root = root }
			end
		end
	end
end

-- Quét quái định kỳ
task.spawn(function()
	while true do
		if farming then
			local _, _, root = getChar()
			if root and os.clock() - lastScan >= 0.7 then
				lastScan = os.clock()
				scanMobs(root.Position)
			end
			task.wait(0.25)
		else
			task.wait(0.4)
		end
	end
end)

-- Ghim quái ở 1 điểm bên dưới + giữ nhân vật lơ lửng phía trên
RunService.Heartbeat:Connect(function()
	if not farming then return end
	local _, hum, root = getChar()
	if not (root and hum and hum.Health > 0) then return end

	local aliveTargets = {}
	for i = 1, #mobCache do
		local m = mobCache[i]
		if m.model.Parent and m.hum.Parent and m.root.Parent and m.hum.Health > 0 then
			aliveTargets[#aliveTargets + 1] = m
		end
	end

	if #aliveTargets == 0 then
		anchorPos = nil
		return
	end

	-- Khóa điểm gom dưới đất theo cụm quái đầu tiên để không bị trôi
	if not anchorPos then
		local firstPos = aliveTargets[1].root.Position
		anchorPos = Vector3.new(firstPos.X, firstPos.Y, firstPos.Z)
	end

	-- Đưa nhân vật đứng phía trên tâm quái
	local hoverCF = CFrame.new(anchorPos.X, anchorPos.Y + ABOVE_HEIGHT, anchorPos.Z)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = hoverCF

	-- Gom toàn bộ quái sống vào đúng tâm anchorPos bên dưới
	local mobCF = CFrame.new(anchorPos)
	for i = 1, #aliveTargets do
		local m = aliveTargets[i]
		m.root.CanCollide = false
		m.root.AssemblyLinearVelocity = Vector3.zero
		m.root.AssemblyAngularVelocity = Vector3.zero
		m.root.CFrame = mobCF
		m.hum.WalkSpeed = 0
	end
end)

-- Vòng lặp tự xoay góc nhìn/chuột xuống cụm quái + đánh M1 & tung chiêu
task.spawn(function()
	while true do
		if farming then
			local char, hum, root = getChar()
			local cam = Workspace.CurrentCamera
			if char and hum and hum.Health > 0 and root and cam and anchorPos then
				local dist = (root.Position - anchorPos).Magnitude
				if dist <= ATTACK_RANGE then
					-- Hướng camera nhìn xuống cụm quái bên dưới
					cam.CFrame = CFrame.lookAt(cam.CFrame.Position, anchorPos)

					-- Đưa chuột về tâm cụm quái trên màn hình nếu đang mở chuột
					local screenPos, onScreen = cam:WorldToViewportPoint(anchorPos)
					if onScreen and screenPos.Z > 0 then
						pcall(function()
							VirtualInputManager:SendMouseMoveEvent(screenPos.X, screenPos.Y, game)
						end)
					end

					-- Đánh thường bằng Tool đang cầm
					local tool = char:FindFirstChildOfClass("Tool")
					if tool then
						pcall(function() tool:Activate() end)
					end

					-- Tung chiêu
					for _, keyName in ipairs(SKILL_KEYS) do
						if not farming then break end
						local kc = Enum.KeyCode[keyName]
						if kc then
							pcall(function()
								VirtualInputManager:SendKeyEvent(true, kc, false, game)
								task.wait(0.05)
								VirtualInputManager:SendKeyEvent(false, kc, false, game)
							end)
							task.wait(0.25)
						end
					end
				end
			end
			task.wait(0.15)
		else
			task.wait(0.3)
		end
	end
end)
