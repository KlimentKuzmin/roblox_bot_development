-- Интерфейс игрока: монеты, еда, монстр, уведомления и окно вылупления.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "MonsterUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- На маленьких экранах (телефон) всё немного уменьшаем
local uiScale = Instance.new("UIScale")
uiScale.Parent = gui
local function rescale()
	local cam = workspace.CurrentCamera
	if cam then
		uiScale.Scale = math.clamp(cam.ViewportSize.Y / 800, 0.65, 1.1)
	end
end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

local FONT = Enum.Font.FredokaOne

local function corner(parent: Instance, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 14)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function gradient(parent: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = parent
	return g
end

local function textLabel(parent: Instance, text: string): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextScaled = true
	l.Font = FONT
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(30, 20, 40)
	s.Parent = l
	return l
end

-- Карточка со значком и числом
local function statChip(order: number, icon: string, top: Color3, bottom: Color3)
	local chip = Instance.new("Frame")
	chip.Size = UDim2.fromOffset(230, 54)
	chip.LayoutOrder = order
	chip.BackgroundColor3 = Color3.new(1, 1, 1)
	corner(chip, 27)
	stroke(chip, Color3.fromRGB(255, 255, 255), 3)
	gradient(chip, top, bottom)

	local bubble = Instance.new("Frame")
	bubble.Size = UDim2.fromOffset(62, 62)
	bubble.Position = UDim2.new(0, -8, 0.5, -31)
	bubble.BackgroundColor3 = Color3.new(1, 1, 1)
	bubble.Parent = chip
	corner(bubble, 31)
	stroke(bubble, top:Lerp(Color3.new(0, 0, 0), 0.25), 3)
	local iconLabel = textLabel(bubble, icon)
	iconLabel.Size = UDim2.fromScale(0.75, 0.75)
	iconLabel.Position = UDim2.fromScale(0.125, 0.125)

	local value = textLabel(chip, "0")
	value.Size = UDim2.new(1, -72, 0.7, 0)
	value.Position = UDim2.new(0, 62, 0.15, 0)
	value.TextXAlignment = Enum.TextXAlignment.Left
	return chip, value
end

-- Левая колонка
local column = Instance.new("Frame")
column.BackgroundTransparency = 1
column.Size = UDim2.fromOffset(250, 330)
column.AnchorPoint = Vector2.new(0, 0.5)
column.Position = UDim2.new(0, 24, 0.5, 0)
column.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 16)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = column

local coinsChip, coinsValue = statChip(1, "💰", Color3.fromRGB(255, 210, 60), Color3.fromRGB(255, 150, 20))
coinsChip.Parent = column
local incomeLabel = textLabel(coinsChip, "")
incomeLabel.Size = UDim2.new(0, 120, 0, 20)
incomeLabel.Position = UDim2.new(1, -120, 1, -6)
incomeLabel.TextColor3 = Color3.fromRGB(210, 255, 180)
incomeLabel.TextXAlignment = Enum.TextXAlignment.Right

local sizeChip, sizeValue = statChip(2, "📏", Color3.fromRGB(120, 220, 120), Color3.fromRGB(40, 160, 80))
sizeChip.Parent = column
local foodChip, foodValue = statChip(3, "🥕", Color3.fromRGB(255, 150, 90), Color3.fromRGB(230, 90, 50))
foodChip.Parent = column

-- Кнопка "Домой"
local homeButton = Instance.new("TextButton")
homeButton.Size = UDim2.fromOffset(170, 56)
homeButton.LayoutOrder = 4
homeButton.Text = ""
homeButton.BackgroundColor3 = Color3.new(1, 1, 1)
homeButton.Parent = column
corner(homeButton, 18)
stroke(homeButton, Color3.fromRGB(255, 255, 255), 3)
gradient(homeButton, Color3.fromRGB(110, 190, 255), Color3.fromRGB(50, 120, 230))
local homeText = textLabel(homeButton, "🏠 Домой")
homeText.Size = UDim2.new(1, -16, 0.7, 0)
homeText.Position = UDim2.new(0, 8, 0.15, 0)
homeButton.Activated:Connect(function()
	remotes.GoHome:FireServer()
end)

-- Название монстра сверху
local banner = Instance.new("Frame")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 8)
banner.Size = UDim2.fromOffset(360, 50)
banner.BackgroundColor3 = Color3.new(1, 1, 1)
banner.Parent = gui
corner(banner, 25)
stroke(banner, Color3.fromRGB(255, 255, 255), 3)
gradient(banner, Color3.fromRGB(170, 110, 255), Color3.fromRGB(110, 60, 200))
local bannerText = textLabel(banner, "")
bannerText.Size = UDim2.new(1, -24, 0.72, 0)
bannerText.Position = UDim2.new(0, 12, 0.14, 0)

-- Подпрыгивание числа, когда оно растёт
local function bump(label: TextLabel)
	local s = label:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Parent = label
	s.Scale = 1.25
	TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local last = {}
