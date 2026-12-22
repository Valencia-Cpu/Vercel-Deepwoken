if not game:IsLoaded() then game.Loaded:Wait() end
while not game:GetService("Players").LocalPlayer or not workspace.CurrentCamera do task.wait() end

local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local Ui           = game:GetService("UserInputService")
local HttpService  = game:GetService("HttpService")
local Lighting     = game:GetService("Lighting")
local Debris       = game:GetService("Debris")
local LocalPlayer  = Players.LocalPlayer
local PlayerGui    = LocalPlayer:WaitForChild("PlayerGui")

local Env = (getgenv and getgenv()) or _G
if Env.DeepHubStop then pcall(Env.DeepHubStop) end
local Gen = {}
Env.DeepHubGen = Gen
local Tracked = {}
local function alive() return Env.DeepHubGen == Gen end
local function track(signal, fn)
	local c = signal:Connect(fn)
	Tracked[#Tracked + 1] = c
	return c
end

local ConfigFile = "VDeepHubConfig.json"

local Configs = {
	MobEspDistance  = 1000,
	AutoEsp         = false,
	AutoEspMob      = false,
	AutoChestEsp    = false,
	AutoObeliskEsp  = false,
	DeleteTerrain   = false,
	FogLock         = false,
	AutoFov         = false,
	AutoNoFog       = false,
	AutoIce         = false,
	AutoOtimizeGame = false,
	InvisibleIce = false,
	IceRampAngle = -12,
	IceStairAngle = 35,
	NameMode = "Both",
	HubKey = "L",
	Fly = false,
	Noclip = false,
	AutoExecute = true,
	Slot = 1,
	Slots = {},
	FlySpeed = 100,
	NoFall = false,
	FullBright = false,
	MobAiBreaker = false,
	VoidMobs = true,
	HubW = 352,
	HubH = 340,
	MenuX = -1,
	MenuY = -1,
	BubbleX = 0.04,
	BubbleY = 0.5,
	BlacklistPlayers = {},
	BlacklistGuilds = {},
	Keys = { ESP = "P", Ice = "B" },
}

local SLOT_TOGGLES = {
	["ESP"] = "AutoEsp", ["MobESP"] = "AutoEspMob", ["Chest ESP"] = "AutoChestEsp", ["Obelisk ESP"] = "AutoObeliskEsp",
	["BestFov"] = "AutoFov", ["Ice"] = "AutoIce", ["Invisible Ice"] = "InvisibleIce", ["Fly"] = "Fly",
	["Noclip"] = "Noclip", ["No Fall Dmg"] = "NoFall", ["Mob Ai Breaker"] = "MobAiBreaker",
	["Free Void Mobs"] = "VoidMobs", ["Full Bright"] = "FullBright", ["No fog"] = "AutoNoFog",
	["Auto Otimize Game"] = "AutoOtimizeGame", ["Floor 2: Terrain"] = "DeleteTerrain",
}

local function takeSnapshot()
	local snap = { Keys = {} }
	for _, field in pairs(SLOT_TOGGLES) do snap[field] = Configs[field] end
	for _, field in ipairs({ "MobEspDistance", "IceRampAngle", "IceStairAngle", "FlySpeed", "NameMode" }) do
		snap[field] = Configs[field]
	end
	for name, key in pairs(Configs.Keys) do snap.Keys[name] = key end
	return snap
end
local SLOT_DEFAULT = takeSnapshot()

local canFile = typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
local dirty = false
local function Save() dirty = true end

if canFile and isfile(ConfigFile) then
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(ConfigFile)) end)
	if ok and typeof(data) == "table" then
		for k, v in pairs(data) do
			if k == "Keys" and typeof(v) == "table" then
				for name, key in pairs(v) do
					if typeof(key) == "string" then Configs.Keys[name] = key end
				end
			elseif Configs[k] ~= nil and typeof(v) == typeof(Configs[k]) then
				Configs[k] = v
			end
		end
	end
end

if canFile then
	task.spawn(function()
		while task.wait(2) and alive() do
			if dirty then
				dirty = false
				pcall(function() writefile(ConfigFile, HttpService:JSONEncode(Configs)) end)
			end
		end
	end)
end

local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do obj[k] = v end
	if parent then obj.Parent = parent end
	return obj
end

local function tween(obj, props, t, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function hpColor(pct)
	if pct > 0.90 then return Color3.fromRGB(50, 215, 80)
	elseif pct > 0.75 then return Color3.fromRGB(150, 240, 140)
	elseif pct > 0.50 then return Color3.fromRGB(255, 220, 120)
	elseif pct > 0.25 then return Color3.fromRGB(255, 160, 100)
	elseif pct > 0.10 then return Color3.fromRGB(255, 105, 180)
	elseif pct > 0.05 then return Color3.fromRGB(190, 80, 255) end
	return Color3.fromRGB(255, 40, 80)
end

local function isDark(c)
	return c.R * 0.299 + c.G * 0.587 + c.B * 0.114 < 0.45
end

local function strokeFor(c)
	return isDark(c) and Color3.fromRGB(230, 230, 230) or Color3.fromRGB(30, 30, 30)
end

local function makeHealthBar(parent, pos, size, textSize)
	local back = new("Frame", { BackgroundColor3 = Color3.fromRGB(35, 35, 35), BorderSizePixel = 0, Position = pos, Size = size }, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, back)
	new("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(20, 12, 30) }, back)
	local fill = new("Frame", { BackgroundColor3 = hpColor(1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, back)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(180, 180, 180)) }, fill)
	local text = new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.FredokaOne,
		TextSize = textSize, TextStrokeTransparency = 0, TextColor3 = Color3.new(1, 1, 1), Text = "",
	}, back)
	return fill, text
end

local function setHealth(fill, text, hum)
	local max = math.max(hum.MaxHealth, 1)
	local hp = math.clamp(hum.Health, 0, max)
	local pct = hp / max
	fill.Size = UDim2.fromScale(pct, 1)
	fill.BackgroundColor3 = hpColor(pct)
	text.Text = string.format("%d/%d", math.floor(hp + 0.5), math.floor(max + 0.5))
end

local SHARKO     = "rbxassetid://12989542699"
local ACCENT     = Color3.new(1, 1, 1)
local INK        = Color3.new(0, 0, 0)
local PANEL      = Color3.fromRGB(20, 20, 20)
local LINE       = Color3.fromRGB(44, 44, 44)
local EDGE       = Color3.fromRGB(88, 88, 88)
local TEXT       = Color3.new(1, 1, 1)
local MUTED      = Color3.fromRGB(155, 155, 155)
local BTN_ACTIVE = ACCENT

local DeepFont  = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic)
local SmallFont = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

local MIN_W, MIN_H, MAX_W, MAX_H = 310, 260, 760, 660
local DEF_W, DEF_H = 352, 340
local TOP, HEAD, TABS = 22, 42, 32

local TAB_NAMES = { ["Destroy Models"] = "Destroy" }

local KEY_SHORT = {
	Zero = "0", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7",
	Eight = "8", Nine = "9", LeftControl = "LCtrl", RightControl = "RCtrl", LeftShift = "LShift",
	RightShift = "RShift", LeftAlt = "LAlt", RightAlt = "RAlt", CapsLock = "Caps",
}

for _, n in ipairs({ "DeepHub", "DeepHubBlacklist" }) do
	local old = PlayerGui:FindFirstChild(n)
	if old then old:Destroy() end
end

local ScreenGui = new("ScreenGui", {
	Name = "DeepHub", ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ResetOnSpawn = false,
	DisplayOrder = 9999, IgnoreGuiInset = true,
}, PlayerGui)

local function round(obj, r)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, obj)
end

local function outline(obj, color, thickness)
	return new("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end

local function fitText(obj, max)
	obj.TextScaled = true
	new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 8 }, obj)
end

local function sharko(parent, size, pos, z)
	return new("ImageLabel", {
		Name = "Sharko", AnchorPoint = Vector2.new(0.5, 0.44), Position = pos, Size = UDim2.fromOffset(size * 2.1, size * 2.1),
		BackgroundTransparency = 1, Image = SHARKO, ScaleType = Enum.ScaleType.Fit, ZIndex = z or 3,
	}, parent)
end

Configs.HubW = math.clamp(Configs.HubW, MIN_W, MAX_W)
Configs.HubH = math.clamp(Configs.HubH, MIN_H, MAX_H)

local Frame = new("Frame", {
	Name = "Frame", Position = UDim2.new(0.5, -Configs.HubW / 2, 0.5, -Configs.HubH / 2),
	Size = UDim2.fromOffset(Configs.HubW, Configs.HubH), BackgroundTransparency = 1, BorderSizePixel = 0,
}, ScreenGui)

if Configs.MenuX >= 0 then
	Frame.Position = UDim2.fromScale(math.clamp(Configs.MenuX, 0, 0.9), math.clamp(Configs.MenuY, 0, 0.9))
end

local Shell = new("Frame", { Name = "Shell", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, Frame)
local ShellScale = new("UIScale", { Scale = 0 }, Shell)

local Main = new("Frame", {
	Name = "Main", Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP),
	BackgroundColor3 = INK, BorderSizePixel = 0, Active = true,
}, Shell)
round(Main, 14)
outline(Main, ACCENT, 2.5)

local Header = new("Frame", {
	Name = "Header", Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Active = true,
}, Main)
new("TextLabel", {
	Name = "Title", Position = UDim2.fromOffset(66, 0), Size = UDim2.new(1, -130, 1, 0), BackgroundTransparency = 1,
	Text = "Vercel Deep Hub", TextSize = 24, FontFace = DeepFont, TextColor3 = TEXT,
	TextXAlignment = Enum.TextXAlignment.Left,
}, Header)

local Body = new("Frame", {
	Name = "Body", Position = UDim2.fromOffset(6, HEAD), Size = UDim2.new(1, -12, 1, -HEAD - TABS - 16), BackgroundTransparency = 1,
}, Main)

local Scroling = new("ScrollingFrame", {
	Name = "Scroling", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true,
	ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, Body)
new("UIPadding", {
	PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 12),
	PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 7),
}, Scroling)
local Grid = new("UIGridLayout", {
	CellPadding = UDim2.fromOffset(9, 7), SortOrder = Enum.SortOrder.LayoutOrder,
}, Scroling)

local function layoutGrid()
	local cols = math.max(2, math.floor((Configs.HubW - 24) / 155))
	Grid.CellSize = UDim2.new(1 / cols, -math.ceil(9 * (cols - 1) / cols), 0, 60)
end
layoutGrid()

