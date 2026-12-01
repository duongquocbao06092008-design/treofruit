-- ==========================================================================
-- BL-STYLE ABOVE-HEAD GATHER & AUTO ATTACK (WITH UI TOGGLE)
-- ==========================================================================
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local lp = Players.LocalPlayer
local pgui = lp:WaitForChild("PlayerGui")

local oldUI = pgui:FindFirstChild("AboveFarmTest_UI")
if oldUI then oldUI:Destroy() end

local GATHER_RANGE = 1000
local aboveHeight = 11 -- Độ cao đứng trên tâm quái (8 - 16 studs)
local ATTACK_RANGE = 45
local SKILL_KEYS = { "Z", "X", "C", "V" }

local sg = Instance.new("ScreenGui")
sg.Name = "AboveFarmTest_UI"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 9999
sg.Parent = pgui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 244, 0, 122)
frame.Position = UDim2.new(0.5, -122, 0.14, 0)
frame.BackgroundColor3 = Color3.fromRGB(24, 25, 29)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = sg
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 7)

local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(255, 185, 55)
stroke.Thickness = 1.5

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -12, 0, 30)
toggleBtn.Position = UDim2.new(0, 6, 0, 6)
toggleBtn.BackgroundColor3 = Color3.fromRGB(55, 58, 65)
toggleBtn.Text = "GOM + TRÊN ĐẦU + ĐÁNH: TẮT"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.TextSize = 11
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.Parent = frame
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 5)

local downBtn = Instance.new("TextButton")
downBtn.Size = UDim2.new(0, 44, 0, 26)
downBtn.Position = UDim2.new(0, 6, 0, 42)
downBtn.BackgroundColor3 = Color3.fromRGB(160, 55, 55)
downBtn.Text = "- CAO"
downBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
downBtn.TextSize = 10
downBtn.Font = Enum.Font.GothamBold
downBtn.Parent = frame
Instance.new("UICorner", downBtn).CornerRadius = UDim.new(0, 5)

local heightLbl = Instance.new("TextLabel")
heightLbl.Size = UDim2.new(1, -104, 0, 26)
heightLbl.Position = UDim2.new(0, 52, 0, 42)
heightLbl.BackgroundColor3 = Color3.fromRGB(36, 38, 44)
heightLbl.Text = "Độ cao trên quái: " .. aboveHeight
heightLbl.TextColor3 = Color3.fromRGB(255, 225, 110)
heightLbl.TextSize = 11
heightLbl.Font = Enum.Font.GothamBold
heightLbl.Parent = frame
Instance.new("UICorner", heightLbl).CornerRadius = UDim.new(0, 5)

local upBtn = Instance.new("TextButton")
upBtn.Size = UDim2.new(0, 44, 0, 26)
upBtn.Position = UDim2.new(1, -50, 0, 42)
upBtn.BackgroundColor3 = Color3.fromRGB(45, 140, 75)
upBtn.Text = "+ CAO"
upBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
upBtn.TextSize = 10
upBtn.Font = Enum.Font.GothamBold
upBtn.Parent = frame
Instance.new("UICorner", upBtn).CornerRadius = UDim.new(0, 5)

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -12, 0, 42)
statusLbl.Position = UDim2.new(0, 6, 0, 72)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Bấm nút trên để bật gom + đứng trên đầu + đánh"
statusLbl.TextColor3 = Color3.fromRGB(190, 230, 200)
statusLbl.TextSize = 10
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextWrapped = true
statusLbl.Parent = frame

local farming = false
local anchorPos = nil
local mobCache = {}
local savedSpeed = setmetatable({}, { __mode = "k" })
local lastScan = 0

local function setStatus(txt)
	if statusLbl and statusLbl.Parent and statusLbl.Text ~= txt then
		statusLbl.Text = txt
	end
end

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

local function restoreMobs()
	for i = 1, #mobCache do
		local m = mobCache[i]
		if m.hum and m.hum.Parent and savedSpeed[m.hum] then
			m.hum.WalkSpeed = savedSpeed[m.hum]
			savedSpeed[m.hum] = nil
		end
	end
	table.clear(mobCache)
	anchorPos = nil
end

