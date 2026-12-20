-- Красота в мире: монстры покачиваются, яйца крутятся,
-- над грядками всплывают цифры "+1 🥕".
-- Всё это только на экране игрока, сервер не нагружается.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Всплывающая надпись в мире
local function popText(position: Vector3, text: string, color: Color3?)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Position = position
	anchor.Parent = workspace

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 50)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Parent = bb
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = label

	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(anchor, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = position + Vector3.new(0, 5, 0) }):Play()
	task.delay(0.7, function()
		TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	task.delay(1.3, function()
		anchor:Destroy()
	end)
end

-- Вспышка звёздочек (когда монстр ест)
local function burst(position: Vector3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = position
	anchor.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(150, 255, 150))
	pe.Size = NumberSequence.new(1.5, 0)
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Speed = NumberRange.new(15, 25)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = 0
	pe.Parent = anchor
	pe:Emit(60)
	task.delay(2, function()
		anchor:Destroy()
	end)
end

remotes.Pop.OnClientEvent:Connect(function(position: Vector3, text: string, color: Color3?)
	if text == "BURST" then
		burst(position)
	else
		popText(position, text, color)
	end
end)

-- Анимации каждый кадр
local eggs = {}
local function trackEgg(inst: Instance)
	if inst:IsA("BasePart") and inst:GetAttribute("SpinningEgg") then
		eggs[inst] = inst.CFrame
	end
end
for _, d in workspace:GetDescendants() do
	trackEgg(d)
end
workspace.DescendantAdded:Connect(trackEgg)

RunService.RenderStepped:Connect(function()
	local t = os.clock()

	for egg, base in eggs do
		if egg.Parent then
			egg.CFrame = base * CFrame.new(0, math.sin(t * 2) * 0.5, 0) * CFrame.Angles(0, t * 1.2, math.sin(t * 3) * 0.08)
		else
			eggs[egg] = nil
		end
	end

	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	for _, plot in map:GetChildren() do
		if not plot:IsA("Model") then
			continue
		end
		for _, m in plot:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("IsMonster") then
				local base = m:GetAttribute("BaseCFrame")
				local scale = m:GetAttribute("Scale") or 1
				if typeof(base) == "CFrame" then
					local phase = (base.Position.X + base.Position.Z) * 0.05
					local hop = math.abs(math.sin(t * 2.2 + phase)) * 0.35 * scale
					local sway = math.sin(t * 1.1 + phase) * 0.12
					m:PivotTo(base * CFrame.new(0, hop, 0) * CFrame.Angles(0, sway, 0))
				end
			end
		end
	end
end)