local TabBar = new("Frame", {
	Name = "Tabs", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -7), Size = UDim2.new(1, -26, 0, TABS - 6),
	BackgroundTransparency = 1, ZIndex = 4,
}, Main)
local TabMark = new("Frame", {
	Name = "Mark", BackgroundColor3 = ACCENT, BorderSizePixel = 0, Size = UDim2.fromScale(0.2, 1),
}, TabBar)
round(TabMark, 9)
local TabShark = sharko(TabMark, 32, UDim2.new(0.5, 0, 0, -9), 2)

local Grip = new("TextButton", {
	Name = "Resize", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -1, 1, -1), Size = UDim2.fromOffset(18, 18),
	BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 5,
}, Main)
for i, len in ipairs({ 13, 6 }) do
	local at = i == 1 and 7 or 10
	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(at, at), Size = UDim2.fromOffset(len, 2),
		Rotation = -45, BackgroundColor3 = ACCENT, BorderSizePixel = 0,
	}, Grip)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
end

sharko(Shell, 78, UDim2.fromOffset(22, 24), 5)

local Bubble = new("TextButton", {
	Name = "Bubble", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(60, 60), Text = "",
	Position = UDim2.fromScale(math.clamp(Configs.BubbleX, 0.02, 0.98), math.clamp(Configs.BubbleY, 0.04, 0.96)),
	BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 10,
}, ScreenGui)
local BubbleScale = new("UIScale", { Scale = 0 }, Bubble)
local BubbleShark = sharko(Bubble, 64, UDim2.fromScale(0.5, 0.46), 2)
TweenService:Create(BubbleShark, TweenInfo.new(1.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Position = UDim2.fromScale(0.5, 0.54) }):Play()

local hubVisible, folded = true, false
local closeBlacklistPanel = function() end

local function setFolded(state)
	folded = state
	BubbleShark.Rotation = state and 18 or -18
	tween(BubbleShark, { Rotation = 0 }, 0.5, Enum.EasingStyle.Back)
	if state then
		closeBlacklistPanel()
		local tw = tween(ShellScale, { Scale = 0 }, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw.Completed:Connect(function(st)
			if st == Enum.PlaybackState.Completed and folded then Shell.Visible = false end
		end)
	else
		Shell.Visible = true
		tween(ShellScale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back)
	end
end

local function setHubVisible(state)
	hubVisible = state
	if state then
		Bubble.Visible = true
		tween(BubbleScale, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
		setFolded(false)
	else
		setFolded(true)
		local tw = tween(BubbleScale, { Scale = 0 }, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw.Completed:Connect(function(st)
			if st == Enum.PlaybackState.Completed and not hubVisible then Bubble.Visible = false end
		end)
	end
end

local function toggleHub()
	if hubVisible and folded then setFolded(false) else setHubVisible(not hubVisible) end
end
task.defer(function() setHubVisible(true) end)

do
	local mode, dragStart, startPos, startW, startH, conn
	local function stop()
		local moved = (Ui:GetMouseLocation() - dragStart).Magnitude >= 6
		local vp = workspace.CurrentCamera.ViewportSize
		if mode == "bubble" then
			if moved then
				local at = Bubble.Position
				Configs.BubbleX = math.clamp(at.X.Scale + at.X.Offset / vp.X, 0.02, 0.98)
				Configs.BubbleY = math.clamp(at.Y.Scale + at.Y.Offset / vp.Y, 0.04, 0.96)
				Bubble.Position = UDim2.fromScale(Configs.BubbleX, Configs.BubbleY)
			else
				setFolded(not folded)
			end
		elseif moved then
			local at = Frame.Position
			Configs.MenuX = math.clamp(at.X.Scale + at.X.Offset / vp.X, 0, 0.9)
			Configs.MenuY = math.clamp(at.Y.Scale + at.Y.Offset / vp.Y, 0, 0.9)
			Frame.Position = UDim2.fromScale(Configs.MenuX, Configs.MenuY)
		end
		if moved then Save() end
		mode = nil
		if conn then conn:Disconnect(); conn = nil end
	end
	local function attach(handle, kind)
		handle.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 or mode then return end
			mode, dragStart, startPos = kind, Ui:GetMouseLocation(), (kind == "bubble" and Bubble or Frame).Position
			startW, startH = Configs.HubW, Configs.HubH
			conn = track(RunService.Heartbeat, function()
				local d = Ui:GetMouseLocation() - dragStart
				if mode == "size" then
					Configs.HubW = math.floor(math.clamp(startW + d.X, MIN_W, MAX_W))
					Configs.HubH = math.floor(math.clamp(startH + d.Y, MIN_H, MAX_H))
					Frame.Size = UDim2.fromOffset(Configs.HubW, Configs.HubH)
					layoutGrid()
				elseif mode == "bubble" then
					if d.Magnitude >= 6 then Bubble.Position = startPos + UDim2.fromOffset(d.X, d.Y) end
				else
					Frame.Position = startPos + UDim2.fromOffset(d.X, d.Y)
				end
			end)
		end)
	end
	attach(Header, "move")
	attach(Main, "move")
	attach(Scroling, "move")
	attach(Bubble, "bubble")
	attach(Grip, "size")
	track(Ui.InputEnded, function(input)
		if mode and input.UserInputType == Enum.UserInputType.MouseButton1 then stop() end
	end)
end

local currentCategory, categoryData, categoryOrder = nil, {}, {}

local function placeTabs(animate)
	local total, x = 0, 0
	for _, name in ipairs(categoryOrder) do total += #categoryData[name].button.Text + 3 end
	for _, name in ipairs(categoryOrder) do
		local btn = categoryData[name].button
		local w = (#btn.Text + 3) / total
		btn.Size, btn.Position = UDim2.fromScale(w, 1), UDim2.fromScale(x, 0)
		x += w
		if name == currentCategory then
			local goal = { Size = btn.Size, Position = btn.Position }
			if animate then
				tween(TabMark, goal, 0.35, Enum.EasingStyle.Back)
			else
				TabMark.Size, TabMark.Position = goal.Size, goal.Position
			end
		end
	end
end

local function showCategory(name)
	if currentCategory == name then return end
	closeBlacklistPanel()
	local old = categoryData[currentCategory]
	if old then
		for _, f in ipairs(old.items) do f.Visible = false end
		tween(old.button, { TextColor3 = MUTED })
	end
	currentCategory = name
	local cur = categoryData[name]
	for _, f in ipairs(cur.items) do f.Visible = true end
	tween(cur.button, { TextColor3 = INK }, 0.25)
	Scroling.CanvasPosition = Vector2.zero
	TabShark.Rotation = -20
	tween(TabShark, { Rotation = 0 }, 0.5, Enum.EasingStyle.Back)
	placeTabs(old ~= nil)
end

local function getCategory(name)
	if categoryData[name] then return categoryData[name] end
	local btn = new("TextButton", {
		Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false,
		Text = TAB_NAMES[name] or name, FontFace = DeepFont, TextColor3 = MUTED, ZIndex = 3,
	}, TabBar)
	fitText(btn, 14)
	new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, btn)
	local cat = { button = btn, items = {} }
	categoryData[name] = cat
	table.insert(categoryOrder, name)
	btn.MouseButton1Click:Connect(function() showCategory(name) end)
	btn.MouseEnter:Connect(function() if currentCategory ~= name then tween(btn, { TextColor3 = TEXT }) end end)
	btn.MouseLeave:Connect(function() if currentCategory ~= name then tween(btn, { TextColor3 = MUTED }) end end)
	if currentCategory == nil then showCategory(name) else placeTabs(false) end
	return cat
end

local function addItem(catName, container)
	local cat = getCategory(catName)
	container.Visible = (currentCategory == catName)
	container.LayoutOrder = #cat.items + 1
	container.Parent = Scroling
	table.insert(cat.items, container)
end

local function makeCard(name, hasKey)
	local container = new("Frame", { Name = name, BackgroundColor3 = INK, BorderSizePixel = 0 })
	round(container, 10)
	local stroke = outline(container, EDGE, 1.5)
	local label = new("TextLabel", {
		Name = "Function Name", Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, hasKey and -62 or -20, 0, 20),
		BackgroundTransparency = 1, Text = (name:gsub("^Destroy ", "")), FontFace = DeepFont, TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, container)
	fitText(label, 18)
	local row = new("Frame", {
		Name = "Row", Position = UDim2.fromOffset(10, 30), Size = UDim2.new(1, -20, 0, 22), BackgroundTransparency = 1,
	}, container)
	return container, stroke, row
end

local function actionButton(row, text, size, pos)
	local btn = new("TextButton", {
		Name = "Button", Position = pos or UDim2.new(), Size = size or UDim2.fromScale(1, 1), BackgroundColor3 = ACCENT,
		BorderSizePixel = 0, AutoButtonColor = false, Text = text, FontFace = DeepFont, TextColor3 = INK, ZIndex = 3,
	}, row)
	fitText(btn, 17)
	round(btn, 8)
	btn.MouseEnter:Connect(function() tween(btn, { BackgroundColor3 = Color3.fromRGB(205, 205, 205) }) end)
	btn.MouseLeave:Connect(function() tween(btn, { BackgroundColor3 = ACCENT }) end)
	btn.MouseButton1Click:Connect(function()
		local x = btn.Position.X + UDim.new(btn.Size.X.Scale * 0.8, btn.Size.X.Offset * 0.8)
		local jumper = sharko(row, 34, UDim2.new(x, UDim.new(0, 14)), 2)
		jumper.Rotation = -25
		local up = tween(jumper, { Position = UDim2.new(x, UDim.new(0, -12)), Rotation = 5 }, 0.22)
		up.Completed:Connect(function()
			local down = tween(jumper, { Position = UDim2.new(x, UDim.new(0, 14)), Rotation = 30 }, 0.2,
				Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			down.Completed:Connect(function() jumper:Destroy() end)
		end)
	end)
	return btn
end

local ToggleList = {}
local BindPaint  = {}
local Binding    = { active = nil, stamp = 0 }

local function keyLabel(k) return (k and k ~= "") and (KEY_SHORT[k] or k) or "Key" end

local function keyChip(parent, props, getKey, setKey, isHub)
	props.Name, props.BackgroundColor3, props.BorderSizePixel = "KeyBind", PANEL, 0
	props.AutoButtonColor, props.Text, props.FontFace = false, "", SmallFont
	local btn = new("TextButton", props, parent)
	fitText(btn, 12)
	new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }, btn)
	round(btn, 6)
	local stroke = outline(btn, LINE, 1)

	local function paint()
		local k = getKey()
		btn.Text = keyLabel(k)
		btn.TextColor3 = (k and k ~= "") and TEXT or MUTED
		stroke.Color = LINE
	end
	paint()

	btn.MouseButton1Click:Connect(function()
		if Binding.active then Binding.active.cancel() end
		Binding.active = {
			isHub = isHub,
			cancel = paint,
			finish = function(key)
				Binding.active = nil
				Binding.stamp = os.clock()
				setKey(key)
				paint()
				Save()
			end,
		}
		btn.Text = "..."
		btn.TextColor3 = TEXT
		stroke.Color = ACCENT
	end)
	return paint
end

local function clearOthers(owner, key)
	for other, k in pairs(Configs.Keys) do
		if other ~= owner and k == key then
			Configs.Keys[other] = ""
			if BindPaint[other] then BindPaint[other]() end
		end
	end
end

local function createToggle(catName, toggleName, opts)
	opts = opts or {}
	local hasKey = opts.key ~= false
	local container, stroke, row = makeCard(toggleName, hasKey)
	local obj = { frame = container }
	local isActive = false
	local lane, fill, swimmer
	local mainSize = UDim2.fromScale(1, 1)

	if opts.number then
		local boxSize = opts.freeText and UDim2.new(0.55, 0, 1, 0) or UDim2.new(0, 46, 1, 0)
		mainSize = opts.freeText and UDim2.new(0.45, -7, 1, 0) or UDim2.new(1, -53, 1, 0)
		local box = new("TextBox", {
			Name = "TextBox", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = boxSize,
			BackgroundColor3 = PANEL, BorderSizePixel = 0, ClearTextOnFocus = false,
			Text = opts.numberText or "", PlaceholderText = opts.freeText and "Name" or "0",
			PlaceholderColor3 = MUTED, TextColor3 = TEXT, TextSize = 12, FontFace = SmallFont, ClipsDescendants = true,
		}, row)
		round(box, 6)
		local boxStroke = outline(box, LINE, 1)
		box.Focused:Connect(function() boxStroke.Color = ACCENT end)
		if not opts.freeText then box:GetPropertyChangedSignal("Text"):Connect(function()
			local raw = box.Text
			local clean = (raw:gsub("%D", ""))
			if opts.negative and raw:sub(1, 1) == "-" then clean = "-" .. clean end
			if clean ~= raw then box.Text = clean end
		end) end
		box.FocusLost:Connect(function()
			boxStroke.Color = LINE
			if opts.onNumber then box.Text = tostring(opts.onNumber(box.Text)) end
		end)
		obj.numberBox = box
	end

	if hasKey then
		BindPaint[toggleName] = keyChip(container,
			{ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 6), Size = UDim2.fromOffset(38, 17) },
			function() return Configs.Keys[toggleName] end,
			function(key)
				if key ~= "" then clearOthers(toggleName, key) end
				Configs.Keys[toggleName] = key
			end)
	end

	if opts.action then
		local go = actionButton(row, opts.actionText or "Spawn", mainSize)
		go.MouseButton1Click:Connect(function()
			if opts.onKey then opts.onKey() end
		end)
	else
		lane = new("TextButton", {
			Name = "Lane", Size = mainSize, BackgroundColor3 = LINE, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
		}, row)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, lane)
		fill = new("Frame", {
			Size = UDim2.new(0, 24, 1, 0), BackgroundColor3 = ACCENT, BackgroundTransparency = 1, BorderSizePixel = 0,
		}, lane)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
		swimmer = sharko(lane, 32, UDim2.new(0, 15, 0.5, -2), 3)
		swimmer.ImageColor3 = Color3.fromRGB(125, 125, 125)
	end

	local function render()
		if not lane then return end
		swimmer.Rotation = isActive and 16 or -16
		tween(swimmer, {
			Position = isActive and UDim2.new(1, -15, 0.5, -2) or UDim2.new(0, 15, 0.5, -2),
			Rotation = 0,
			ImageColor3 = isActive and Color3.new(1, 1, 1) or Color3.fromRGB(125, 125, 125),
		}, 0.35)
		tween(fill, {
			Size = isActive and UDim2.fromScale(1, 1) or UDim2.new(0, 24, 1, 0),
			BackgroundTransparency = isActive and 0 or 1,
		}, 0.35)
		tween(stroke, { Color = isActive and ACCENT or EDGE, Thickness = isActive and 2.5 or 1.5 }, 0.25)
	end

	function obj.isActive() return isActive end
	function obj.setActive(v) isActive = v; render() end
	function obj.apply(v)
		if isActive == v then return end
		isActive = v
		render()
		if opts.onToggle then opts.onToggle(v) end
	end
	function obj.flip()
		isActive = not isActive
		render()
		if opts.onToggle then opts.onToggle(isActive) end
		Save()
	end
	function obj.press()
		if opts.onKey then opts.onKey() else obj.flip() end
	end
	if lane then lane.MouseButton1Click:Connect(obj.flip) end

	ToggleList[toggleName] = obj
	addItem(catName, container)
	return obj
