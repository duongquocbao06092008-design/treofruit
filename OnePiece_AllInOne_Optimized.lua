-- ==========================================================================
-- ONE PIECE ALL-IN-ONE HUB (FULL OPTIMIZED)
-- Gộp & Tối ưu: Movement (Mượt 300+) + Mob Gather + Fruit ESP + Auto Quest
-- ==========================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local lp = Players.LocalPlayer
local pgui = lp:WaitForChild("PlayerGui")
local env = (type(getgenv) == "function" and getgenv()) or shared or _G

-- ==================== CẤU HÌNH CHUNG ====================
env.Speed = env.Speed or 50
env.InfJumpEnabled = env.InfJumpEnabled or false
env.FlyEnabled = env.FlyEnabled or false
env.FlySpeed = env.FlySpeed or 300

local FLY_KEY = Enum.KeyCode.H
local INFJUMP_KEY = Enum.KeyCode.J
local UI_TOGGLE_KEY = Enum.KeyCode.RightControl

-- Xóa toàn bộ UI cũ (nếu chạy lại) để tránh chồng vòng lặp gây lag
local OLD_UI_NAMES = {
	"MegaControlUI", "MobGather_UI", "F_ESP", "AllInOne_HubUI",
	"AutoQuest_UI", "InstantQuest_UI", "DirectQuest_UI",
	"AllInOneQuest_UI", "AutoNearQuest_UI", "AutoQuest_OptimizedUI", "QuestSpy_UI"
}
local coreGuiOk, coreGui = pcall(function() return game:GetService("CoreGui") end)
for i = 1, #OLD_UI_NAMES do
	local name = OLD_UI_NAMES[i]
	if coreGuiOk and coreGui then
		local oldC = coreGui:FindFirstChild(name)
		if oldC then pcall(oldC.Destroy, oldC) end
	end
	local oldP = pgui:FindFirstChild(name)
	if oldP then oldP:Destroy() end
end

-- Chỉ tạo 1 ScreenGui duy nhất cho toàn bộ tính năng
local sg = Instance.new("ScreenGui")
sg.Name = "AllInOne_HubUI"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 9999
sg.Parent = pgui

-- ==================== TIỆN ÍCH CHUNG & CACHE NHÂN VẬT ====================
local activeConns = {}
local cleanupCallbacks = {}

local function trackConn(conn)
	if conn then
		activeConns[#activeConns + 1] = conn
	end
	return conn
end

local function onCleanup(fn)
	cleanupCallbacks[#cleanupCallbacks + 1] = fn
end

local function setText(obj, txt)
	if obj and obj.Text ~= txt then
		obj.Text = txt
	end
end

local curChar = lp.Character
local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid") or nil
local curRoot = curChar and curChar:FindFirstChild("HumanoidRootPart") or nil
local charChangedCallbacks = {}

local function bindCharacter(char)
	curChar = char
	curHum = nil
	curRoot = nil
	if char then
		curHum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
		curRoot = char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart", 5)
	end
	for i = 1, #charChangedCallbacks do
		pcall(charChangedCallbacks[i], curChar, curHum, curRoot)
	end
end

local function getCharState()
	local char = curChar
	if not char or not char.Parent then
		char = lp.Character
		curChar = char
		curHum = nil
		curRoot = nil
	end
	if not char then return nil, nil, nil end
	if not curHum or not curHum.Parent then
		curHum = char:FindFirstChildOfClass("Humanoid")
	end
	if not curRoot or not curRoot.Parent then
		curRoot = char:FindFirstChild("HumanoidRootPart")
	end
	return char, curHum, curRoot
end

trackConn(lp.CharacterAdded:Connect(function(char)
	if not sg.Parent then return end
	bindCharacter(char)
end))

trackConn(lp.CharacterRemoving:Connect(function()
	curChar, curHum, curRoot = nil, nil, nil
end))

-- ==========================================================================
-- 1. MENU MOVEMENT (SPEED / INF JUMP / FLY - MƯỢT TỐC ĐỘ CAO 300+)
-- ==========================================================================
do
	local UP_VEC = Vector3.new(0, 1, 0)
	local HOVER_VEL = Vector3.new(0, 0.1, 0)

	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "MovementMenu"
	MainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
	MainFrame.Position = UDim2.new(0.05, 0, 0.25, 0)
	MainFrame.Size = UDim2.new(0, 170, 0, 210)
	MainFrame.Active = true
	MainFrame.Draggable = true
	MainFrame.Parent = sg
	Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 8)

	local Title = Instance.new("TextLabel")
	Title.BackgroundTransparency = 1
	Title.Size = UDim2.new(1, 0, 0, 30)
	Title.Font = Enum.Font.SourceSansBold
	Title.Text = "MEGA CHEAT MENU"
	Title.TextColor3 = Color3.fromRGB(255, 255, 255)
	Title.TextSize = 14
	Title.Parent = MainFrame

	local function createToggle(name, keyText, pos, defaultState, callback)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.85, 0, 0, 30)
		btn.Position = pos
		btn.Font = Enum.Font.SourceSansBold
		btn.TextSize = 12
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Parent = MainFrame
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)

		local function updateUI(state)
			if state then
				btn.BackgroundColor3 = Color3.fromRGB(46, 139, 87)
				btn.Text = name .. ": BẬT (" .. keyText .. ")"
			else
				btn.BackgroundColor3 = Color3.fromRGB(178, 34, 34)
				btn.Text = name .. ": TẮT (" .. keyText .. ")"
			end
		end
		updateUI(defaultState)
		btn.MouseButton1Click:Connect(callback)
		return updateUI
	end

	local function createInput(placeholder, text, pos, callback)
		local box = Instance.new("TextBox")
		box.Size = UDim2.new(0.85, 0, 0, 30)
		box.Position = pos
		box.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
		box.Font = Enum.Font.SourceSansBold
		box.Text = text
		box.PlaceholderText = placeholder
		box.TextColor3 = Color3.fromRGB(0, 255, 150)
		box.TextSize = 14
		box.Parent = MainFrame
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)

		local lastValid = text
		box.FocusLost:Connect(function()
			local num = tonumber(box.Text)
			if num then
				lastValid = tostring(num)
				callback(num)
			else
				box.Text = lastValid
			end
		end)
	end

	createInput("Tốc độ chạy...", tostring(env.Speed), UDim2.new(0.075, 0, 0, 35), function(val)
		env.Speed = val
		local _, hum = getCharState()
		if not env.FlyEnabled and hum and hum.Parent then
			hum.WalkSpeed = val
		end
	end)

	local updateJumpUI
	updateJumpUI = createToggle("INF JUMP", "J", UDim2.new(0.075, 0, 0, 70), env.InfJumpEnabled, function()
		env.InfJumpEnabled = not env.InfJumpEnabled
		updateJumpUI(env.InfJumpEnabled)
	end)

	local flyConnection = nil
	local function stopFlying()
		if flyConnection then
			flyConnection:Disconnect()
			flyConnection = nil
		end
		local _, hum, hrp = getCharState()
		if hum and hum.Parent then
			pcall(hum.ChangeState, hum, Enum.HumanoidStateType.GettingUp)
			hum.WalkSpeed = env.Speed
		end
		if hrp and hrp.Parent then
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end

	local function startFlying()
		local char, humanoid, hrp = getCharState()
		if not (char and humanoid and hrp) then return end

		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		if flyConnection then flyConnection:Disconnect() end

		local flyPos = hrp.Position

		flyConnection = RunService.Heartbeat:Connect(function(dt)
			local cam = Workspace.CurrentCamera
			if not env.FlyEnabled or not sg.Parent or not char.Parent or not hrp.Parent or not cam then
				stopFlying()
				return
			end

			if (hrp.Position - flyPos).Magnitude > 25 then
				flyPos = hrp.Position
			end

			local camCF = cam.CFrame
			local lv = camCF.LookVector
			local rv = camCF.RightVector
			local moveDir = Vector3.zero

			if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += lv end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= lv end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += rv end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= rv end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir += UP_VEC end
			if UserInputService:IsKeyDown(Enum.KeyCode.E) then moveDir -= UP_VEC end

			local velocity = (moveDir.Magnitude > 0) and (moveDir.Unit * env.FlySpeed) or HOVER_VEL
			flyPos += velocity * dt

			hrp.AssemblyLinearVelocity = velocity
			hrp.CFrame = CFrame.new(flyPos, flyPos + Vector3.new(lv.X, 0, lv.Z))
		end)
	end

	local updateFlyUI
	updateFlyUI = createToggle("FLY", "H", UDim2.new(0.075, 0, 0, 105), env.FlyEnabled, function()
		env.FlyEnabled = not env.FlyEnabled
		updateFlyUI(env.FlyEnabled)
		if env.FlyEnabled then startFlying() else stopFlying() end
	end)

	createInput("Tốc độ bay...", tostring(env.FlySpeed), UDim2.new(0.075, 0, 0, 140), function(val)
		env.FlySpeed = val
	end)

	local Subtitle = Instance.new("TextLabel")
	Subtitle.BackgroundTransparency = 1
	Subtitle.Position = UDim2.new(0, 0, 0, 180)
	Subtitle.Size = UDim2.new(1, 0, 0, 25)
	Subtitle.Font = Enum.Font.SourceSansItalic
	Subtitle.Text = "[R-Ctrl] Ẩn/Hiện Menu"
	Subtitle.TextColor3 = Color3.fromRGB(150, 150, 150)
	Subtitle.TextSize = 11
	Subtitle.Parent = MainFrame

	charChangedCallbacks[#charChangedCallbacks + 1] = function(_, hum)
		env.FlyEnabled = false
		updateFlyUI(false)
		stopFlying()
		if hum and hum.Parent then
			hum.WalkSpeed = env.Speed
		end
	end

	if env.FlyEnabled then startFlying() end

	trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not sg.Parent or gameProcessed then return end
		local code = input.KeyCode
		if code == FLY_KEY then
			env.FlyEnabled = not env.FlyEnabled
			updateFlyUI(env.FlyEnabled)
			if env.FlyEnabled then startFlying() else stopFlying() end
		elseif code == INFJUMP_KEY then
			env.InfJumpEnabled = not env.InfJumpEnabled
			updateJumpUI(env.InfJumpEnabled)
		elseif code == UI_TOGGLE_KEY then
			MainFrame.Visible = not MainFrame.Visible
		end
	end))

	trackConn(UserInputService.JumpRequest:Connect(function()
		if not sg.Parent or not env.InfJumpEnabled or env.FlyEnabled then return end
		local _, hum = getCharState()
		if hum and hum.Parent then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end))

	trackConn(RunService.Heartbeat:Connect(function()
		if not sg.Parent or env.FlyEnabled then return end
		local _, hum = getCharState()
		if hum and hum.Parent and hum.WalkSpeed ~= env.Speed then
			hum.WalkSpeed = env.Speed
		end
	end))

	onCleanup(stopFlying)