local function scanMobs(originPos)
	table.clear(mobCache)
	local children = Workspace:GetChildren()
	for i = 1, #children do
		local obj = children[i]
		if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
			local hum = obj:FindFirstChildOfClass("Humanoid")
			local root = hum and hum.Health > 0 and hum.MaxHealth < 1e9 and getMobRoot(obj)
			if root and root:IsA("BasePart") and (root.Position - originPos).Magnitude <= GATHER_RANGE then
				mobCache[#mobCache + 1] = { model = obj, hum = hum, root = root }
			end
		end
	end
end

downBtn.MouseButton1Click:Connect(function()
	aboveHeight = math.max(5, aboveHeight - 1)
	heightLbl.Text = "Độ cao trên quái: " .. aboveHeight
end)

upBtn.MouseButton1Click:Connect(function()
	aboveHeight = math.min(25, aboveHeight + 1)
	heightLbl.Text = "Độ cao trên quái: " .. aboveHeight
end)

toggleBtn.MouseButton1Click:Connect(function()
	farming = not farming
	anchorPos = nil
	lastScan = 0
	if farming then
		toggleBtn.Text = "GOM + TRÊN ĐẦU + ĐÁNH: BẬT ✓"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 70)
		setStatus("Đang quét quái...")
	else
		toggleBtn.Text = "GOM + TRÊN ĐẦU + ĐÁNH: TẮT"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(55, 58, 65)
		restoreMobs()
		setStatus("Đã tắt.")
	end
end)

-- Quét quái mỗi 0.7s
task.spawn(function()
	while sg.Parent do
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

-- Ghim quái vào 1 điểm bên dưới + giữ nhân vật lơ lửng phía trên
RunService.Heartbeat:Connect(function()
	if not sg.Parent or not farming then return end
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
		setStatus("Không còn quái sống trong tầm...")
		return
	end

	if not anchorPos then
		local p = aliveTargets[1].root.Position
		anchorPos = Vector3.new(p.X, p.Y, p.Z)
	end

	local hoverCF = CFrame.new(anchorPos.X, anchorPos.Y + aboveHeight, anchorPos.Z)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = hoverCF

	local mobCF = CFrame.new(anchorPos)
	for i = 1, #aliveTargets do
		local m = aliveTargets[i]
		if not savedSpeed[m.hum] then
			savedSpeed[m.hum] = m.hum.WalkSpeed
		end
		m.root.CanCollide = false
		m.root.AssemblyLinearVelocity = Vector3.zero
		m.root.AssemblyAngularVelocity = Vector3.zero
		m.root.CFrame = mobCF
		m.hum.WalkSpeed = 0
	end

	setStatus(string.format("Gom %d quái | Cao +%d studs", #aliveTargets, aboveHeight))
end)

-- Aim xuống cụm quái + đánh thường M1 + tung chiêu
task.spawn(function()
	while sg.Parent do
		if farming and anchorPos then
			local char, hum, root = getChar()
			local cam = Workspace.CurrentCamera
			if char and hum and hum.Health > 0 and root and cam then
				if (root.Position - anchorPos).Magnitude <= ATTACK_RANGE then
					cam.CFrame = CFrame.lookAt(cam.CFrame.Position, anchorPos)

					local screenPos, onScreen = cam:WorldToViewportPoint(anchorPos)
					if onScreen and screenPos.Z > 0 then
						pcall(function()
							VirtualInputManager:SendMouseMoveEvent(screenPos.X, screenPos.Y, game)
						end)
					end

					local tool = char:FindFirstChildOfClass("Tool")
					if tool then
						pcall(function() tool:Activate() end)
					end

					for _, keyName in ipairs(SKILL_KEYS) do
						if not farming or not anchorPos then break end
						local kc = Enum.KeyCode[keyName]
						if kc then
							pcall(function()
								VirtualInputManager:SendKeyEvent(true, kc, false, game)
								task.wait(0.05)
								VirtualInputManager:SendKeyEvent(false, kc, false, game)
							end)
							task.wait(0.22)
						end
					end
				end
			end
			task.wait(0.12)
		else
			task.wait(0.3)
		end
	end
end)

sg.Destroying:Connect(function()
	farming = false
	restoreMobs()
end)