end

local function createSlider(catName, name, minimum, maximum, value, onChange)
	local container, _, row = makeCard(name, true)
	local number = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Size = UDim2.fromOffset(38, 20),
		BackgroundTransparency = 1, FontFace = SmallFont, TextSize = 13, TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, container)
	local lane = new("TextButton", {
		Name = "Slider", Size = UDim2.fromScale(1, 1), BackgroundColor3 = LINE, BorderSizePixel = 0,
		AutoButtonColor = false, Text = "",
	}, row)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, lane)
	local fill = new("Frame", { BackgroundColor3 = ACCENT, BorderSizePixel = 0 }, lane)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local swimmer = sharko(lane, 32, UDim2.new(), 3)

	local function refresh()
		local alpha = (value - minimum) / (maximum - minimum)
		number.Text = tostring(value)
		fill.Size = UDim2.new(alpha, 30 * (1 - alpha), 1, 0)
		swimmer.Position = UDim2.new(alpha, 15 - 30 * alpha, 0.5, -2)
	end
	local function setFrom(x)
		local alpha = math.clamp((x - lane.AbsolutePosition.X) / lane.AbsoluteSize.X, 0, 1)
		value = math.floor(minimum + (maximum - minimum) * alpha + 0.5)
		refresh()
		onChange(value)
	end
	value = math.clamp(value, minimum, maximum)
	refresh()

	local dragging = false
	lane.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			setFrom(input.Position.X)
		end
	end)
	track(Ui.InputChanged, function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then setFrom(input.Position.X) end
	end)
	track(Ui.InputEnded, function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
			Save()
		end
	end)
	addItem(catName, container)
	return function(v)
		value = math.clamp(v, minimum, maximum)
		refresh()
		onChange(value)
	end
end

local function createButton(catName, buttonName, callback)
	local container, _, row = makeCard(buttonName, false)
	local btn = actionButton(row, catName == "Destroy Models" and "Destroy" or "Open")
	btn.MouseButton1Click:Connect(function()
		if callback then callback() end
	end)
	addItem(catName, container)
	return btn
end

local ChestESP = (function()
	local OFFSET = Vector3.new(0, 2.5, 0)
	local enabled = false
	local data, conns = {}, {}

	local function isChest(m)
		if not m:IsA("Model") then return false end
		if m:GetAttribute("LootName") then return true end
		local lid = m:FindFirstChild("Lid", true)
		local snd = lid and lid:FindFirstChild("ChestOpen", true)
		return snd ~= nil and snd:IsA("Sound")
	end

	local function getAdornee(m)
		return m:FindFirstChild("HumanoidRootPart", true) or m:FindFirstChild("Lid", true)
			or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	end

	local function remove(m)
		local d = data[m]
		if not d then return end
		d.Gui:Destroy()
		d.Highlight:Destroy()
		data[m] = nil
	end

	local function create(m)
		if not enabled or data[m] then return end
		local adornee = getAdornee(m)
		if not adornee then return end
local gui = new("BillboardGui", {
Name = "ChestESP", Parent = m, Adornee = adornee, AlwaysOnTop = true, MaxDistance = 600,
Size = UDim2.fromOffset(70, 14), StudsOffset = OFFSET,
})
local label = new("TextLabel", {
BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"),
Text = "Bau", TextSize = 12, TextColor3 = Color3.fromRGB(255, 221, 0),
TextStrokeTransparency = 0.4, TextStrokeColor3 = Color3.fromRGB(40, 30, 0),
}, gui)
local hl = new("Highlight", {
Name = "ChestESPHighlight", Parent = m, Adornee = m,
FillColor = Color3.fromRGB(255, 221, 0), OutlineColor = Color3.fromRGB(255, 240, 150),
FillTransparency = 0.85, OutlineTransparency = 0.35, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
})
data[m] = { Gui = gui, Highlight = hl, Adornee = adornee, Label = label }
	end

	local function folders()
return { workspace:FindFirstChild("Chests") or false, workspace:FindFirstChild("Thrown") or false }
	end

	local function setEnabled(state)
		if state == enabled then return end
		enabled = state
		if enabled then
for _, folder in ipairs(folders()) do
if folder then
				for _, o in ipairs(folder:GetDescendants()) do
					if isChest(o) then create(o) end
				end
				table.insert(conns, folder.DescendantAdded:Connect(function(o)
					if enabled and o:IsA("Model") then
						task.wait(0.1)
						if isChest(o) then create(o) end
					end
end))
end
end
else
for m in pairs(data) do remove(m) end
			for _, c in ipairs(conns) do c:Disconnect() end
			table.clear(conns)
		end
	end

	task.spawn(function()
		while alive() do
if enabled then
local c = LocalPlayer.Character
local hrp = c and c:FindFirstChild("HumanoidRootPart")
for m, d in pairs(data) do
if d.Adornee and d.Adornee.Parent and hrp then
d.Label.Text = "Bau " .. math.floor((d.Adornee.Position - hrp.Position).Magnitude) .. "m"
end
if not m.Parent then
remove(m)
					elseif not d.Adornee.Parent then
						d.Adornee = getAdornee(m)
						d.Gui.Adornee = d.Adornee
						d.Gui.Enabled = d.Adornee ~= nil
					end
				end
			end
			task.wait(0.5)
		end
	end)

return { setEnabled = setEnabled, isChest = isChest }
end)()