end

-- ==========================================================================
-- 2. GOM QUÁI (MOB GATHER - ĐỒNG BỘ HITBOX & SERVER DMG)
-- ==========================================================================
do
	local GATHER_DISTANCE = 12 -- Rút xuống 10 studs để nằm gọn trong hitbox đánh thường
	local gatherRange = 1000
	local MIN_RANGE = 50
	local MAX_RANGE = 5000
	local RANGE_STEP = 150
	local FREEZE_MOB = true
	local OFFSET_CF = CFrame.new(0, 0, -GATHER_DISTANCE)

	local bar = Instance.new("Frame")
	bar.Name = "MobGatherBar"
	bar.Size = UDim2.new(0, 326, 0, 32)
	bar.Position = UDim2.new(0.5, -163, 0, 42)
	bar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	bar.BackgroundTransparency = 0.2
	bar.BorderSizePixel = 0
	bar.Parent = sg
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 6)

	local toggleGatherBtn = Instance.new("TextButton")
	toggleGatherBtn.Size = UDim2.new(0, 170, 1, -4)
	toggleGatherBtn.Position = UDim2.new(0, 2, 0, 2)
	toggleGatherBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
	toggleGatherBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggleGatherBtn.TextSize = 12
	toggleGatherBtn.Font = Enum.Font.GothamBold
	toggleGatherBtn.Text = "GOM ALL MOB: TẮT (0)"
	toggleGatherBtn.Parent = bar
	Instance.new("UICorner", toggleGatherBtn).CornerRadius = UDim.new(0, 5)

	local minusBtn = Instance.new("TextButton")
	minusBtn.Size = UDim2.new(0, 28, 1, -4)
	minusBtn.Position = UDim2.new(0, 176, 0, 2)
	minusBtn.BackgroundColor3 = Color3.fromRGB(160, 50, 50)
	minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	minusBtn.TextSize = 16
	minusBtn.Font = Enum.Font.GothamBold
	minusBtn.Text = "-"
	minusBtn.Parent = bar
	Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 5)

	local rangeLbl = Instance.new("TextLabel")
	rangeLbl.Size = UDim2.new(0, 86, 1, 0)
	rangeLbl.Position = UDim2.new(0, 206, 0, 0)
	rangeLbl.BackgroundTransparency = 1
	rangeLbl.TextColor3 = Color3.fromRGB(255, 220, 100)
	rangeLbl.TextSize = 12
	rangeLbl.Font = Enum.Font.GothamBold
	rangeLbl.Text = "Tầm: " .. gatherRange
	rangeLbl.Parent = bar

	local plusBtn = Instance.new("TextButton")
	plusBtn.Size = UDim2.new(0, 28, 1, -4)
	plusBtn.Position = UDim2.new(0, 295, 0, 2)
	plusBtn.BackgroundColor3 = Color3.fromRGB(40, 140, 70)
	plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	plusBtn.TextSize = 16
	plusBtn.Font = Enum.Font.GothamBold
	plusBtn.Text = "+"
	plusBtn.Parent = bar
	Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 5)

	local gatherEnabled = false
	local cachedMobs = {}
	local savedWalkSpeed = setmetatable({}, { __mode = "k" })
	local lastScan = 0
	local lastShownCount = -1

	-- Mở rộng SimulationRadius để Client giữ quyền đồng bộ vị trí quái lên Server
	local function claimNetworkOwnership()
		pcall(function()
			if type(sethiddenproperty) == "function" then
				sethiddenproperty(lp, "SimulationRadius", math.huge)
			elseif type(setsimulationradius) == "function" then
				setsimulationradius(math.huge, math.huge)
			end
		end)
	end

	local function getMobRoot(model)
		return model:FindFirstChild("HumanoidRootPart")
			or model.PrimaryPart
			or model:FindFirstChild("Torso")
			or model:FindFirstChild("UpperTorso")
	end

	local function restoreMobs()
		for i = 1, #cachedMobs do
			local entry = cachedMobs[i]
			local hum = entry.hum
			if hum and hum.Parent and savedWalkSpeed[hum] then
				hum.WalkSpeed = savedWalkSpeed[hum]
				savedWalkSpeed[hum] = nil
			end
		end
		table.clear(cachedMobs)
		lastShownCount = -1
	end

	toggleGatherBtn.MouseButton1Click:Connect(function()
		gatherEnabled = not gatherEnabled
		if gatherEnabled then
			toggleGatherBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 70)
			toggleGatherBtn.Text = "GOM ALL MOB: BẬT..."
			lastScan = 0
			lastShownCount = -1
			claimNetworkOwnership()
		else
			toggleGatherBtn.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
			toggleGatherBtn.Text = "GOM ALL MOB: TẮT (0)"
			restoreMobs()
		end
	end)

	minusBtn.MouseButton1Click:Connect(function()
		gatherRange = math.max(MIN_RANGE, gatherRange - RANGE_STEP)
		rangeLbl.Text = "Tầm: " .. gatherRange
		lastScan = 0
	end)

	plusBtn.MouseButton1Click:Connect(function()
		gatherRange = math.min(MAX_RANGE, gatherRange + RANGE_STEP)
		rangeLbl.Text = "Tầm: " .. gatherRange
		lastScan = 0
	end)

	local function scanAllMobs(myPos)
		table.clear(cachedMobs)
		local children = Workspace:GetChildren()
		for i = 1, #children do
			local obj = children[i]
			if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
				local hum = obj:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 and hum.MaxHealth < 1e9 then
					local root = getMobRoot(obj)
					if root and root:IsA("BasePart") and (root.Position - myPos).Magnitude <= gatherRange then
						cachedMobs[#cachedMobs + 1] = {
							model = obj,
							hum = hum,
							root = root
						}
					end
				end
			end
		end
	end

	-- Quét danh sách quái theo chu kỳ 0.7s (nhẹ CPU)
	task.spawn(function()
		while sg.Parent do
			if gatherEnabled then
				local _, _, myRoot = getCharState()
				if myRoot and myRoot.Parent then
					local now = os.clock()
					if now - lastScan >= 0.7 then
						lastScan = now
						claimNetworkOwnership()
						scanAllMobs(myRoot.Position)
					end
				end
				task.wait(0.25)
			else
				task.wait(0.4)
			end
		end
	end)

	-- Ghim tọa độ quái theo nhịp vật lý Heartbeat để không bị giật về vị trí Server
	trackConn(RunService.Heartbeat:Connect(function()
		if not sg.Parent or not gatherEnabled then return end
		local _, _, myRoot = getCharState()
		if not (myRoot and myRoot.Parent) then return end

		local targetCF = myRoot.CFrame * OFFSET_CF
		local aliveCount = 0

		for i = 1, #cachedMobs do
			local entry = cachedMobs[i]
			local hum = entry.hum
			local root = entry.root
			if entry.model.Parent and hum.Parent and root.Parent and hum.Health > 0 then
				aliveCount += 1
				-- Chỉ tắt CanCollide ở HumanoidRootPart, giữ nguyên Torso/Limbs để ăn hitbox
				if root.CanCollide then
					root.CanCollide = false
				end
				root.CFrame = targetCF
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero

				if FREEZE_MOB then
					if not savedWalkSpeed[hum] then
						savedWalkSpeed[hum] = hum.WalkSpeed
					end
					if hum.WalkSpeed ~= 0 then
						hum.WalkSpeed = 0
					end
				end
			end
		end

		if aliveCount ~= lastShownCount then
			lastShownCount = aliveCount
			setText(toggleGatherBtn, string.format("GOM ALL MOB: BẬT (%d)", aliveCount))
		end
	end))

	onCleanup(restoreMobs)
