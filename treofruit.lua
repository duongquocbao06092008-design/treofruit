-- ================= SCRIPT 1 =================
task.spawn(function()
	local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local lp = Players.LocalPlayer
local pgui = lp:WaitForChild("PlayerGui")

-- Tốc độ bay tới trái (studs / giây) - chỉnh tăng/giảm tùy game
local TWEEN_SPEED = 150

-- Xóa bản cũ nếu chạy lại
local old = pgui:FindFirstChild("F_ESP")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "F_ESP"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 9999
sg.Parent = pgui

-- Thanh trạng thái ở đỉnh màn hình
local banner = Instance.new("TextLabel")
banner.Size = UDim2.new(0, 290, 0, 26)
banner.Position = UDim2.new(0.5, -248, 0, 8)
banner.BackgroundTransparency = 0.35
banner.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
banner.TextColor3 = Color3.fromRGB(200, 255, 200)
banner.TextSize = 12
banner.Font = Enum.Font.GothamBold
banner.Text = "ESP: Đang quét sâu toàn map..."
banner.Parent = sg
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 5)

-- Nút bật/tắt tự động Tween tới trái
local autoTpBtn = Instance.new("TextButton")
autoTpBtn.Size = UDim2.new(0, 102, 0, 26)
autoTpBtn.Position = UDim2.new(0.5, 48, 0, 8)
autoTpBtn.BackgroundColor3 = Color3.fromRGB(30, 145, 75)
autoTpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
autoTpBtn.TextSize = 11
autoTpBtn.Font = Enum.Font.GothamBold
autoTpBtn.Text = "TWEEN: BẬT"
autoTpBtn.Parent = sg
Instance.new("UICorner", autoTpBtn).CornerRadius = UDim.new(0, 5)

-- Nút quay về vị trí cũ trước khi đi nhặt trái
local backBtn = Instance.new("TextButton")
backBtn.Size = UDim2.new(0, 44, 0, 26)
backBtn.Position = UDim2.new(0.5, 155, 0, 8)
backBtn.BackgroundColor3 = Color3.fromRGB(70, 80, 95)
backBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
backBtn.TextSize = 11
backBtn.Font = Enum.Font.GothamBold
backBtn.Text = "VỀ"
backBtn.Parent = sg
Instance.new("UICorner", backBtn).CornerRadius = UDim.new(0, 5)

-- Nút TEST tạo trái giả nằm sâu trong Model tên "DevilFruit"
local testBtn = Instance.new("TextButton")
testBtn.Size = UDim2.new(0, 50, 0, 26)
testBtn.Position = UDim2.new(0.5, 204, 0, 8)
testBtn.BackgroundColor3 = Color3.fromRGB(210, 110, 0)
testBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
testBtn.TextSize = 11
testBtn.Font = Enum.Font.GothamBold
testBtn.Text = "TEST"
testBtn.Parent = sg
Instance.new("UICorner", testBtn).CornerRadius = UDim.new(0, 5)

-- 8 nhãn 2D cố định (không dùng BillboardGui / Highlight để chống crash)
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

local autoTpEnabled = true
local savedOriginCF = nil
local lastTpObj = nil
local lastPickupTime = 0

local activeTween = nil
local activeTweenObj = nil

local function stopActiveTween()
	if activeTween then
		pcall(function()
			activeTween:Cancel()
		end)
		activeTween = nil
	end
	activeTweenObj = nil
end

autoTpBtn.MouseButton1Click:Connect(function()
	autoTpEnabled = not autoTpEnabled
	if autoTpEnabled then
		autoTpBtn.Text = "TWEEN: BẬT"
		autoTpBtn.BackgroundColor3 = Color3.fromRGB(30, 145, 75)
	else
		autoTpBtn.Text = "TWEEN: TẮT"
		autoTpBtn.BackgroundColor3 = Color3.fromRGB(165, 45, 45)
		stopActiveTween()
	end
end)

backBtn.MouseButton1Click:Connect(function()
	if not savedOriginCF then return end
	stopActiveTween()
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		local dist = (root.Position - savedOriginCF.Position).Magnitude
		local duration = math.max(dist / TWEEN_SPEED, 0.05)
		local backTween = TweenService:Create(
			root,
			TweenInfo.new(duration, Enum.EasingStyle.Linear),
			{ CFrame = savedOriginCF }
		)
		activeTween = backTween
		backTween:Play()
		backTween.Completed:Connect(function()
			if activeTween == backTween then
				activeTween = nil
			end
			if root and root.Parent then
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end)
	end
end)