local ObeliskESP = (function()
local enabled = false
local data, conn = {}, nil

local function getAdornee(m)
if m:IsA("BasePart") then return m end
return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
end

local function remove(m)
local d = data[m]
if not d then return end
d.Gui:Destroy()
data[m] = nil
end

local function create(m)
if not enabled or data[m] then return end
if not (m:IsA("Model") or m:IsA("BasePart")) then return end
local adornee = getAdornee(m)
if not adornee then return end
local gui = new("BillboardGui", {
Name = "ObeliskESP", Parent = adornee, Adornee = adornee, AlwaysOnTop = true, MaxDistance = 1e6,
Size = UDim2.fromOffset(90, 14), StudsOffset = Vector3.new(0, 6, 0),
})
local label = new("TextLabel", {
BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json"),
Text = "Obelisco", TextSize = 12, TextColor3 = Color3.fromRGB(196, 130, 255),
TextStrokeTransparency = 0.4, TextStrokeColor3 = Color3.fromRGB(35, 10, 60),
}, gui)
data[m] = { Gui = gui, Adornee = adornee, Label = label }
end

local function setEnabled(state)
if state == enabled then return end
enabled = state
if enabled then
for _, o in ipairs(workspace:GetDescendants()) do
if o.Name == "Obelisk" then create(o) end
end
conn = track(workspace.DescendantAdded, function(o)
if enabled and o.Name == "Obelisk" then
task.wait(0.1)
create(o)
end
end)
else
for m in pairs(data) do remove(m) end
if conn then conn:Disconnect() conn = nil end
end
end

task.spawn(function()
while alive() do
if enabled then
local c = LocalPlayer.Character
local hrp = c and c:FindFirstChild("HumanoidRootPart")
for m, d in pairs(data) do
if not m.Parent or not d.Adornee.Parent then
remove(m)
elseif hrp then
d.Label.Text = "Obelisco " .. math.floor((d.Adornee.Position - hrp.Position).Magnitude) .. "m"
end
end
end
task.wait(0.5)
end
end)

return { setEnabled = setEnabled }
end)()

local Optimizer = (function()
	local enabled, processing = false, false
	local queue, queued, head, tail = {}, {}, 1, 0
	local conn
	local BATCH, BUDGET = 60, 0.006

	local function relevant(i)
		return i:IsA("BasePart") or i:IsA("ParticleEmitter") or i:IsA("Texture") or i:IsA("SurfaceAppearance")
	end

	local function isProtected(inst)
		local live, thrown = workspace:FindFirstChild("Live"), workspace:FindFirstChild("Thrown")
		if (live and inst:IsDescendantOf(live)) or (thrown and inst:IsDescendantOf(thrown)) then return true end
		local model = inst:FindFirstAncestorOfClass("Model")
		while model do
			if model:FindFirstChildOfClass("Humanoid") then return true end
			model = model:FindFirstAncestorOfClass("Model")
		end
		return false
	end

	local function isVfxPart(part)
		return part.Transparency > 0 or part.Material == Enum.Material.Neon or part.Material == Enum.Material.ForceField
			or part:FindFirstChildWhichIsA("ParticleEmitter") ~= nil or part:FindFirstChildWhichIsA("Beam") ~= nil
	end

	local function reduceParticle(emitter)
		if emitter:GetAttribute("HubReduced") then return end
		local rate = emitter.Rate
		local factor = (rate > 200 and 0.25) or (rate > 80 and 0.5) or (rate > 30 and 0.75)
		if factor then
			emitter:SetAttribute("HubReduced", true)
			emitter.Rate = rate * factor
		end
	end

	local function optimize(inst)
		if not inst.Parent or inst:IsA("Terrain") then return end
		if inst:IsA("ParticleEmitter") then
			reduceParticle(inst)
			return
		end
		if isProtected(inst) then return end
		if inst:IsA("BasePart") then
			inst.CastShadow = false
			if isVfxPart(inst) then return end
			inst.Material = Enum.Material.SmoothPlastic
			inst.Reflectance = 0
			if inst:IsA("MeshPart") then
				inst.TextureID = ""
				inst.RenderFidelity = Enum.RenderFidelity.Performance
			end
		elseif inst:IsA("Texture") then
			local p = inst.Parent
			if p:IsA("BasePart") and not isVfxPart(p) then inst.Transparency = 1 end
		elseif inst:IsA("SurfaceAppearance") then
			local p = inst.Parent
			if p:IsA("BasePart") and not isVfxPart(p) then
				inst.ColorMap, inst.NormalMap, inst.RoughnessMap, inst.MetalnessMap = "", "", "", ""
			end
		end
	end

	local function enqueue(inst)
		if queued[inst] or not relevant(inst) then return end
		queued[inst] = true
		tail += 1
		queue[tail] = inst
	end

	local function process()
		if processing then return end
		processing = true
		task.spawn(function()
			while enabled and head <= tail do
				local t0, n = os.clock(), 0
				while head <= tail and n < BATCH do
					local inst = queue[head]
					queue[head] = nil
					head += 1
					queued[inst] = nil
					pcall(optimize, inst)
					n += 1
					if os.clock() - t0 >= BUDGET then break end
				end
				task.wait()
			end
			if head > tail then queue, head, tail = {}, 1, 0 end
			processing = false
		end)
	end

	return {
		setEnabled = function()
			if enabled then return end
			enabled = true
			for _, o in ipairs(workspace:GetDescendants()) do enqueue(o) end
			process()
			conn = track(workspace.DescendantAdded, function(o)
				if enabled then enqueue(o); process() end
			end)
		end,
	}
end)()

local MobESP = (function()
	local OFFSET = Vector3.new(0, 3, 0)
	local enabled = false
	local mobs = {}

	local function shortName(raw)
		local s = raw:gsub("<.->", "")
		s = s:match("^[^,%(%[]+") or s
		s = s:match("^(.-)%s+[Oo]f%s") or s
		local last
		for word in s:gmatch("[%a'%-]+") do last = word end
		if not last then return raw end
		return (last:gsub("^%l", string.upper))
	end

	local function getHumanoid(m) return m:FindFirstChildWhichIsA("Humanoid") end
	local function getRoot(m)
		return m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Head")
			or m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso")
	end
	local function getOrigin()
		local c = LocalPlayer.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		return r and r.Position
	end

	local function isMob(m)
		if not m:IsA("Model") or Players:GetPlayerFromCharacter(m) then return false end
		if m.Parent and m.Parent.Name == "Corpses" then return false end
		local hum = getHumanoid(m)
		return hum ~= nil and hum.Health > 0
	end

	local function remove(m)
		local d = mobs[m]
		if not d then return end
		d.Gui:Destroy()
		if d.HealthConn then d.HealthConn:Disconnect() end
		if d.AncestryConn then d.AncestryConn:Disconnect() end
		mobs[m] = nil
	end

	local function update(m, origin)
		local d = mobs[m]
		if not d then return end
		origin = origin or getOrigin()
		local root = getRoot(m)
		local visible = enabled and origin ~= nil and root ~= nil
			and (origin - root.Position).Magnitude <= Configs.MobEspDistance
		d.Gui.Enabled = visible
		if not visible then return end
		local hum = getHumanoid(m)
		if hum then
			setHealth(d.Fill, d.Text, hum)
			local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
			d.Percent.Text = math.floor(pct * 100 + 0.5) .. "%"
			d.Percent.TextColor3 = hpColor(pct)
		end
	end

	local function create(m)
		if mobs[m] or m:FindFirstChild("MobESP") then return end
		local root = getRoot(m)
		if not root then return end
		local gui = new("BillboardGui", {
			Name = "MobESP", Parent = m, Adornee = root, AlwaysOnTop = true,
			Size = UDim2.fromOffset(200, 30), StudsOffset = OFFSET, MaxDistance = Configs.MobEspDistance,
		})
		new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(200, 14), Font = Enum.Font.FredokaOne, TextSize = 14,
			TextStrokeTransparency = 0.3, TextColor3 = Color3.fromRGB(255, 140, 170),
			Text = shortName(m:GetAttribute("MOB_rich_name") or m.Name),
		}, gui)
		local fill, text = makeHealthBar(gui, UDim2.fromOffset(77, 18), UDim2.fromOffset(46, 8), 8)
		local percent = new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(128, 15), Size = UDim2.fromOffset(40, 14),
			Font = Enum.Font.FredokaOne, TextSize = 13, TextStrokeTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "",
		}, gui)
		local d = { Gui = gui, Fill = fill, Text = text, Percent = percent }
		mobs[m] = d
		local hum = getHumanoid(m)
		if hum then d.HealthConn = hum.HealthChanged:Connect(function() update(m) end) end
		d.AncestryConn = m.AncestryChanged:Connect(function(_, parent) if not parent then remove(m) end end)
		update(m)
	end

	local function scan()
		local live = workspace:FindFirstChild("Live")
		if not live then return end
		for i, o in ipairs(live:GetChildren()) do
			if enabled and isMob(o) then create(o) end
			if i % 50 == 0 then task.wait() end
		end
	end

	task.spawn(function()
		local live = workspace:WaitForChild("Live", 30)
		if not live then return end
		live.ChildAdded:Connect(function(o)
			if not enabled or not o:IsA("Model") then return end
			task.spawn(function()
				if o:WaitForChild("Humanoid", 5) and isMob(o) then create(o) end
			end)
		end)
	end)

	task.spawn(function()
		while alive() do
			if enabled then
				local origin = getOrigin()
				for m in pairs(mobs) do
					if not m.Parent or not isMob(m) then remove(m) else update(m, origin) end
				end
			end
			task.wait(0.2)
		end
	end)

	return {
		setEnabled = function(state)
			enabled = state
			if state then task.spawn(scan) else for m in pairs(mobs) do remove(m) end end
		end,
		refreshDistance = function()
			for m, d in pairs(mobs) do
				d.Gui.MaxDistance = Configs.MobEspDistance
				update(m)
			end
		end,
	}
end)()