end

-- ==========================================================================
-- 3. ESP FRUIT (QUÉT SÂU CHIA LÔ NHẸ MÁY)
-- ==========================================================================
do
	local banner = Instance.new("TextLabel")
	banner.Name = "FruitESPBanner"
	banner.Size = UDim2.new(0, 320, 0, 26)
	banner.Position = UDim2.new(0.5, -190, 0, 8)
	banner.BackgroundTransparency = 0.35
	banner.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	banner.TextColor3 = Color3.fromRGB(200, 255, 200)
	banner.TextSize = 13
	banner.Font = Enum.Font.GothamBold
	banner.Text = "ESP: Đang quét sâu toàn map..."
	banner.Parent = sg
	Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 5)

	local testBtn = Instance.new("TextButton")
	testBtn.Name = "FruitESPTest"
	testBtn.Size = UDim2.new(0, 56, 0, 26)
	testBtn.Position = UDim2.new(0.5, 136, 0, 8)
	testBtn.BackgroundColor3 = Color3.fromRGB(210, 110, 0)
	testBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	testBtn.TextSize = 12
	testBtn.Font = Enum.Font.GothamBold
	testBtn.Text = "TEST"
	testBtn.Parent = sg
	Instance.new("UICorner", testBtn).CornerRadius = UDim.new(0, 5)

	local MAX_SLOTS = 8
	local labels = table.create(MAX_SLOTS)
	for i = 1, MAX_SLOTS do
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0, 180, 0, 38)
		lbl.AnchorPoint = Vector2.new(0.5, 0.5)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.fromRGB(255, 205, 0)
		lbl.TextStrokeTransparency = 0.2
		lbl.TextSize = 14
		lbl.Font = Enum.Font.GothamBold
		lbl.Visible = false
		lbl.Parent = sg
		labels[i] = lbl
	end

	local SKIP_CONTAINERS = {
		Terrain = true, Camera = true, Chests = true, Weapons = true,
		Quests = true, NPCs = true, Cooldowns = true, Ships = true
	}

	local IGNORE_WORDS = {
		"tree", "bush", "leaf", "leaves", "island", "windmill",
		"blade", "ship", "boat", "wall", "floor", "ground", "chest", "spawn"
	}

	local SHORT_PATTERNS = {
		"%f[%a]gomu%f[%A]", "%f[%a]bomb%f[%A]", "%f[%a]chop%f[%A]", "%f[%a]goro%f[%A]",
		"%f[%a]magma%f[%A]", "%f[%a]ice%f[%A]", "%f[%a]mera%f[%A]", "%f[%a]spin%f[%A]",
		"%f[%a]suke%f[%A]", "%f[%a]string%f[%A]", "%f[%a]ope%f[%A]", "%f[%a]pika%f[%A]",
		"%f[%a]phoenix%f[%A]", "%f[%a]gura%f[%A]", "%f[%a]yami%f[%A]", "%f[%a]yamigura%f[%A]"
	}

	local LABEL_OFFSET = Vector3.new(0, 2, 0)

	local function matchFruitName(name)
		local s = string.lower(name)
		for i = 1, #IGNORE_WORDS do
			if string.find(s, IGNORE_WORDS[i], 1, true) then
				return false, false
			end
		end
		if string.find(s, "fruit", 1, true) then
			return true, true
		end
		for i = 1, #SHORT_PATTERNS do
			if string.find(s, SHORT_PATTERNS[i]) then
				return true, false
			end
		end
		return false, false
	end

	local function isHeldOrSkipped(obj)
		local p = obj.Parent
		while p and p ~= Workspace do
			if SKIP_CONTAINERS[p.Name] or p:FindFirstChildOfClass("Humanoid") then
				return true
			end
			p = p.Parent
		end
		return false
	end

	local function isInteractable(obj)
		return obj:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
			or obj:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
			or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
	end

	local function getTargetPart(obj)
		if obj:IsA("BasePart") then
			if obj.Size.Magnitude > 35 then return nil end
			return obj
		end
		if obj:IsA("Model") then
			local ok, extSize = pcall(obj.GetExtentsSize, obj)
			if ok and extSize.Magnitude > 35 then return nil end
		end
		local part = obj:FindFirstChild("Handle")
			or (obj:IsA("Model") and obj.PrimaryPart)
			or obj:FindFirstChildWhichIsA("BasePart", true)
		if not part or part.Size.Magnitude > 35 then return nil end
		return part
	end

	local function evaluateCandidate(obj, nestedInModel)
		if not obj or not obj.Parent then return nil end
		if obj:IsA("Tool") then
			if isHeldOrSkipped(obj) then return nil end
			local part = getTargetPart(obj)
			if part then return obj, part, obj.Name end
			return nil
		end
		if not (obj:IsA("Model") or obj:IsA("BasePart")) then return nil end
		if obj:FindFirstChildOfClass("Humanoid") then return nil end
		local matched, hasFruitWord = matchFruitName(obj.Name)
		if not matched then return nil end
		if nestedInModel and not hasFruitWord and not isInteractable(obj) then
			return nil
		end
		local part = getTargetPart(obj)
		if not part then return nil end
		return obj, part, obj.Name
	end

	local found = {}
	local loggedObjs = setmetatable({}, { __mode = "k" })
	local scanCount = 0
	local forceRescan = false

	local function logOnce(obj, displayName)
		if loggedObjs[obj] then return end
		loggedObjs[obj] = true
		print(string.format("[ESP] Phát hiện: %s | Loại: %s | Vị trí: %s", displayName, obj.ClassName, obj:GetFullName()))
	end

	trackConn(Workspace.DescendantAdded:Connect(function(obj)
		if not sg.Parent then return end
		if obj:IsA("Tool") or (obj:IsA("Model") and matchFruitName(obj.Name)) then
			forceRescan = true
		end
	end))

	local NODES_PER_FRAME = 180
	task.spawn(function()
		local stack = {}
		local depthFlags = {}
		local nextFound = {}
		local seen = {}

		while sg.Parent do
			table.clear(stack)
			table.clear(depthFlags)
			table.clear(nextFound)
			table.clear(seen)

			local topChildren = Workspace:GetChildren()
			for i = 1, #topChildren do
				local c = topChildren[i]
				if not SKIP_CONTAINERS[c.Name] then
					stack[#stack + 1] = c
					depthFlags[#depthFlags + 1] = false
				end
			end

			local processed = 0
			while #stack > 0 and sg.Parent do
				local idx = #stack
				local node = stack[idx]
				local inModel = depthFlags[idx]
				stack[idx] = nil
				depthFlags[idx] = nil

				processed += 1
				if node and node.Parent then
					if node:IsA("Tool") then
						local obj, part, dName = evaluateCandidate(node, inModel)
						if obj and not seen[obj] and #nextFound < MAX_SLOTS then
							seen[obj] = true
							nextFound[#nextFound + 1] = { obj = obj, part = part, name = dName }
							logOnce(obj, dName)
						end
					elseif node:IsA("Model") then
						if not node:FindFirstChildOfClass("Humanoid") then
							local obj, part, dName = evaluateCandidate(node, inModel)
							if obj and not seen[obj] and #nextFound < MAX_SLOTS then
								seen[obj] = true
								nextFound[#nextFound + 1] = { obj = obj, part = part, name = dName }
								logOnce(obj, dName)
							else
								local children = node:GetChildren()
								for i = 1, #children do
									local child = children[i]
									if not SKIP_CONTAINERS[child.Name] then
										stack[#stack + 1] = child
										depthFlags[#depthFlags + 1] = true
									end
								end
							end
						end
					elseif node:IsA("Folder") then
						if not SKIP_CONTAINERS[node.Name] then
							local children = node:GetChildren()
							for i = 1, #children do
								local child = children[i]
								if not SKIP_CONTAINERS[child.Name] then
									stack[#stack + 1] = child
									depthFlags[#depthFlags + 1] = inModel
								end
							end
						end
					elseif node:IsA("BasePart") then
						local obj, part, dName = evaluateCandidate(node, inModel)
						if obj and not seen[obj] and #nextFound < MAX_SLOTS then
							seen[obj] = true
							nextFound[#nextFound + 1] = { obj = obj, part = part, name = dName }
							logOnce(obj, dName)
						end
					elseif node:IsA("StringValue") and node.Value ~= "" then
						local matchedVal = matchFruitName(node.Value)
						local p = node.Parent
						if matchedVal and p and p ~= Workspace and (p:IsA("Model") or p:IsA("BasePart"))
							and not p:FindFirstChildOfClass("Humanoid") and not seen[p] and #nextFound < MAX_SLOTS then
							local part = getTargetPart(p)
							if part then
								seen[p] = true
								nextFound[#nextFound + 1] = { obj = p, part = part, name = node.Value }
								logOnce(p, node.Value)
							end
						end
					end
				end

				if processed >= NODES_PER_FRAME then
					processed = 0
					task.wait()
				end
			end

			table.clear(found)
			for i = 1, #nextFound do
				found[i] = nextFound[i]
			end
			scanCount += 1

			local waitEnd = os.clock() + 2.5
			while sg.Parent and os.clock() < waitEnd do
				if forceRescan then
					forceRescan = false
					task.wait(0.2)
					break
				end
				task.wait(0.25)
			end
		end
	end)

	testBtn.MouseButton1Click:Connect(function()
		local _, _, root = getCharState()
		if not root then return end

		local oldFake = Workspace:FindFirstChild("_ESPTestWrapper")
		if oldFake then oldFake:Destroy() end

		local wrapper = Instance.new("Model")
		wrapper.Name = "_ESPTestWrapper"

		local fake = Instance.new("Model")
		fake.Name = "DevilFruit"

		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Shape = Enum.PartType.Ball
		handle.Size = Vector3.new(2, 2, 2)
		handle.Color = Color3.fromRGB(170, 0, 255)
		handle.Material = Enum.Material.Neon
		handle.Anchored = true
		handle.CanCollide = false
		handle.CFrame = root.CFrame * CFrame.new(0, 2, -25)
		handle.Parent = fake

		fake.Parent = wrapper
		wrapper.Parent = Workspace
		forceRescan = true

		task.delay(5, function()
			if wrapper and wrapper.Parent then wrapper:Destroy() end
		end)
	end)

	task.spawn(function()
		local COLOR_FOUND_TXT = Color3.fromRGB(255, 220, 0)
		local COLOR_FOUND_BG = Color3.fromRGB(130, 40, 0)
		local COLOR_IDLE_TXT = Color3.fromRGB(180, 255, 180)
		local COLOR_IDLE_BG = Color3.fromRGB(20, 20, 20)
		local wasFoundState = false
		local anyLabelVisible = false

		while sg.Parent do
			local count = #found
			if count == 0 then
				if anyLabelVisible then
					for i = 1, MAX_SLOTS do
						labels[i].Visible = false
					end
					anyLabelVisible = false
				end
				if wasFoundState then
					wasFoundState = false
					banner.TextColor3 = COLOR_IDLE_TXT
					banner.BackgroundColor3 = COLOR_IDLE_BG
				end
				setText(banner, string.format("ESP SÂU BẬT | Chưa có trái (Quét #%d)", scanCount))
				task.wait(0.5)
			else
				local cam = Workspace.CurrentCamera
				local _, _, root = getCharState()
				local rootPos = root and root.Position
				local firstBanner = nil
				anyLabelVisible = false

				for i = 1, MAX_SLOTS do
					local lbl = labels[i]
					local item = found[i]
					if item and item.obj and item.obj.Parent and item.part and item.part.Parent
						and item.obj:IsDescendantOf(Workspace)
						and not isHeldOrSkipped(item.obj)
						and cam then

						local dist = rootPos and math.floor((rootPos - item.part.Position).Magnitude) or 0
						if not firstBanner then
							firstBanner = string.format("PHÁT HIỆN: %s [%d studs]", item.name, dist)
						end
						local v, onScreen = cam:WorldToViewportPoint(item.part.Position + LABEL_OFFSET)
						if onScreen and v.Z > 0 then
							lbl.Position = UDim2.fromOffset(v.X, v.Y)
							setText(lbl, string.format("● %s\n[%d studs]", item.name, dist))
							if not lbl.Visible then lbl.Visible = true end
							anyLabelVisible = true
						elseif lbl.Visible then
							lbl.Visible = false
						end
					elseif lbl.Visible then
						lbl.Visible = false
					end
				end

				if firstBanner then
					if not wasFoundState then
						wasFoundState = true
						banner.TextColor3 = COLOR_FOUND_TXT
						banner.BackgroundColor3 = COLOR_FOUND_BG
					end
					setText(banner, firstBanner)
					task.wait(0.04)
				else
					if wasFoundState then
						wasFoundState = false
						banner.TextColor3 = COLOR_IDLE_TXT
						banner.BackgroundColor3 = COLOR_IDLE_BG
					end
					setText(banner, string.format("ESP SÂU BẬT | Chưa có trái (Quét #%d)", scanCount))
					task.wait(0.4)
				end
			end
		end
	end)
end

-- ==========================================================================
-- 4. AUTO QUEST (NHẬN TAY 1 LẦN ĐỂ HỌC + AUTO NHẬN THẲNG QST)
-- ==========================================================================
do
	local NEAR_NPC_DIST = 45
	local RETRY_DELAY = 0.7

	if type(env._AIO_QuestDB) ~= "table" then
		env._AIO_QuestDB = {
			key = "സദ്വിഖിയോർൺ",
			list = {},
			byName = {},
			byNpc = {}
		}
	end
	local DB = env._AIO_QuestDB

	local questsFolder = Workspace:FindFirstChild("Quests")
	local npcCache = {}
	local function refreshNpcCache()
		table.clear(npcCache)
		if not questsFolder or not questsFolder.Parent then
			questsFolder = Workspace:FindFirstChild("Quests")
		end
		if not questsFolder then return end
		for _, npc in ipairs(questsFolder:GetChildren()) do
			if npc:IsA("Model") then
				local part = npc:FindFirstChild("HumanoidRootPart")
					or npc:FindFirstChild("Head")
					or npc.PrimaryPart
					or npc:FindFirstChildWhichIsA("BasePart")
				if part then
					npcCache[#npcCache + 1] = { name = npc.Name, part = part }
				end
			end
		end
	end
	refreshNpcCache()
	if questsFolder then
		trackConn(questsFolder.ChildAdded:Connect(refreshNpcCache))
		trackConn(questsFolder.ChildRemoved:Connect(refreshNpcCache))
	end

	local function getNearestNpc()
		local _, hum, root = getCharState()
		if not (root and root.Parent and hum and hum.Health > 0) then
			return math.huge, nil
		end
		local pos = root.Position
		local bestDist, bestName = math.huge, nil
		for i = 1, #npcCache do
			local entry = npcCache[i]
			if entry.part and entry.part.Parent then
				local d = (pos - entry.part.Position).Magnitude
				if d < bestDist then
					bestDist = d
					bestName = entry.name
				end
			end
		end
		return bestDist, bestName
	end

	local panel = Instance.new("Frame")
	panel.Name = "AutoQuestPanel"
	panel.Size = UDim2.new(0, 246, 0, 118)
	panel.Position = UDim2.new(1, -260, 0, 334)
	panel.BackgroundColor3 = Color3.fromRGB(24, 25, 29)
	panel.BackgroundTransparency = 0.12
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Draggable = true
	panel.Parent = sg
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 7)

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = Color3.fromRGB(80, 215, 130)
	pStroke.Thickness = 1.5
	pStroke.Parent = panel

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.new(0, 150, 0, 26)
	toggleBtn.Position = UDim2.new(0, 4, 0, 4)
	toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 70)
	toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggleBtn.TextSize = 11
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.Text = "AUTO QUEST: BẬT ✓"
	toggleBtn.Parent = panel
	Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 5)

	local modeBtn = Instance.new("TextButton")
	modeBtn.Size = UDim2.new(0, 84, 0, 26)
	modeBtn.Position = UDim2.new(0, 158, 0, 4)
	modeBtn.BackgroundColor3 = Color3.fromRGB(185, 115, 25)
	modeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	modeBtn.TextSize = 10
	modeBtn.Font = Enum.Font.GothamBold
	modeBtn.Text = "THEO NPC"
	modeBtn.Parent = panel
	Instance.new("UICorner", modeBtn).CornerRadius = UDim.new(0, 5)

	local prevBtn = Instance.new("TextButton")
	prevBtn.Size = UDim2.new(0, 26, 0, 26)
	prevBtn.Position = UDim2.new(0, 4, 0, 34)
	prevBtn.BackgroundColor3 = Color3.fromRGB(60, 62, 70)
	prevBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	prevBtn.TextSize = 13
	prevBtn.Font = Enum.Font.GothamBold
	prevBtn.Text = "<"
	prevBtn.Parent = panel
	Instance.new("UICorner", prevBtn).CornerRadius = UDim.new(0, 5)

	local questLbl = Instance.new("TextLabel")
	questLbl.Size = UDim2.new(0, 178, 0, 26)
	questLbl.Position = UDim2.new(0, 34, 0, 34)
	questLbl.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	questLbl.TextColor3 = Color3.fromRGB(255, 225, 110)
	questLbl.TextSize = 10
	questLbl.Font = Enum.Font.GothamBold
	questLbl.TextTruncate = Enum.TextTruncate.AtEnd
	questLbl.Text = "Chưa học Quest (Nhận tay 1 lần)"
	questLbl.Parent = panel
	Instance.new("UICorner", questLbl).CornerRadius = UDim.new(0, 5)

	local nextBtn = Instance.new("TextButton")
	nextBtn.Size = UDim2.new(0, 26, 0, 26)
	nextBtn.Position = UDim2.new(0, 216, 0, 34)
	nextBtn.BackgroundColor3 = Color3.fromRGB(60, 62, 70)
	nextBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	nextBtn.TextSize = 13
	nextBtn.Font = Enum.Font.GothamBold
	nextBtn.Text = ">"
	nextBtn.Parent = panel
	Instance.new("UICorner", nextBtn).CornerRadius = UDim.new(0, 5)

	local delBtn = Instance.new("TextButton")
	delBtn.Size = UDim2.new(0, 238, 0, 22)
	delBtn.Position = UDim2.new(0, 4, 0, 64)
	delBtn.BackgroundColor3 = Color3.fromRGB(135, 55, 55)
	delBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	delBtn.TextSize = 10
	delBtn.Font = Enum.Font.GothamBold
	delBtn.Text = "XÓA QUEST ĐANG CHỌN (0 ĐÃ LƯU)"
	delBtn.Parent = panel
	Instance.new("UICorner", delBtn).CornerRadius = UDim.new(0, 5)

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Size = UDim2.new(1, -8, 0, 22)
	statusLbl.Position = UDim2.new(0, 4, 0, 90)
	statusLbl.BackgroundTransparency = 1
	statusLbl.TextColor3 = Color3.fromRGB(190, 225, 200)
	statusLbl.TextSize = 10
	statusLbl.Font = Enum.Font.Gotham
	statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
	statusLbl.Text = "Lại gần NPC và nhận tay 1 lần để lưu..."
	statusLbl.Parent = panel

	local QST = nil
	local enabled = true
	local followNpc = true
	local selectedIndex = 1
	local isSending = false
	local workingSender = nil
	local lastTryTime = 0
	local pendingDialog = nil

	local function updateQuestUI()
		local total = #DB.list
		setText(delBtn, string.format("XÓA QUEST ĐANG CHỌN (%d ĐÃ LƯU)", total))
		if total == 0 then
			selectedIndex = 1
			setText(questLbl, "Chưa học Quest (Nhận tay 1 lần)")
			return
		end
		selectedIndex = math.clamp(selectedIndex, 1, total)
		local q = DB.list[selectedIndex]
		local npcTag = (q.npc and q.npc ~= "") and (" | " .. q.npc) or ""
		local lvTag = (q.req and q.req > 1) and string.format(" (Lv.%d+)", q.req) or ""
		setText(questLbl, q.qName .. lvTag .. npcTag)
	end

	local function commitLearnedQuest(qName, npcName, reqNum, rawArgs, rawN)
		if not qName or qName == "" then return end

		local entry = DB.byName[qName]
		if not entry then
			entry = {
				qName = qName,
				npc = npcName or "",
				req = reqNum or 1,
				rawArgs = rawArgs,
				rawN = rawN
			}
			DB.byName[qName] = entry
			DB.list[#DB.list + 1] = entry
		else
			if npcName and npcName ~= "" then entry.npc = npcName end
			if reqNum and reqNum > 1 then entry.req = reqNum end
			if rawArgs then
				entry.rawArgs = rawArgs
				entry.rawN = rawN
			end
		end

		if entry.npc ~= "" then
			DB.byNpc[string.lower(entry.npc)] = qName
		end

		for i = 1, #DB.list do
			if DB.list[i].qName == qName then
				selectedIndex = i
				break
			end
		end

		updateQuestUI()
		print(string.format("[AutoQuest] Đã lưu Quest: %s | NPC: %s | Lv.%d+", entry.qName, entry.npc, entry.req))
	end

	local function watchQuestNameObj(obj)
		if not (obj and obj:IsA("ValueBase")) then return end
		local function readDialog()
			local val = tostring(obj.Value)
			if val == "" then return end
			local parent = obj.Parent
			local reqLbl = parent and parent:FindFirstChild("Req", true)
			local reqNum = (reqLbl and reqLbl:IsA("TextLabel")) and tonumber(string.match(reqLbl.Text, "(%d+)")) or 1
			local dist, npcName = getNearestNpc()
			pendingDialog = {
				qName = val,
				npc = (npcName and dist <= 55) and npcName or "",
				req = reqNum
			}
		end
		readDialog()
		trackConn(obj:GetPropertyChangedSignal("Value"):Connect(readDialog))
	end

	local existingQN = pgui:FindFirstChild("QuestName", true)
	if existingQN then watchQuestNameObj(existingQN) end
	trackConn(pgui.DescendantAdded:Connect(function(desc)
		if sg.Parent and desc.Name == "QuestName" and desc:IsA("ValueBase") then
			watchQuestNameObj(desc)
		end
	end))

	env._AIO_OnFire = function(args, n)
		if not sg.Parent then return end
		local qName = nil
		for i = 1, n do
			local v = args[i]
			if type(v) == "string" and v ~= "" then
				if i == 1 and #v >= 6 and v ~= "Accept" then
					DB.key = v
				elseif v ~= DB.key and v ~= "Accept" then
					qName = v
				end
			end
		end

		local dist, npcName = getNearestNpc()
		local nearNpc = (npcName and dist <= 55) and npcName or ""
		local reqNum = (pendingDialog and pendingDialog.qName == qName) and pendingDialog.req or 1
		if nearNpc == "" and pendingDialog and pendingDialog.qName == qName then
			nearNpc = pendingDialog.npc
		end

		if qName then
			commitLearnedQuest(qName, nearNpc, reqNum, args, n)
		end
	end

	if not env._AIO_HookInstalled
		and type(hookmetamethod) == "function"
		and type(getnamecallmethod) == "function"
		and type(checkcaller) == "function" then
		pcall(function()
			local oldNc
			oldNc = hookmetamethod(game, "__namecall", function(self, ...)
				if not checkcaller() and getnamecallmethod() == "FireServer" and env._AIO_QST and self == env._AIO_QST then
					local cb = env._AIO_OnFire
					if cb then
						local args = { ... }
						local n = select("#", ...)
						task.spawn(cb, args, n)
					end
				end
				return oldNc(self, ...)
			end)
			env._AIO_HookInstalled = true
		end)
	end

	onCleanup(function()
		env._AIO_OnFire = nil
	end)

	local guisFolder = pgui:FindFirstChild("Guis")
	local activeQuestFrame = guisFolder and guisFolder:FindFirstChild("Quest")

	local function hasActiveQuest()
		local lpQuest = lp:FindFirstChild("Quest")
		if lpQuest and lpQuest:FindFirstChild("Mob") then return true end
		if not activeQuestFrame or not activeQuestFrame.Parent then
			guisFolder = pgui:FindFirstChild("Guis")
			activeQuestFrame = guisFolder and guisFolder:FindFirstChild("Quest")
		end
		return activeQuestFrame ~= nil and activeQuestFrame.Visible
	end

	local function getProgressText()
		local lpQuest = lp:FindFirstChild("Quest")
		if lpQuest then
			local mob = lpQuest:FindFirstChild("Mob")
			local maxV = lpQuest:FindFirstChild("Max")
			if mob and maxV then
				local curV = lpQuest:FindFirstChild(tostring(mob.Value))
				local curNum = (curV and curV:IsA("ValueBase")) and tostring(curV.Value) or "0"
				return string.format("%s (%s/%s)", tostring(mob.Value), curNum, tostring(maxV.Value))
			end
		end
		return "Đang làm Quest..."
	end

	local function waitForQuestActive(timeout)
		local tEnd = os.clock() + timeout
		while os.clock() < tEnd and sg.Parent do
			if hasActiveQuest() then return true end
			task.wait(0.04)
		end
		return hasActiveQuest()
	end

	local senders = {
		function(qName) QST:FireServer(DB.key, qName) end,
		function(qName) QST:FireServer(qName) end,
		function(qName) QST:FireServer(DB.key, "Accept", qName) end,
		function(qName) QST:FireServer("Accept", qName) end,
	}

	local function tryAccept()
		if not QST or not enabled or isSending or hasActiveQuest() then return end

		local now = os.clock()
		if now - lastTryTime < RETRY_DELAY then return end

		local dist, npcName = getNearestNpc()
		if dist > NEAR_NPC_DIST then
			setText(statusLbl, npcName
				and string.format("Lại gần %s (%d/%d studs)", npcName, math.floor(dist), NEAR_NPC_DIST)
				or "Chờ lại gần NPC...")
			return
		end

		local targetQuest = nil
		if followNpc and npcName then
			local mappedName = DB.byNpc[string.lower(npcName)]
			if mappedName and DB.byName[mappedName] then
				targetQuest = DB.byName[mappedName]
				for i = 1, #DB.list do
					if DB.list[i].qName == mappedName then
						selectedIndex = i
						updateQuestUI()
						break
					end
				end
			else
				setText(statusLbl, "Chưa học " .. npcName .. " -> Nhận tay 1 lần để lưu")
				return
			end
		else
			targetQuest = DB.list[selectedIndex]
			if not targetQuest then
				setText(statusLbl, "Chưa có Quest nào -> Nhận tay 1 lần để lưu")
				return
			end
		end

		isSending = true
		lastTryTime = now
		setText(statusLbl, "Đang nhận thẳng: " .. targetQuest.qName .. "...")

		if targetQuest.rawArgs then
			pcall(function()
				QST:FireServer(table.unpack(targetQuest.rawArgs, 1, targetQuest.rawN or #targetQuest.rawArgs))
			end)
			if waitForQuestActive(0.4) then
				setText(statusLbl, "Đang làm: " .. getProgressText())
				isSending = false
				return
			end
		end

		if workingSender then
			pcall(workingSender, targetQuest.qName)
			if waitForQuestActive(0.4) then
				setText(statusLbl, "Đang làm: " .. getProgressText())
				isSending = false
				return
			end
		end

		for i = 1, #senders do
			pcall(senders[i], targetQuest.qName)
			if waitForQuestActive(0.35) then
				workingSender = senders[i]
				setText(statusLbl, "Đang làm: " .. getProgressText())
				isSending = false
				return
			end
		end

		setText(statusLbl, "Chưa nhận được " .. targetQuest.qName)
		isSending = false
	end

	trackConn(toggleBtn.MouseButton1Click:Connect(function()
		enabled = not enabled
		setText(toggleBtn, enabled and "AUTO QUEST: BẬT ✓" or "AUTO QUEST: TẮT")
		toggleBtn.BackgroundColor3 = enabled and Color3.fromRGB(0, 150, 70) or Color3.fromRGB(45, 45, 50)
		pStroke.Color = enabled and Color3.fromRGB(80, 215, 130) or Color3.fromRGB(110, 110, 120)
		if enabled then
			lastTryTime = 0
			task.spawn(tryAccept)
		else
			setText(statusLbl, "Đã tắt Auto Quest")
		end
	end))

	trackConn(modeBtn.MouseButton1Click:Connect(function()
		followNpc = not followNpc
		setText(modeBtn, followNpc and "THEO NPC" or "CỐ ĐỊNH")
		modeBtn.BackgroundColor3 = followNpc and Color3.fromRGB(185, 115, 25) or Color3.fromRGB(70, 115, 175)
		lastTryTime = 0
	end))

	trackConn(prevBtn.MouseButton1Click:Connect(function()
		if #DB.list == 0 then return end
		followNpc = false
		setText(modeBtn, "CỐ ĐỊNH")
		modeBtn.BackgroundColor3 = Color3.fromRGB(70, 115, 175)
		selectedIndex = (selectedIndex - 2) % #DB.list + 1
		updateQuestUI()
	end))

	trackConn(nextBtn.MouseButton1Click:Connect(function()
		if #DB.list == 0 then return end
		followNpc = false
		setText(modeBtn, "CỐ ĐỊNH")
		modeBtn.BackgroundColor3 = Color3.fromRGB(70, 115, 175)
		selectedIndex = selectedIndex % #DB.list + 1
		updateQuestUI()
	end))

	trackConn(delBtn.MouseButton1Click:Connect(function()
		local q = DB.list[selectedIndex]
		if not q then return end
		DB.byName[q.qName] = nil
		if q.npc and q.npc ~= "" and DB.byNpc[string.lower(q.npc)] == q.qName then
			DB.byNpc[string.lower(q.npc)] = nil
		end
		table.remove(DB.list, selectedIndex)
		updateQuestUI()
		setText(statusLbl, "Đã xóa: " .. q.qName)
	end))

	local function hookQuestFolder(folder)
		if not folder then return end
		trackConn(folder.ChildAdded:Connect(function(child)
			if sg.Parent and child.Name == "Mob" and pendingDialog then
				commitLearnedQuest(pendingDialog.qName, pendingDialog.npc, pendingDialog.req, nil, nil)
			end
		end))
		trackConn(folder.ChildRemoved:Connect(function(child)
			if sg.Parent and enabled and child.Name == "Mob" then
				task.delay(0.15, function()
					if sg.Parent and enabled then
						lastTryTime = 0
						tryAccept()
					end
				end)
			end
		end))
	end

	local lpQuest = lp:FindFirstChild("Quest")
	if lpQuest then hookQuestFolder(lpQuest) end
	trackConn(lp.ChildAdded:Connect(function(c)
		if sg.Parent and c.Name == "Quest" then hookQuestFolder(c) end
	end))

	updateQuestUI()

	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
		QST = remotes and remotes:WaitForChild("QST", 15)
		if not QST then
			setText(statusLbl, "Lỗi: Không thấy Remotes.QST")
			warn("[AutoQuest] Không tìm thấy ReplicatedStorage.Remotes.QST")
			return
		end
		env._AIO_QST = QST

		while sg.Parent do
			if enabled then
				if hasActiveQuest() then
					setText(statusLbl, "Đang làm: " .. getProgressText())
					task.wait(0.65)
				else
					tryAccept()
					task.wait(0.45)
				end
			else
				task.wait(0.65)
			end
		end
	end)
end
-- ==========================================================================
-- 5. AUTO SKILL + AUTO AIM QUÁI (TỐI ƯU FPS & AN TOÀN XENO)
-- ==========================================================================
do
	local VirtualInputManager = game:GetService("VirtualInputManager")

	local DETECT_RANGE = 45
	local MIN_RANGE = 15
	local MAX_RANGE = 200
	local RANGE_STEP = 15

	local SETTLE_WAIT = 0.25
	local SKILL_HOLD = 0.08
	local SKILL_GAP = 0.35

	local SKILL_KEYS = { "Z", "X", "C", "V", "F" }
	local skillEnabled = {
		Z = false,
		X = true,
		C = true,
		V = true,
		F = false,
		M1 = true
	}

	local panel = Instance.new("Frame")
	panel.Name = "AutoSkillPanel"
	panel.Size = UDim2.new(0, 246, 0, 118)
	panel.Position = UDim2.new(1, -260, 0, 206) -- Nằm ngay phía trên bảng Auto Quest
	panel.BackgroundColor3 = Color3.fromRGB(24, 25, 29)
	panel.BackgroundTransparency = 0.12
	panel.BorderSizePixel = 0
	panel.Active = true
	panel.Draggable = true
	panel.Parent = sg
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 7)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(95, 175, 255)
	stroke.Thickness = 1.5
	stroke.Parent = panel

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.new(0, 154, 0, 26)
	toggleBtn.Position = UDim2.new(0, 4, 0, 4)
	toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 52, 58)
	toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggleBtn.TextSize = 11
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.Text = "AUTO SKILL: TẮT"
	toggleBtn.Parent = panel
	Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 5)

	local aimBtn = Instance.new("TextButton")
	aimBtn.Size = UDim2.new(0, 80, 0, 26)
	aimBtn.Position = UDim2.new(0, 162, 0, 4)
	aimBtn.BackgroundColor3 = Color3.fromRGB(185, 115, 25)
	aimBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	aimBtn.TextSize = 10
	aimBtn.Font = Enum.Font.GothamBold
	aimBtn.Text = "AIM: BẬT ✓"
	aimBtn.Parent = panel
	Instance.new("UICorner", aimBtn).CornerRadius = UDim.new(0, 5)

	local allButtons = { "Z", "X", "C", "V", "F", "M1" }
	for i, keyName in ipairs(allButtons) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 36, 0, 24)
		btn.Position = UDim2.new(0, 4 + (i - 1) * 40, 0, 34)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.TextSize = 11
		btn.Font = Enum.Font.GothamBold
		btn.Text = keyName
		btn.Parent = panel
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

		local function refreshKeyBtn()
			btn.BackgroundColor3 = skillEnabled[keyName]
				and Color3.fromRGB(0, 145, 75)
				or Color3.fromRGB(60, 62, 70)
		end
		refreshKeyBtn()

		trackConn(btn.MouseButton1Click:Connect(function()
			skillEnabled[keyName] = not skillEnabled[keyName]
			refreshKeyBtn()
		end))
	end

	local minusBtn = Instance.new("TextButton")
	minusBtn.Size = UDim2.new(0, 28, 0, 22)
	minusBtn.Position = UDim2.new(0, 4, 0, 62)
	minusBtn.BackgroundColor3 = Color3.fromRGB(160, 55, 55)
	minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	minusBtn.TextSize = 14
	minusBtn.Font = Enum.Font.GothamBold
	minusBtn.Text = "-"
	minusBtn.Parent = panel
	Instance.new("UICorner", minusBtn).CornerRadius = UDim.new(0, 5)

	local rangeLbl = Instance.new("TextLabel")
	rangeLbl.Size = UDim2.new(0, 174, 0, 22)
	rangeLbl.Position = UDim2.new(0, 36, 0, 62)
	rangeLbl.BackgroundColor3 = Color3.fromRGB(35, 36, 42)
	rangeLbl.TextColor3 = Color3.fromRGB(255, 225, 110)
	rangeLbl.TextSize = 10
	rangeLbl.Font = Enum.Font.GothamBold
	rangeLbl.Text = "Tầm phát hiện quái: " .. DETECT_RANGE .. " studs"
	rangeLbl.Parent = panel
	Instance.new("UICorner", rangeLbl).CornerRadius = UDim.new(0, 5)

	local plusBtn = Instance.new("TextButton")
	plusBtn.Size = UDim2.new(0, 28, 0, 22)
	plusBtn.Position = UDim2.new(0, 214, 0, 62)
	plusBtn.BackgroundColor3 = Color3.fromRGB(40, 140, 70)
	plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	plusBtn.TextSize = 14
	plusBtn.Font = Enum.Font.GothamBold
	plusBtn.Text = "+"
	plusBtn.Parent = panel
	Instance.new("UICorner", plusBtn).CornerRadius = UDim.new(0, 5)

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Size = UDim2.new(1, -8, 0, 24)
	statusLbl.Position = UDim2.new(0, 4, 0, 88)
	statusLbl.BackgroundTransparency = 1
	statusLbl.TextColor3 = Color3.fromRGB(190, 225, 200)
	statusLbl.TextSize = 10
	statusLbl.Font = Enum.Font.Gotham
	statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
	statusLbl.Text = "Bật để tự aim & tung chiêu khi quái ra"
	statusLbl.Parent = panel

	local enabled = false
	local aimEnabled = true

	local function scanAliveMobsInRange()
		local _, hum, root = getCharState()
		if not (root and root.Parent and hum and hum.Health > 0) then
			return 0, nil
		end

		local myPos = root.Position
		local children = Workspace:GetChildren()
		local count = 0
		local nearestPart = nil
		local nearestDist = math.huge

		for i = 1, #children do
			local obj = children[i]
			if obj:IsA("Model") and not Players:GetPlayerFromCharacter(obj) then
				local mRoot = obj:FindFirstChild("HumanoidRootPart")
					or obj.PrimaryPart
					or obj:FindFirstChild("Torso")
					or obj:FindFirstChild("UpperTorso")
				if mRoot and mRoot:IsA("BasePart") then
					local d = (mRoot.Position - myPos).Magnitude
					if d <= DETECT_RANGE then
						local mHum = obj:FindFirstChildOfClass("Humanoid")
						if mHum and mHum.Health > 0 and mHum.MaxHealth < 1e9 then
							local diedVal = obj:FindFirstChild("Died")
							if not (diedVal and diedVal:IsA("BoolValue") and diedVal.Value == true) then
								count += 1
								if d < nearestDist then
									nearestDist = d
									nearestPart = mRoot
								end
							end
						end
					end
				end
			end
		end

		return count, nearestPart
	end

	local function aimAtPart(targetPart)
		if not aimEnabled or not (targetPart and targetPart.Parent) then return end
		if UserInputService:GetFocusedTextBox() then return end

		local cam = Workspace.CurrentCamera
		if not cam then return end

		local targetPos = targetPart.Position
		local isRightClickHeld = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		local isMouseLocked = UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default

		local v, onScreen = cam:WorldToViewportPoint(targetPos)
		if (isMouseLocked or not onScreen or v.Z <= 0) and not isRightClickHeld then
			local camPos = cam.CFrame.Position
			if (targetPos - camPos).Magnitude > 0.5 then
				cam.CFrame = CFrame.lookAt(camPos, targetPos)
				v = cam:WorldToViewportPoint(targetPos)
			end
		end

		if not isMouseLocked and v.Z > 0 then
			pcall(function()
				VirtualInputManager:SendMouseMoveEvent(v.X, v.Y, game)
			end)
		end
	end

	local function pressSkillKey(keyName, targetPart)
		if UserInputService:GetFocusedTextBox() then return end
		local keyCode = Enum.KeyCode[keyName]
		if not keyCode then return end

		pcall(function()
			aimAtPart(targetPart)
			task.wait(0.03)
			VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
			task.wait(SKILL_HOLD)
			aimAtPart(targetPart)
			VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
		end)
	end

	local function triggerM1(targetPart)
		if UserInputService:GetFocusedTextBox() then return end
		local char = getCharState()
		if char and char.Parent then
			local tool = char:FindFirstChildOfClass("Tool")
			if tool then
				aimAtPart(targetPart)
				pcall(function() tool:Activate() end)
			end
		end
	end

	trackConn(toggleBtn.MouseButton1Click:Connect(function()
		enabled = not enabled
		if enabled then
			setText(toggleBtn, "AUTO SKILL: BẬT ✓")
			toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 70)
			stroke.Color = Color3.fromRGB(80, 215, 130)
			setText(statusLbl, "Đang quét quái sống quanh bạn...")
		else
			setText(toggleBtn, "AUTO SKILL: TẮT")
			toggleBtn.BackgroundColor3 = Color3.fromRGB(50, 52, 58)
			stroke.Color = Color3.fromRGB(95, 175, 255)
			setText(statusLbl, "Đã tắt Auto Skill")
		end
	end))

	trackConn(aimBtn.MouseButton1Click:Connect(function()
		aimEnabled = not aimEnabled
		if aimEnabled then
			setText(aimBtn, "AIM: BẬT ✓")
			aimBtn.BackgroundColor3 = Color3.fromRGB(185, 115, 25)
		else
			setText(aimBtn, "AIM: TẮT")
			aimBtn.BackgroundColor3 = Color3.fromRGB(65, 68, 76)
		end
	end))

	trackConn(minusBtn.MouseButton1Click:Connect(function()
		DETECT_RANGE = math.max(MIN_RANGE, DETECT_RANGE - RANGE_STEP)
		setText(rangeLbl, "Tầm phát hiện quái: " .. DETECT_RANGE .. " studs")
	end))

	trackConn(plusBtn.MouseButton1Click:Connect(function()
		DETECT_RANGE = math.min(MAX_RANGE, DETECT_RANGE + RANGE_STEP)
		setText(rangeLbl, "Tầm phát hiện quái: " .. DETECT_RANGE .. " studs")
	end))

	task.spawn(function()
		local waitingForRespawn = true

		while sg.Parent do
			if enabled then
				local aliveCount, targetPart = scanAliveMobsInRange()

				if aliveCount > 0 and targetPart then
					if waitingForRespawn then
						waitingForRespawn = false
						setText(statusLbl, string.format("Quái mới ra (%d) -> Đang chuẩn bị chiêu...", aliveCount))
						task.wait(SETTLE_WAIT)
					end

					if skillEnabled.M1 and enabled and sg.Parent then
						local _, curTarget = scanAliveMobsInRange()
						if curTarget then triggerM1(curTarget) end
					end

					local usedAnySkill = false
					for i = 1, #SKILL_KEYS do
						if not enabled or not sg.Parent then break end
						local k = SKILL_KEYS[i]
						if skillEnabled[k] then
							local curAlive, curTarget = scanAliveMobsInRange()
							if curAlive == 0 or not curTarget then
								waitingForRespawn = true
								break
							end

							usedAnySkill = true
							setText(statusLbl, string.format("Có %d quái -> Aim & Tung [%s]", curAlive, k))
							pressSkillKey(k, curTarget)

							if skillEnabled.M1 then
								task.wait(0.08)
								local _, m1Target = scanAliveMobsInRange()
								if m1Target then triggerM1(m1Target) end
							end
							task.wait(SKILL_GAP)
						end
					end

					if not usedAnySkill then
						setText(statusLbl, string.format("Có %d quái sống -> Đánh thường [M1]", aliveCount))
						task.wait(0.2)
					end
				else
					waitingForRespawn = true
					setText(statusLbl, "Chưa có quái sống — đang chờ hồi sinh...")
					task.wait(0.25)
				end
			else
				waitingForRespawn = true
				task.wait(0.4)
			end
		end
	end)
end
-- ==================== DỌN DẸP TỔNG KHI HỦY UI ====================
sg.Destroying:Connect(function()
	for i = 1, #activeConns do
		pcall(function() activeConns[i]:Disconnect() end)
	end
	table.clear(activeConns)
	for i = 1, #cleanupCallbacks do
		pcall(cleanupCallbacks[i])
	end
	table.clear(cleanupCallbacks)
end)