-- Các thư mục hệ thống đã xác nhận không chứa trái rơi (cắt nhánh sớm để nhẹ máy)
local SKIP_CONTAINERS = {
	Terrain = true,
	Camera = true,
	Chests = true,
	Weapons = true,
	Quests = true,
	NPCs = true,
	Cooldowns = true,
	Ships = true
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

-- Bắt cả tên viết dính ("DevilFruit", "ChopFruit") lẫn 16 tên ngắn ("Chop", "Ice")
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

-- nestedInModel = true khi vật thể nằm sâu bên trong một Model (ví dụ đảo/cây)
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

-- Tự động hỗ trợ nhặt trái sau khi tới nơi
local function tryPickupFruit(item, root)
	if not (item and item.obj and item.part and root) then return end

	local cd = item.obj:FindFirstChildWhichIsA("ClickDetector", true)
	if cd and type(fireclickdetector) == "function" then
		pcall(fireclickdetector, cd, 0)
	end

	local pp = item.obj:FindFirstChildWhichIsA("ProximityPrompt", true)
	if pp and type(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, pp)
	end

	if type(firetouchinterest) == "function" then
		local touch = item.obj:FindFirstChildWhichIsA("TouchTransmitter", true)
		local touchPart = (touch and touch.Parent and touch.Parent:IsA("BasePart")) and touch.Parent or item.part
		if touchPart and touchPart:IsA("BasePart") then
			pcall(function()
				firetouchinterest(root, touchPart, 0)
				task.wait(0.05)
				firetouchinterest(root, touchPart, 1)
			end)
		end
	end
end

-- Tween mượt tới vị trí trái với tốc độ TWEEN_SPEED
local function tweenToFruit(item, root)
	if not (item and item.part and item.part.Parent and root) then return end

	local targetPos = item.part.Position
	local dist = (root.Position - targetPos).Magnitude
	local now = os.clock()

	-- Chỉ lưu vị trí bãi farm cũ khi bắt đầu đi tới một trái mới ở xa (> 20 studs)
	if item.obj ~= lastTpObj and dist > 20 then
		savedOriginCF = root.CFrame
		backBtn.BackgroundColor3 = Color3.fromRGB(40, 115, 195)
	end

	-- Giữ vận tốc bằng 0 để nhân vật không bị rơi hoặc văng khi đang bay
	if activeTween then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end

	-- Nếu đang xa trái (> 6 studs) và chưa tween tới trái này thì khởi tạo Tween mới
	if dist > 6 then
		if activeTweenObj ~= item.obj or not activeTween then
			stopActiveTween()

			lastTpObj = item.obj
			activeTweenObj = item.obj

			local duration = math.max(dist / TWEEN_SPEED, 0.05)
			local goalCF = CFrame.new(targetPos + Vector3.new(0, 1.5, 0))
			local tween = TweenService:Create(
				root,
				TweenInfo.new(duration, Enum.EasingStyle.Linear),
				{ CFrame = goalCF }
			)

			activeTween = tween
			tween:Play()
			print(string.format("[ESP TWEEN] Đang bay tới: %s (cách %d studs | %.1fs)", item.name, math.floor(dist), duration))

			tween.Completed:Connect(function()
				if activeTween == tween then
					activeTween = nil
				end
				if root and root.Parent then
					root.AssemblyLinearVelocity = Vector3.zero
					root.AssemblyAngularVelocity = Vector3.zero
				end
			end)
		end
	else
		stopActiveTween()
	end

	-- Khi đã ở sát trái thì tự thử nhặt định kỳ 0.5s/lần
	if (root.Position - targetPos).Magnitude <= 14 and (now - lastPickupTime >= 0.5) then
		lastPickupTime = now
		tryPickupFruit(item, root)
	end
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

-- Bắt tức thì nếu có Tool/Model trái mới spawn
local descConn
descConn = Workspace.DescendantAdded:Connect(function(obj)
	if not sg.Parent then
		descConn:Disconnect()
		return
	end
	if obj:IsA("Tool") then
		forceRescan = true
	elseif obj:IsA("Model") then
		local matched = matchFruitName(obj.Name)
		if matched then
			forceRescan = true
		end
	end
end)

-- Quét sâu toàn bộ Workspace chia lô 180 vật thể/khung hình (0 đột biến RAM)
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
							local dName = node.Value
							nextFound[#nextFound + 1] = { obj = p, part = part, name = dName }
							logOnce(p, dName)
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

-- Nút TEST tạo một Model tên "DevilFruit" giấu sâu trong 1 Model đảo giả
testBtn.MouseButton1Click:Connect(function()
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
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
	handle.CFrame = root.CFrame * CFrame.new(0, 2, -80)
	handle.Parent = fake

	fake.Parent = wrapper
	wrapper.Parent = Workspace
	forceRescan = true

	task.delay(6, function()
		if wrapper and wrapper.Parent then wrapper:Destroy() end
	end)
end)

-- Vòng lặp vẽ tọa độ 2D + Tự động Tween tới trái gần nhất
while sg.Parent do
	local cam = Workspace.CurrentCamera
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local rootPos = root and root.Position
	local closestItem = nil
	local closestDist = math.huge

	for i = 1, MAX_SLOTS do
		local lbl = labels[i]
		local item = found[i]
		if item and item.obj and item.obj.Parent and item.part and item.part.Parent
			and item.obj:IsDescendantOf(Workspace)
			and not isHeldOrSkipped(item.obj)
			and cam then

			local dist = rootPos and (rootPos - item.part.Position).Magnitude or 0
			if dist < closestDist then
				closestDist = dist
				closestItem = item
			end

			local v, onScreen = cam:WorldToViewportPoint(item.part.Position + Vector3.new(0, 2, 0))
			if onScreen and v.Z > 0 then
				lbl.Position = UDim2.fromOffset(v.X, v.Y)
				lbl.Text = string.format("● %s\n[%d studs]", item.name, math.floor(dist))
				lbl.Visible = true
			else
				lbl.Visible = false
			end
		else
			lbl.Visible = false
		end
	end

	if closestItem then
		banner.Text = string.format("PHÁT HIỆN: %s [%d studs]", closestItem.name, math.floor(closestDist))
		banner.TextColor3 = Color3.fromRGB(255, 220, 0)
		banner.BackgroundColor3 = Color3.fromRGB(130, 40, 0)

		if autoTpEnabled and root then
			tweenToFruit(closestItem, root)
		end

		task.wait(0.03)
	else
		stopActiveTween()
		lastTpObj = nil
		banner.Text = string.format("ESP SÂU BẬT | Chưa có trái (Quét #%d)", scanCount)
		banner.TextColor3 = Color3.fromRGB(180, 255, 180)
		banner.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
		task.wait(0.5)
	end
end

stopActiveTween()
if descConn then descConn:Disconnect() end
end)

-- ================= SCRIPT 2 =================
task.spawn(function()
local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")

local lp = Players.LocalPlayer
local pgui = lp:WaitForChild("PlayerGui")

local INTERVAL = 300 -- 300 giây = 5 phút (đổi thành 5 nếu muốn test nhanh)

-- Xóa bản cũ nếu bấm chạy lại
local old = pgui:FindFirstChild("AntiAFK_UI")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "AntiAFK_UI"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.DisplayOrder = 9999
sg.Parent = pgui

local btn = Instance.new("TextButton")
btn.Size = UDim2.new(0, 175, 0, 30)
btn.Position = UDim2.new(1, -189, 0, 286)
btn.BackgroundColor3 = Color3.fromRGB(0, 145, 70)
btn.TextColor3 = Color3.fromRGB(255, 255, 255)
btn.TextSize = 12
btn.Font = Enum.Font.GothamBold
btn.Text = "ANTI-AFK: 05:00"
btn.Parent = sg

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 6)
corner.Parent = btn

local enabled = true
local nextJump = os.clock() + INTERVAL

-- Chặn thêm kick AFK 20 phút mặc định của Roblox
local idledConn = lp.Idled:Connect(function()
	if not enabled then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end)
end)

btn.MouseButton1Click:Connect(function()
	enabled = not enabled
	if enabled then
		nextJump = os.clock() + INTERVAL
		btn.BackgroundColor3 = Color3.fromRGB(0, 145, 70)
	else
		btn.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
		btn.Text = "ANTI-AFK: TẮT"
	end
end)

local function doJump()
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		hum.Jump = true
	end
end

while sg.Parent do
	if enabled then
		local remain = math.ceil(nextJump - os.clock())
		if remain <= 0 then
			doJump()
			nextJump = os.clock() + INTERVAL
			remain = INTERVAL
		end
		local m = math.floor(remain / 60)
		local s = remain % 60
		btn.Text = string.format("ANTI-AFK: %02d:%02d", m, s)
	end
	task.wait(1)
end

if idledConn then idledConn:Disconnect() end
end)