local ESP = (function()
	local DEFAULT_GUILD = Color3.fromRGB(221, 179, 65)
	local enabled = false
	local data = {}

	local function guildName(p)
		local o = p:FindFirstChild("Guild")
		if o and o:IsA("StringValue") and o.Value ~= "" then return o.Value end
		local a = p:GetAttribute("Guild")
		if typeof(a) == "string" and a ~= "" then return a end
		return "No Guild"
	end

	local function guildColor(p)
		local v = p:GetAttribute("GuildColor")
		if typeof(v) == "Color3" then return v end
		if typeof(v) == "string" then
			local r, g, b = v:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
			if r then return Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)) end
		end
		return DEFAULT_GUILD
	end

	local function adorneeOf(char)
		return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
			or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	end

	local friendCache = {}
	local function isFriend(p)
		local c = friendCache[p.UserId]
		if c == nil then
			friendCache[p.UserId] = false
			task.spawn(function()
				local ok, res = pcall(function() return LocalPlayer:IsFriendsWith(p.UserId) end)
				if ok then friendCache[p.UserId] = res end
			end)
			return false
		end
		return c
	end

	local function remove(p)
		local d = data[p]
		if not d then return end
		if d.Conn then d.Conn:Disconnect() end
		d.Gui:Destroy()
		data[p] = nil
	end

	local function update(p)
		local d = data[p]
		if not d then return end
		local char = p.Character
		local adornee = char and adorneeOf(char)
		if not adornee then d.Gui.Enabled = false; return end
		d.Gui.Adornee, d.Gui.Enabled = adornee, true
		if Configs.NameMode == "Display" then
			d.Name.Text = p.DisplayName
		elseif Configs.NameMode == "Username" then
			d.Name.Text = p.Name
		else
			d.Name.Text = p.DisplayName .. " (@" .. p.Name .. ")"
		end
		local g, myGuild = guildName(p), guildName(LocalPlayer)
		d.Guild.Text, d.Guild.TextColor3 = g, guildColor(p)
		d.Guild.TextStrokeColor3 = strokeFor(d.Guild.TextColor3)
		local ally = (g ~= "No Guild" and g == myGuild) or isFriend(p)
		d.Name.TextColor3 = ally and Color3.fromRGB(80, 255, 120) or Color3.new(1, 1, 1)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			setHealth(d.Fill, d.Text, hum)
			local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
			d.Percent.Text = math.floor(pct * 100 + 0.5) .. "%"
			d.Percent.TextColor3 = hpColor(pct)
		end
	end

	local function create(p)
		local char = p.Character
		local adornee = char and adorneeOf(char)
		if not adornee then return end
		local gui = new("BillboardGui", {
			Name = "PlayerESP", Adornee = adornee, Parent = char, AlwaysOnTop = true, MaxDistance = 1e6,
			Size = UDim2.fromOffset(200, 38), StudsOffset = Vector3.new(0, 2.6, 0),
		})
		local fill, text = makeHealthBar(gui, UDim2.fromOffset(62, 0), UDim2.fromOffset(76, 8), 8)
		local nameFont = Font.new("rbxasset://fonts/families/FredokaOne.json")
		local name = new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(200, 14),
			FontFace = nameFont, TextSize = 14, TextStrokeTransparency = 0.3, TextColor3 = Color3.new(1, 1, 1),
		}, gui)
		local guild = new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 24), Size = UDim2.fromOffset(200, 12),
			FontFace = nameFont, TextSize = 12, TextStrokeTransparency = 0.3,
			TextStrokeColor3 = Color3.fromRGB(60, 60, 60),
		}, gui)
		local percent = new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(144, -3), Size = UDim2.fromOffset(44, 14),
			Font = Enum.Font.FredokaOne, TextSize = 13, TextStrokeTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Left, Text = "",
		}, gui)
		local d = { Gui = gui, Fill = fill, Text = text, Name = name, Guild = guild, Percent = percent }
		data[p] = d
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then d.Conn = hum.HealthChanged:Connect(function() update(p) end) end
		update(p)
	end

	local function step()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				local d = data[p]
				if d and d.Gui.Parent ~= p.Character then remove(p); d = nil end
				if d then update(p) else create(p) end
			end
		end
	end

	track(Players.PlayerRemoving, remove)
	task.spawn(function()
		while alive() do
			if enabled then step() end
			task.wait(0.3)
		end
	end)

	return {
		setEnabled = function(state)
			enabled = state
			if state then step() else for p in pairs(data) do remove(p) end end
		end,
		guildName = guildName,
		guildColor = guildColor,
	}
end)()

local Blacklist = (function()
	local SoundService = game:GetService("SoundService")
	local RED = Color3.fromRGB(255, 70, 70)
	local DIM = Color3.fromRGB(120, 120, 120)
	local GRAY = Color3.fromRGB(140, 140, 140)
	local UiFont = DeepFont
	local flagged, joinedAt = {}, {}
	local tab, lastSig = "Server", ""
	local render

	local badge = new("Frame", {
		Name = "DangerBadge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(74, 38), BackgroundTransparency = 1, ZIndex = 4,
	}, Header)
	new("UIScale", { Scale = 0.6 }, badge)
	local edges = {}
	local function edge(cx, cy, rot)
		local e = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(40, 4),
			Rotation = rot, BackgroundColor3 = DIM, BorderSizePixel = 0, ZIndex = 4,
		}, badge)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, e)
		table.insert(edges, e)
	end
	edge(20, 33, 0)
	edge(10, 17.5, -60)
	edge(30, 17.5, 60)
	local function badgeText(text, x, y, w, size)
		return new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 26),
			Text = text, TextSize = size, FontFace = UiFont, TextColor3 = DIM, ZIndex = 5,
		}, badge)
	end
	local badgeMark = badgeText("!", 0, 8, 40, 26)
	local badgeNum = badgeText("0", 44, 6, 30, 32)

	local function recount()
		local n = 0
		for _ in pairs(flagged) do n += 1 end
		badgeNum.Text = tostring(n)
		for _, e in ipairs(edges) do tween(e, { BackgroundColor3 = n > 0 and RED or DIM }, 0.2) end
		tween(badgeMark, { TextColor3 = n > 0 and RED or DIM }, 0.2)
		tween(badgeNum, { TextColor3 = n > 0 and TEXT or DIM }, 0.2)
	end

	local alerts = new("Frame", {
		Name = "BlacklistAlerts", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0.2, 0),
		Size = UDim2.fromOffset(240, 400), BackgroundTransparency = 1,
	}, ScreenGui)
	new("UIListLayout", {
		Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, alerts)

	local lastBeep, order = 0, 0
	local function beep()
		if os.clock() - lastBeep < 0.6 then return end
		lastBeep = os.clock()
		task.spawn(function()
			for _ = 1, 2 do
				local s = new("Sound", {
					SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 2, PlaybackSpeed = 1.25,
				}, SoundService)
				s:Play()
				Debris:AddItem(s, 3)
				task.wait(0.18)
			end
		end)
	end

	local function notify(p)
		order += 1
		beep()
		local g = ESP.guildName(p)
		local slot = new("Frame", {
			Size = UDim2.fromOffset(240, 50), BackgroundTransparency = 1, LayoutOrder = order,
		}, alerts)
		local card = new("Frame", {
			Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(270, 0), BorderSizePixel = 0,
			BackgroundColor3 = PANEL, ZIndex = 20,
		}, slot)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, card)
		new("UIStroke", { Thickness = 2, Color = RED }, card)
		new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -66, 0, 22),
			Text = p.Name .. " entrou", TextSize = 19, FontFace = UiFont, TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 21,
		}, card)
		new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 27), Size = UDim2.new(1, -66, 0, 18),
			Text = g, TextSize = 16, FontFace = UiFont, TextColor3 = g ~= "No Guild" and ESP.guildColor(p) or GRAY,
			TextStrokeColor3 = strokeFor(g ~= "No Guild" and ESP.guildColor(p) or GRAY), TextStrokeTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 21,
		}, card)
		sharko(card, 56, UDim2.new(1, -26, 0, 14), 22)
		tween(card, { Position = UDim2.new() }, 0.3, Enum.EasingStyle.Back)
		task.delay(2.5, function()
			local tw = tween(card, { Position = UDim2.fromOffset(270, 0) }, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw.Completed:Connect(function() slot:Destroy() end)
		end)
	end

	local function matches(p)
		if Configs.BlacklistPlayers[tostring(p.UserId)] then return true end
		local g = ESP.guildName(p)
		return g ~= "No Guild" and Configs.BlacklistGuilds[g] ~= nil
	end

	local function check(quiet)
		local now = os.clock()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				local m = matches(p)
				if m and not flagged[p] then
					if quiet or not joinedAt[p] or now - joinedAt[p] >= 1.5 then
						flagged[p] = true
						if not quiet then notify(p) end
					end
				elseif not m and flagged[p] then
					flagged[p] = nil
				end
			end
		end
		recount()
	end

	track(Players.PlayerAdded, function(p) joinedAt[p] = os.clock() end)
	track(Players.PlayerRemoving, function(p)
		flagged[p], joinedAt[p] = nil, nil
		recount()
	end)

	local panel = new("Frame", {
		Name = "Panel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0,
		Visible = false, Active = true, ZIndex = 6,
	}, Body)

	local function smallButton(parent, text, pos, size, anchor)
		local b = new("TextButton", {
			Text = text, Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero,
			BackgroundColor3 = LINE, BorderSizePixel = 0, AutoButtonColor = false,
			TextColor3 = TEXT, TextSize = 16, FontFace = UiFont,
		}, parent)
		round(b, 8)
		return b
	end

	local tabServer = smallButton(panel, "Server", UDim2.fromOffset(5, 3), UDim2.new(0.5, -26, 0, 28))
	local tabList = smallButton(panel, "Blacklist", UDim2.new(0.5, -15, 0, 3), UDim2.new(0.5, -26, 0, 28))
	local closeBtn = smallButton(panel, "X", UDim2.new(1, -7, 0, 3), UDim2.fromOffset(28, 28), Vector2.new(1, 0))

	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = ACCENT,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	}, panel)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 7),
	}, list)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local function newRow(ord, marked)
		local r = new("Frame", {
			Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = INK, BorderSizePixel = 0, LayoutOrder = ord,
		}, list)
		round(r, 10)
		outline(r, marked and RED or EDGE, marked and 2 or 1.5)
		return r
	end

	local function label(parent, text, pos, size, textSize, color)
		return new("TextLabel", {
			BackgroundTransparency = 1, Text = text, Position = pos, Size = size, TextSize = textSize,
			TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left,
			TextStrokeColor3 = strokeFor(color), TextStrokeTransparency = isDark(color) and 0.3 or 1,
			TextTruncate = Enum.TextTruncate.AtEnd, FontFace = UiFont,
		}, parent)
	end

	local function styleToggle(btn, on, enabled)
		btn.BackgroundColor3 = on and ACCENT or LINE
		btn.TextColor3 = on and INK or TEXT
		btn.TextTransparency = enabled and 0 or 0.6
	end

	local function signature()
		local t = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then
				local g = ESP.guildName(p)
				t[#t + 1] = p.UserId .. ":" .. g .. ":" .. (Configs.BlacklistPlayers[tostring(p.UserId)] and 1 or 0)
					.. (Configs.BlacklistGuilds[g] and 1 or 0)
			end
		end
		table.sort(t)
		return table.concat(t, "|")
	end

	local function emptyLabel(text)
		local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 130), BackgroundTransparency = 1, LayoutOrder = 1 }, list)
		sharko(holder, 84, UDim2.new(0.5, 0, 0, 50))
		new("TextLabel", {
			Position = UDim2.fromOffset(0, 98), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
			Text = text, TextSize = 18, TextColor3 = TEXT, FontFace = DeepFont,
		}, holder)
	end

	local function changed()
		Save()
		check(true)
		render()
	end

	render = function()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		tabServer.BackgroundColor3 = tab == "Server" and BTN_ACTIVE or LINE
		tabList.BackgroundColor3 = tab == "Blacklist" and BTN_ACTIVE or LINE
		tabServer.TextColor3 = tab == "Server" and INK or TEXT
		tabList.TextColor3 = tab == "Blacklist" and INK or TEXT

		if tab == "Server" then
			lastSig = signature()
			local players = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LocalPlayer then table.insert(players, p) end
			end
			table.sort(players, function(a, b)
				local fa, fb = matches(a), matches(b)
				if fa ~= fb then return fa end
				return a.Name:lower() < b.Name:lower()
			end)
			if #players == 0 then emptyLabel("No other players") end
			for i, p in ipairs(players) do
				local g = ESP.guildName(p)
				local hasGuild = g ~= "No Guild"
				local row = newRow(i, matches(p))
				label(row, p.DisplayName .. " (@" .. p.Name .. ")", UDim2.fromOffset(10, 4), UDim2.new(1, -142, 0, 20), 17, TEXT)
				label(row, g, UDim2.fromOffset(10, 25), UDim2.new(1, -142, 0, 17), 15, hasGuild and ESP.guildColor(p) or GRAY)
				local bp = smallButton(row, "Player", UDim2.new(1, -70, 0.5, 0), UDim2.fromOffset(56, 26), Vector2.new(1, 0.5))
				local bg = smallButton(row, "Guild", UDim2.new(1, -9, 0.5, 0), UDim2.fromOffset(56, 26), Vector2.new(1, 0.5))
				styleToggle(bp, Configs.BlacklistPlayers[tostring(p.UserId)] ~= nil, true)
				styleToggle(bg, hasGuild and Configs.BlacklistGuilds[g] ~= nil, hasGuild)
				bp.MouseButton1Click:Connect(function()
					local k = tostring(p.UserId)
					Configs.BlacklistPlayers[k] = (not Configs.BlacklistPlayers[k]) and p.Name or nil
					changed()
				end)
				if hasGuild then
					bg.MouseButton1Click:Connect(function()
						Configs.BlacklistGuilds[g] = (not Configs.BlacklistGuilds[g]) and true or nil
						changed()
					end)
				end
			end
		else
			local entries = {}
			for id, name in pairs(Configs.BlacklistPlayers) do
				table.insert(entries, { kind = "Player", key = id, name = tostring(name) })
			end
			for g in pairs(Configs.BlacklistGuilds) do
				table.insert(entries, { kind = "Guild", key = g, name = g })
			end
			table.sort(entries, function(a, b)
				if a.kind ~= b.kind then return a.kind < b.kind end
				return a.name:lower() < b.name:lower()
			end)
			if #entries == 0 then emptyLabel("Blacklist is empty") end
			for i, e in ipairs(entries) do
				local row = newRow(i, false)
				label(row, e.name, UDim2.fromOffset(10, 4), UDim2.new(1, -96, 0, 20), 17,
					e.kind == "Guild" and Color3.fromRGB(221, 179, 65) or TEXT)
				label(row, e.kind, UDim2.fromOffset(10, 25), UDim2.new(1, -96, 0, 17), 15, MUTED)
				local rm = smallButton(row, "Remove", UDim2.new(1, -9, 0.5, 0), UDim2.fromOffset(70, 26), Vector2.new(1, 0.5))
				rm.MouseEnter:Connect(function() rm.BackgroundColor3, rm.TextColor3 = ACCENT, INK end)
				rm.MouseLeave:Connect(function() rm.BackgroundColor3, rm.TextColor3 = LINE, TEXT end)
				rm.MouseButton1Click:Connect(function()
					if e.kind == "Player" then Configs.BlacklistPlayers[e.key] = nil else Configs.BlacklistGuilds[e.key] = nil end
					changed()
				end)
			end
		end
	end

	tabServer.MouseButton1Click:Connect(function() tab = "Server"; render() end)
	tabList.MouseButton1Click:Connect(function() tab = "Blacklist"; render() end)

	closeBlacklistPanel = function() panel.Visible = false end
	closeBtn.MouseButton1Click:Connect(closeBlacklistPanel)

	task.spawn(function()
		while alive() do
			check(false)
			if panel.Visible and tab == "Server" and signature() ~= lastSig then render() end
			task.wait(1)
		end
	end)

	return {
		open = function()
			tab = "Server"
			panel.Visible = true
			render()
		end,
	}