local function refresh()
	local size = player:GetAttribute("Size") or 0
	local food = player:GetAttribute("Food") or 0
	coinsValue.Text = Config.Short(player:GetAttribute("Coins") or 0)
	incomeLabel.Text = "+" .. Config.Short(player:GetAttribute("Income") or 0) .. "/сек"
	sizeValue.Text = "Размер " .. Config.Short(size)
	foodValue.Text = Config.Short(food) .. " еды"
	bannerText.Text = "🐲 " .. tostring(player:GetAttribute("MonsterName") or "...")
	if last.size and size > last.size then
		bump(sizeValue)
	end
	if last.food and food > last.food then
		bump(foodValue)
	end
	last.size = size
	last.food = food
end
for _, attr in { "MonsterName", "Coins", "Income", "Size", "Food", "SeedLevel" } do
	player:GetAttributeChangedSignal(attr):Connect(refresh)
end
refresh()

-- Уведомления сверху
local toastHolder = Instance.new("Frame")
toastHolder.BackgroundTransparency = 1
toastHolder.AnchorPoint = Vector2.new(0.5, 0)
toastHolder.Size = UDim2.fromOffset(560, 300)
toastHolder.Position = UDim2.new(0.5, 0, 0, 72)
toastHolder.Parent = gui
local list = Instance.new("UIListLayout")
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.Padding = UDim.new(0, 8)
list.Parent = toastHolder

local function toast(text: string, color: Color3?)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(520, 44)
	f.BackgroundColor3 = Color3.fromRGB(35, 25, 60)
	f.BackgroundTransparency = 0.1
	f.Parent = toastHolder
	corner(f, 22)
	local st = stroke(f, color or Color3.fromRGB(255, 255, 255), 2)
	local l = textLabel(f, text)
	l.Size = UDim2.new(1, -30, 0.7, 0)
	l.Position = UDim2.new(0, 15, 0.15, 0)
	l.TextColor3 = color or Color3.new(1, 1, 1)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.6
	sc.Parent = f
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(3.5, function()
		local info = TweenInfo.new(0.4)
		TweenService:Create(f, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(l, info, { TextTransparency = 1 }):Play()
		TweenService:Create(st, info, { Transparency = 1 }):Play()
		task.wait(0.45)
		f:Destroy()
	end)
end

remotes.Notify.OnClientEvent:Connect(toast)

-- Окно вылупления яйца
local overlay = Instance.new("Frame")
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = Color3.new(0, 0, 0)
overlay.BackgroundTransparency = 0.45
overlay.Visible = false
overlay.ZIndex = 10
overlay.Parent = gui

local glow = Instance.new("Frame")
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.Position = UDim2.fromScale(0.5, 0.42)
glow.Size = UDim2.fromOffset(460, 460)
glow.BackgroundColor3 = Color3.new(1, 1, 1)
glow.ZIndex = 11
glow.Parent = overlay
corner(glow, 230)
local glowGradient = Instance.new("UIGradient")
glowGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, 0.35),
	NumberSequenceKeypoint.new(1, 1),
})
glowGradient.Parent = glow

local eggIcon = textLabel(overlay, "🥚")
eggIcon.AnchorPoint = Vector2.new(0.5, 0.5)
eggIcon.Position = UDim2.fromScale(0.5, 0.42)
eggIcon.Size = UDim2.fromOffset(220, 220)
eggIcon.ZIndex = 12

local resultLabel = textLabel(overlay, "")
resultLabel.AnchorPoint = Vector2.new(0.5, 0)
resultLabel.Position = UDim2.new(0.5, 0, 0.42, 120)
resultLabel.Size = UDim2.fromOffset(600, 110)
resultLabel.ZIndex = 12

RunService.RenderStepped:Connect(function(dt)
	if overlay.Visible then
		glowGradient.Rotation = (glowGradient.Rotation + dt * 90) % 360
	end
end)

local hatching = false
remotes.Hatch.OnClientEvent:Connect(function(info)
	if hatching then
		toast("Выпал: " .. info.result)
		return
	end
	hatching = true
	overlay.Visible = true
	eggIcon.Text = "🥚"
	eggIcon.Rotation = 0
	resultLabel.Text = "Вылупляется..."
	resultLabel.TextColor3 = Color3.new(1, 1, 1)
	glow.BackgroundColor3 = Color3.new(1, 1, 1)

	-- Яйцо трясётся всё сильнее
	for i = 1, 12 do
		eggIcon.Rotation = ((i % 2 == 0) and 1 or -1) * (6 + i * 1.5)
		task.wait(0.09)
	end
	eggIcon.Rotation = 0
	eggIcon.Text = "🐣"
	local pop = Instance.new("UIScale")
	pop.Scale = 0.3
	pop.Parent = eggIcon
	TweenService:Create(pop, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local color = Config.GetSpecies(info.speciesId).color
	local mut = Config.GetMutation(info.mutationId)
	local text = info.result .. "\nсила x" .. tostring(info.mult)
	if mut then
		text = "✨ " .. text .. " ✨"
		color = Color3.fromRGB(255, 220, 80)
	end
	if info.kept then
		text ..= "\n(твой монстр сильнее, он остался)"
	end
	glow.BackgroundColor3 = color
	resultLabel.Text = text
	resultLabel.TextColor3 = color

	task.wait(3)
	pop:Destroy()
	overlay.Visible = false
	hatching = false
end)