end)()

local function setFov(on)
	LocalPlayer:SetAttribute("FieldOfView", on and 105 or 70)
end

local OldFog = { Start = Lighting.FogStart, End = Lighting.FogEnd }
local SavedFx = {}
local function isFx(v)
	return v:IsA("BloomEffect") or v:IsA("BlurEffect") or v:IsA("SunRaysEffect")
		or v:IsA("DepthOfFieldEffect") or v:IsA("ColorCorrectionEffect")
end

local function setNoFog(on)
	if on then
		Lighting.FogStart, Lighting.FogEnd = 1e9, 1e9
		for _, v in ipairs(Lighting:GetDescendants()) do
			if v:IsA("Atmosphere") then
				if not SavedFx[v] then SavedFx[v] = { Density = v.Density, Haze = v.Haze, Glare = v.Glare } end
				v.Density, v.Haze, v.Glare = 0, 0, 0
			elseif isFx(v) then
				if not SavedFx[v] then SavedFx[v] = { Enabled = v.Enabled } end
				v.Enabled = false
			end
		end
	else
		Lighting.FogStart, Lighting.FogEnd = OldFog.Start, OldFog.End
		for v, props in pairs(SavedFx) do
			if v.Parent then
				for k, val in pairs(props) do v[k] = val end
			end
		end
		table.clear(SavedFx)
	end
end

local function iceBase()
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local look = hrp.CFrame.LookVector
	local fwd = Vector3.new(look.X, 0, look.Z)
	if fwd.Magnitude < 0.01 then fwd = Vector3.new(0, 0, -1) end
	fwd = fwd.Unit
	return fwd, hrp.Position - Vector3.new(0, 3, 0) + fwd * 3
end

local function icePart(parent, size, cf)
	return new("Part", {
		Name = "IcePart", Anchored = true, CanCollide = true, Material = Enum.Material.Ice,
		Color = Color3.fromRGB(160, 209, 255), Size = size, CFrame = cf,
		Transparency = Configs.InvisibleIce and 1 or 0,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
	}, parent)
end

local function spawnSlope(angle)
	local fwd, start = iceBase()
	if not fwd then return end
	local a = math.rad(angle)
	local length, thick = 600, 1
	local dir = fwd * math.cos(a) + Vector3.yAxis * math.sin(a)
	local center = start + dir * (length / 2)
	local cf = CFrame.lookAt(center, center + dir)
	cf = cf - cf.UpVector * (thick / 2)
	Debris:AddItem(icePart(workspace, Vector3.new(12, thick, length), cf), 60)
end

local function spawnRamp() spawnSlope(Configs.IceRampAngle) end
local function spawnStairs() spawnSlope(Configs.IceStairAngle) end

local function placeIce()
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local ice = new("Part", {
		Name = "IcePlatform", Transparency = Configs.InvisibleIce and 1 or 0, Anchored = true, CanCollide = true, Material = Enum.Material.Ice,
		Color = Color3.fromRGB(160, 209, 255), Size = Vector3.new(20, 1, 20),
		CFrame = hrp.CFrame * CFrame.new(0, -3.5, 0),
	}, workspace)
	Debris:AddItem(ice, 8)
end

local Extras = (function()
	local UserInputService, player = Ui, LocalPlayer
	local options = { FlySpeed = Configs.FlySpeed }
	local state = { fly = false, noclip = false, bright = false, voidMobs = false, mobAi = false, nofall = false }

	pcall(function() workspace.FallenPartsDestroyHeight = -50000 end)

	local function getRoot()
		local character = player.Character
		return character and character:FindFirstChild("HumanoidRootPart")
	end

	local function getHumanoid()
		local character = player.Character
		return character and character:FindFirstChildOfClass("Humanoid")
	end

	local flyVelocity = Instance.new("BodyVelocity")
	flyVelocity.P = 20000

	local function stopFly()
		flyVelocity.Parent = nil
	end

	local function updateFly()
		local root, humanoid = getRoot(), getHumanoid()
		if not root or not humanoid then
			return
		end
		flyVelocity.MaxForce = Vector3.new(1e10, 1e10, 1e9)
		flyVelocity.Parent = root

		local velocity = Vector3.zero
		if humanoid.MoveDirection.Magnitude > 0 then
			local camera = workspace.CurrentCamera.CFrame
			local direction = Vector3.zero
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction += camera.LookVector.Unit end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction -= camera.LookVector.Unit end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction += camera.RightVector.Unit end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction -= camera.RightVector.Unit end
			if direction.Magnitude > 0 then
				velocity = direction.Unit * options.FlySpeed
			end
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then velocity += Vector3.new(0, 500, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then velocity += Vector3.new(0, -100, 0) end
		flyVelocity.Velocity = velocity

		for _, object in player.Character:GetDescendants() do
			if object:IsA("BodyVelocity") and object ~= flyVelocity then
				object.MaxForce = Vector3.new(1e10, 1e10, 1e9)
				object.Velocity = flyVelocity.Velocity
			end
		end
	end

	local function updateNoclip()
		local character = player.Character
		if not character then
			return
		end
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide = false
			end
		end
	end

	local original = {
		Ambient = Lighting.Ambient,
		Brightness = Lighting.Brightness,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		ExposureCompensation = Lighting.ExposureCompensation,
		GlobalShadows = Lighting.GlobalShadows,
	}

	local function setBright(on)
		local area = Lighting:FindFirstChild("AreaBrightness")
		local depth = Lighting:FindFirstChild("DepthColor")
		if on then
			if area then area.Value = 2.5 end
			if depth then
				depth.Brightness = 0.2
				depth.Contrast = 0
				depth.Saturation = 0.4
				depth.TintColor = Color3.fromRGB(255, 255, 255)
			end
			pcall(function() Lighting.ShadowColor = Color3.fromRGB(255, 255, 255) end)
			Lighting.ExposureCompensation = 0
			Lighting.GlobalShadows = false
		else
			if area then area.Value = original.Brightness end
			for property, value in original do
				Lighting[property] = value
			end
			if depth then
				depth.Brightness = 0.1
				depth.Contrast = 0.2
				depth.Saturation = 0
			end
		end
	end

	local function boostFps()
		for _, object in game:GetDescendants() do
			pcall(function()
				if object:IsA("Part") then
					object.Material = Enum.Material.SmoothPlastic
				elseif object:IsA("ParticleEmitter") or object:IsA("BloomEffect") then
					object.Enabled = false
				elseif object:IsA("Decal") then
					object.Texture = ""
				end
			end)
		end
		local white = Color3.fromRGB(255, 255, 255)
		local values = {
			GlobalShadows = false, FogColor = white, FogEnd = math.huge, FogStart = math.huge,
			Ambient = white, Brightness = 5, ColorShift_Bottom = white, ColorShift_Top = white,
			OutdoorAmbient = white, Outlines = true,
		}
		for property, value in values do
			pcall(function() Lighting[property] = value end)
		end
	end

	local function voidMobsStep()
		local myRoot = getRoot()
		local live = workspace:FindFirstChild("Live")
		if not myRoot or not live then
			return
		end
		for _, mob in live:GetChildren() do
			local root = mob:FindFirstChild("HumanoidRootPart")
			if root and mob.PrimaryPart
				and not Players:GetPlayerFromCharacter(mob)
				and (myRoot.Position - root.Position).Magnitude < 500
				and not mob:GetAttribute("Teleported")
				and not mob.Name:match("avatar")
				and not mob.Name:match("enmity")
			then
				local position = mob.PrimaryPart.Position
				local target = CFrame.new(Vector3.new(position.X, -20000, position.Z))
				for _, part in mob:GetDescendants() do
					if part:IsA("BasePart") then
						part.CFrame = target
					end
				end
				mob:SetAttribute("Teleported", true)
				task.delay(3, function()
					mob:SetAttribute("Teleported", false)
				end)
			end
		end
	end

	task.spawn(function()
		while task.wait(0.2) and alive() do
			if state.voidMobs then voidMobsStep() end
		end
	end)

	local breaking = false
	local function breakMobAi()
		local root = getRoot()
		if not root or breaking then
			return
		end
		breaking = true
		local velocity = root.Velocity
		root.Velocity = Vector3.new(0, -1000, 0)
		RunService.RenderStepped:Wait()
		root.Velocity = velocity
		breaking = false
	end

	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local fallRemote, fallHome
	local lastFallSound = 0

	local function updateNoFall()
		local root, humanoid = getRoot(), getHumanoid()
		if not root or not humanoid then
			return
		end
		if not fallRemote then
			fallHome = ReplicatedStorage:FindFirstChild("Requests")
			fallRemote = fallHome and fallHome:FindFirstChild("ClientEffectDirect")
		end
		if root:FindFirstChild("CLIENT_SOUND_379398649") then
			if tick() - lastFallSound > 0.5 then
				lastFallSound = tick()
			end
		elseif humanoid:GetState() == Enum.HumanoidStateType.Freefall and tick() - lastFallSound >= 0.75 then
			local storage = ReplicatedStorage:FindFirstChild("TempStorage")
			if fallRemote and storage then
				fallRemote.Parent = storage
			end
		end
	end

	local function stopNoFall()
		if fallRemote and fallRemote.Parent ~= fallHome then
			fallRemote.Parent = fallHome
		end
	end

	track(RunService.Stepped, function()
		if state.noclip then updateNoclip() end
	end)
	track(RunService.Heartbeat, function()
		if state.fly then updateFly() end
		if state.nofall then updateNoFall() end
		if state.mobAi then task.spawn(breakMobAi) end
	end)

	local function set(key, on)
		if state[key] == on then return end
		state[key] = on
		if key == "fly" and not on then stopFly() end
		if key == "nofall" and not on then stopNoFall() end
		if key == "bright" then setBright(on) end
	end

	return {
		set = set, options = options, boostFps = boostFps,
		stop = function() for key in pairs(state) do pcall(set, key, false) end end,
	}
end)()

local tEsp = createToggle("Visual", "ESP", {
	onToggle = function(on) Configs.AutoEsp = on; ESP.setEnabled(on) end,
})

local tMob = createToggle("Visual", "MobESP", {
	number = true, numberHint = "Distance", numberText = tostring(Configs.MobEspDistance),
	onToggle = function(on) Configs.AutoEspMob = on; MobESP.setEnabled(on) end,
	onNumber = function(text)
		local n = tonumber(text)
		if n and n > 0 then
			Configs.MobEspDistance = n
			MobESP.refreshDistance()
			Save()
		end
		return Configs.MobEspDistance
	end,
})

local function nameModeLabel()
	return Configs.NameMode == "Username" and "Username" or Configs.NameMode == "Display" and "Display" or "Both"
end
local NEXT_MODE = { Both = "Display", Display = "Username", Username = "Both" }
local nameButton
nameButton = createButton("Visual", "ESP Name", function()
	Configs.NameMode = NEXT_MODE[Configs.NameMode] or "Both"
	nameButton.Text = nameModeLabel()
	Save()
end)
nameButton.Text = nameModeLabel()

local tChest = createToggle("Visual", "Chest ESP", {
	onToggle = function(on) Configs.AutoChestEsp = on; ChestESP.setEnabled(on) end,
})

local tObelisk = createToggle("Visual", "Obelisk ESP", {
onToggle = function(on) Configs.AutoObeliskEsp = on; ObeliskESP.setEnabled(on) end,
})

local tFov = createToggle("Others", "BestFov", {
	key = false,
	onToggle = function(on) Configs.AutoFov = on; setFov(on) end,
})

createButton("Others", "Blacklist", function() Blacklist.open() end)

local tIce = createToggle("Fun", "Ice", {
	onToggle = function(on) Configs.AutoIce = on end,
	onKey = function() if Configs.AutoIce then placeIce() end end,
})

local tInvisIce = createToggle("Fun", "Invisible Ice", {
	key = false,
	onToggle = function(on) Configs.InvisibleIce = on end,
})

local function angleHandler(field)
	return function(text)
		local n = tonumber(text)
		if n then
			if n == 0 then n = 1 end
			Configs[field] = math.clamp(n, -85, 85)
			Save()
		end
		return Configs[field]
	end
end

createToggle("Fun", "Ice Ramp", {
	action = true, number = true, negative = true, numberHint = "Degrees", numberText = tostring(Configs.IceRampAngle),
	onKey = spawnRamp, onNumber = angleHandler("IceRampAngle"),
})

createToggle("Fun", "Ice Stairs", {
	action = true, number = true, negative = true, numberHint = "Degrees", numberText = tostring(Configs.IceStairAngle),
	onKey = spawnStairs, onNumber = angleHandler("IceStairAngle"),
})

createToggle("Fun", "Fly", { onToggle = function(on) Configs.Fly = on; Extras.set("fly", on) end })
local setFlySpeed = createSlider("Fun", "Fly Speed", 0, 300, Configs.FlySpeed, function(v)
	Configs.FlySpeed, Extras.options.FlySpeed = v, v
end)
createToggle("Fun", "Noclip", { onToggle = function(on) Configs.Noclip = on; Extras.set("noclip", on) end })
local tFall = createToggle("Fun", "No Fall Dmg", {
	onToggle = function(on) Configs.NoFall = on; Extras.set("nofall", on) end,
})
local tAi = createToggle("Fun", "Mob Ai Breaker", {
	onToggle = function(on) Configs.MobAiBreaker = on; Extras.set("mobAi", on) end,
})
local tVoid = createToggle("Fun", "Free Void Mobs", {
	onToggle = function(on) Configs.VoidMobs = on; Extras.set("voidMobs", on) end,
})
local tBright = createToggle("Graphics", "Full Bright", {
	onToggle = function(on) Configs.FullBright = on; Extras.set("bright", on) end,
})
createButton("Graphics", "Boost FPS", Extras.boostFps).Text = "Boost"

local tFog = createToggle("Graphics", "No fog", {
	key = false,
	onToggle = function(on) Configs.AutoNoFog = on; setNoFog(on) end,
})

local tOpt = createToggle("Graphics", "Auto Otimize Game", {
	key = false,
	onToggle = function(on) Configs.AutoOtimizeGame = on; if on then Optimizer.setEnabled() end end,
})

local function destroyNamed(parent, name)
	if not parent then return end
	for _, c in ipairs(parent:GetChildren()) do
		if c.Name == name then c:Destroy() end
	end
end

createButton("Destroy Models", "Destroy Bell DeepGate", function()
	destroyNamed(workspace, "DeepGate")
end)
createButton("Destroy Models", "Destroy Life Fields", function()
	destroyNamed(workspace, "LifeField")
end)
createButton("Destroy Models", "Destroy Brute Fields", function()
	local found = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == "BruteField" then found[#found + 1] = d end
	end
	if getnilinstances then
		local ok, nils = pcall(getnilinstances)
		if ok and nils then
			for _, d in ipairs(nils) do
				if d.Name == "BruteField" then found[#found + 1] = d end
			end
		end
	end
	for _, d in ipairs(found) do
		pcall(function() d:Destroy() end)
	end
end)
local PROTECTED_NAMES = { Pillar = true, Obelisk = true, TrueAvatarBossRoom = true }
local VFX_CLASSES = {
	ParticleEmitter = true, Decal = true, Texture = true, Beam = true, Trail = true, Fire = true,
	Smoke = true, Sparkles = true, Highlight = true, PointLight = true, SpotLight = true,
	SurfaceLight = true, SurfaceAppearance = true,
}

local function destroyList(found)
	local keep, holds = {}, {}
	local function mark(d)
		keep[d] = true
		local a = d.Parent
		while a and a ~= workspace and not holds[a] do
			holds[a] = true
			a = a.Parent
		end
	end
	for _, d in ipairs(workspace:GetDescendants()) do
		if PROTECTED_NAMES[d.Name] or VFX_CLASSES[d.ClassName] or d:IsA("Terrain") or d:IsA("Camera") then
			mark(d)
		elseif d.Name:lower():find("arena", 1, true) then
			mark(d)
		elseif d:IsA("Model") and (d:FindFirstChildOfClass("Humanoid") or ChestESP.isChest(d)) then
			mark(d)
		end
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then mark(pl.Character) end
	end
	if workspace.CurrentCamera then mark(workspace.CurrentCamera) end

	local function inKept(d)
		local a = d
		while a and a ~= workspace do
			if keep[a] then return true end
			a = a.Parent
		end
		return false
	end

	local function remove(d)
		if inKept(d) then return end
		if holds[d] then
			for _, c in ipairs(d:GetChildren()) do remove(c) end
		else
			pcall(function() d:Destroy() end)
		end
	end

	for _, d in ipairs(found) do remove(d) end
end

local function destroyByName(name, extraRoot)
	if not name or name == "" then return end
	local char = LocalPlayer.Character
	local found = {}
	local function scan(root)
		for _, d in ipairs(root:GetDescendants()) do
			if d.Name == name and not (char and d:IsDescendantOf(char)) then found[#found + 1] = d end
		end
	end
	scan(workspace)
	if extraRoot then
		for _, d in ipairs(game:GetDescendants()) do
			if d.Name == extraRoot and not d:IsDescendantOf(workspace) then scan(d) end
		end
	end
	destroyList(found)
end

local LAYER2_NAMES = {
	HugeDoor = true, Baseplate = true, SuperWall = true,
	SECONDWIND = true, BreakIt = true,
}

local applyFogLock = (function()
	local FOG = 9000
	local locked = false

	local function clearFog()
		if not Configs.FogLock then return end
		if Lighting.FogStart < FOG then Lighting.FogStart = FOG end
		if Lighting.FogEnd < FOG then Lighting.FogEnd = FOG end
	end

	local function clearAtmosphere(v)
		if not v:IsA("Atmosphere") then return end
		local function clear()
			if not Configs.FogLock then return end
			for _, property in ipairs({ "Density", "Haze", "Glare" }) do
				if v[property] ~= 0 then v[property] = 0 end
			end
		end
		clear()
		for _, property in ipairs({ "Density", "Haze", "Glare" }) do
			track(v:GetPropertyChangedSignal(property), clear)
		end
	end

	return function()
		if not Configs.FogLock then return end
		clearFog()
		if locked then return end
		locked = true
		track(Lighting:GetPropertyChangedSignal("FogStart"), clearFog)
		track(Lighting:GetPropertyChangedSignal("FogEnd"), clearFog)
		track(Lighting.DescendantAdded, clearAtmosphere)
		for _, v in ipairs(Lighting:GetDescendants()) do clearAtmosphere(v) end
	end
end)()
applyFogLock()

createButton("Destroy Models", "Layer 2 Floor 1", function()
Configs.FogLock = true
Save()
applyFogLock()
	local char = LocalPlayer.Character
	local found = {}
	local function scan(root)
		for _, d in ipairs(root:GetDescendants()) do
			local n = d.Name
			if (LAYER2_NAMES[n] or (n == "GateBlock" and d.Parent and d.Parent.Name == "WINDGATE_CAVE"))
				and not (char and d:IsDescendantOf(char)) and not d:FindFirstAncestor("TheDoor") then
				found[#found + 1] = d
			end
		end
	end
	scan(workspace)
	for _, d in ipairs(game:GetDescendants()) do
		if d.Name == "Layer2Floor1" and not d:IsDescendantOf(workspace) then scan(d) end
	end
	destroyList(found)
end)

local FLOOR2_POS = Vector3.new(1328.2, 1299.583, 5726.272)

local function topModel(d)
	local m = d
	while m.Parent and m.Parent:IsA("Model") do m = m.Parent end
	return m
end

local tTerrain = createToggle("Destroy Models", "Floor 2: Terrain", {
	key = false,
	onToggle = function(on) Configs.DeleteTerrain = on end,
})

createButton("Destroy Models", "Layer 2 Floor 2", function()
	destroyList(workspace:GetChildren())
	if Configs.DeleteTerrain then
		pcall(function() workspace.Terrain:Clear() end)
	end
end)

createButton("Destroy Models", "Destroy All Parts", function()
	local char = LocalPlayer.Character
	local found = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.ClassName == "Part" and not (char and d:IsDescendantOf(char)) then
			found[#found + 1] = d
		end
	end
	destroyList(found)
end)

local customName = ""
createToggle("Destroy Models", "Destroy By Name", {
	key = false, action = true, actionText = "Destroy", number = true, freeText = true, numberHint = "Item name",
	onNumber = function(text) customName = text; return text end,
	onKey = function() destroyByName(customName) end,
})

createButton("Destroy Models", "Destroy YunShul Doors", function()
	destroyNamed(workspace:FindFirstChild("Mechanisms"), "ResonanceDoor")
end)

local hubCard, _, hubRow = makeCard("Hub Key", false)
keyChip(hubRow, { Size = UDim2.fromScale(1, 1) },
	function() return Configs.HubKey end,
	function(key)
		if key == "" then return end
		clearOthers("Hub Key", key)
		Configs.HubKey = key
	end, true)
addItem("Settings", hubCard)

createToggle("Settings", "Auto Execute", {
	key = false,
	onToggle = function(on) Configs.AutoExecute = on end,
}).setActive(Configs.AutoExecute)

local resetSize = createButton("Settings", "Window Size", function()
	Configs.HubW, Configs.HubH = DEF_W, DEF_H
	tween(Frame, { Size = UDim2.fromOffset(DEF_W, DEF_H) }, 0.3)
	layoutGrid()
	Save()
end)
resetSize.Text = "Reset"

do
	Configs.Slot = math.clamp(math.floor(Configs.Slot), 1, 3)
	local cards = {}

	local function paintSlots()
		for i, c in ipairs(cards) do
			local on = i == Configs.Slot
			c.button.Text = on and "Active" or "Use"
			c.stroke.Color, c.stroke.Thickness = on and ACCENT or EDGE, on and 2.5 or 1.5
		end
	end

	local function useSlot(i)
		if i == Configs.Slot then return end
		Configs.Slots[tostring(Configs.Slot)] = takeSnapshot()
		local saved = Configs.Slots[tostring(i)] or SLOT_DEFAULT
		local function read(field)
			local v = saved[field]
			if typeof(v) ~= typeof(SLOT_DEFAULT[field]) then v = SLOT_DEFAULT[field] end
			return v
		end
		Configs.Slot = i

		Configs.Keys = {}
		for name, key in pairs(read("Keys")) do Configs.Keys[name] = key end
		for _, paint in pairs(BindPaint) do paint() end

		Configs.MobEspDistance = read("MobEspDistance")
		Configs.IceRampAngle = read("IceRampAngle")
		Configs.IceStairAngle = read("IceStairAngle")
		Configs.NameMode = read("NameMode")
		ToggleList["MobESP"].numberBox.Text = tostring(Configs.MobEspDistance)
		ToggleList["Ice Ramp"].numberBox.Text = tostring(Configs.IceRampAngle)
		ToggleList["Ice Stairs"].numberBox.Text = tostring(Configs.IceStairAngle)
		nameButton.Text = nameModeLabel()
		MobESP.refreshDistance()
		setFlySpeed(read("FlySpeed"))

		for name, field in pairs(SLOT_TOGGLES) do pcall(ToggleList[name].apply, read(field)) end
		paintSlots()
		Save()
	end

	for i = 1, 3 do
		local card, stroke, row = makeCard("Slot " .. i, false)
		local button = actionButton(row, "Use")
		button.MouseButton1Click:Connect(function() useSlot(i) end)
		cards[i] = { button = button, stroke = stroke }
		addItem("Settings", card)
	end
	paintSlots()
end

local function restore(tog, on, apply)
	if not on then return end
	tog.setActive(true)
	pcall(apply)
end
restore(tEsp,   Configs.AutoEsp,         function() ESP.setEnabled(true) end)
restore(tMob,   Configs.AutoEspMob,      function() MobESP.setEnabled(true) end)
restore(tChest, Configs.AutoChestEsp,    function() ChestESP.setEnabled(true) end)
restore(tObelisk, Configs.AutoObeliskEsp, function() ObeliskESP.setEnabled(true) end)
restore(tTerrain, Configs.DeleteTerrain, function() end)
restore(tFov,   Configs.AutoFov,         function() setFov(true) end)
restore(tIce,   Configs.AutoIce,         function() end)
restore(tInvisIce, Configs.InvisibleIce, function() end)
restore(tFog,   Configs.AutoNoFog,       function() setNoFog(true) end)
restore(ToggleList["Fly"], Configs.Fly,  function() Extras.set("fly", true) end)
restore(ToggleList["Noclip"], Configs.Noclip, function() Extras.set("noclip", true) end)
restore(tFall,  Configs.NoFall,          function() Extras.set("nofall", true) end)
restore(tAi,    Configs.MobAiBreaker,    function() Extras.set("mobAi", true) end)
restore(tVoid,  Configs.VoidMobs,        function() Extras.set("voidMobs", true) end)
restore(tBright, Configs.FullBright,     function() Extras.set("bright", true) end)
restore(tOpt,   Configs.AutoOtimizeGame, function() Optimizer.setEnabled() end)

track(Ui.InputBegan, function(input, gp)
	local active = Binding.active
	if active then
		local t = input.UserInputType
		if t == Enum.UserInputType.Keyboard then
			local code = input.KeyCode
			if code == Enum.KeyCode.Unknown or (code.Name == Configs.HubKey and not active.isHub) then return end
			if code == Enum.KeyCode.Escape or code == Enum.KeyCode.Backspace then
				active.finish("")
			else
				active.finish(code.Name)
			end
		elseif t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2
			or t == Enum.UserInputType.Touch then
			active.finish("")
		end
		return
	end

	if gp or os.clock() - Binding.stamp < 0.25 then return end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

	if input.KeyCode.Name == Configs.HubKey then
		toggleHub()
		return
	end
	local name = input.KeyCode.Name
	for toggleName, tog in pairs(ToggleList) do
		if Configs.Keys[toggleName] == name then tog.press() end
	end
end)

task.spawn(function()
	while alive() do
		local cursorGui = PlayerGui:FindFirstChild("CursorGui")
		if cursorGui then
			cursorGui.DisplayOrder = 2147483647
			cursorGui.IgnoreGuiInset = true
			cursorGui.ResetOnSpawn = false
		end
		local topbar = PlayerGui:FindFirstChild("TopbarGui")
		local container = topbar and topbar:FindFirstChild("Container")
		local infoFrame = container and container:FindFirstChild("InfoFrame")
		local characterInfo = infoFrame and infoFrame:FindFirstChild("CharacterInfo")
		if characterInfo then
			characterInfo.Visible = false
			break
		end
		task.wait(1)
	end
end)

Env.DeepHubStop = function()
	Env.DeepHubGen = nil
	for _, c in ipairs(Tracked) do pcall(function() c:Disconnect() end) end
	pcall(Extras.stop)
	pcall(function() ESP.setEnabled(false) end)
	pcall(function() MobESP.setEnabled(false) end)
	pcall(function() ChestESP.setEnabled(false) end)
	for _, n in ipairs({ "DeepHub", "DeepHubBlacklist" }) do
		local g = PlayerGui:FindFirstChild(n)
		if g then g:Destroy() end
	end
end
