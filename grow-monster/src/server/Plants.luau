-- Модели растений на грядках. Каждое семя выглядит по-своему.
-- stage: 0 = росток, 1 = подрастает, 2 = почти готово, 3 = созрело

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Plants = {}

local LEAF = Color3.fromRGB(80, 175, 60)
local UNRIPE = Color3.fromRGB(150, 200, 90)

local function p(model: Model, shape: Enum.PartType?, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

local function leaves(model: Model, y: number, count: number, len: number)
	for k = 1, count do
		local a = (k / count) * math.pi * 2
		p(model, nil, Vector3.new(0.3, len, 0.7),
			CFrame.new(0, y, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, len / 2 - 0.1, 0.3) * CFrame.Angles(math.rad(25), 0, 0),
			LEAF, Enum.Material.Grass)
	end
end

local function sprout(model: Model)
	p(model, nil, Vector3.new(0.2, 1, 0.2), CFrame.new(0, 0.5, 0), LEAF)
	for _, s in { -1, 1 } do
		p(model, Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), CFrame.new(s * 0.3, 1, 0), LEAF, Enum.Material.Grass)
	end
end

local builders = {}

-- 1. Морковка: оранжевый корень торчит из земли, сверху листья
builders[1] = function(model: Model, ripe: boolean, color: Color3)
	p(model, Enum.PartType.Cylinder, Vector3.new(1.4, 1.1, 1.1), CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), ripe and color or UNRIPE)
	p(model, Enum.PartType.Ball, Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1.2, 0), ripe and color or UNRIPE)
	leaves(model, 1.5, 4, 1.8)
end

-- 2. Яблоко: маленькое деревце с яблоками
builders[2] = function(model: Model, ripe: boolean, color: Color3)
	p(model, Enum.PartType.Cylinder, Vector3.new(2.4, 0.5, 0.5), CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 80, 45), Enum.Material.Wood)
	p(model, Enum.PartType.Ball, Vector3.new(2.8, 2.8, 2.8), CFrame.new(0, 3, 0), LEAF, Enum.Material.Grass)
	for k = 1, 4 do
		local a = k * math.pi / 2 + 0.4
		p(model, Enum.PartType.Ball, Vector3.new(0.7, 0.7, 0.7), CFrame.new(math.cos(a) * 1.2, 2.6 + (k % 2) * 0.6, math.sin(a) * 1.2), ripe and color or UNRIPE)
	end
end

-- 3. Арбуз: большой полосатый шар на листьях
builders[3] = function(model: Model, ripe: boolean, color: Color3)
	leaves(model, 0.1, 5, 1.4)
	p(model, Enum.PartType.Ball, Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, 1.2, 0), ripe and color or UNRIPE)
	for k = -1, 1 do
		local x = k * 0.7
		local d = 2 * math.sqrt(1.2 ^ 2 - x ^ 2) + 0.08
		p(model, Enum.PartType.Cylinder, Vector3.new(0.25, d, d), CFrame.new(x, 1.2, 0), ripe and Color3.fromRGB(20, 100, 40) or LEAF)
	end
end

-- 4. Драконий фрукт: кактус с розовым колючим плодом
builders[4] = function(model: Model, ripe: boolean, color: Color3)
	p(model, Enum.PartType.Cylinder, Vector3.new(2, 0.8, 0.8), CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 150, 80), Enum.Material.Grass)
	local fruit = p(model, Enum.PartType.Ball, Vector3.new(1.8, 1.8, 1.8), CFrame.new(0, 2.6, 0), ripe and color or UNRIPE)
	for k = 1, 6 do
		local a = k * math.pi / 3
		p(model, nil, Vector3.new(0.2, 0.8, 0.5), fruit.CFrame * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.3, 0.8) * CFrame.Angles(math.rad(40), 0, 0), Color3.fromRGB(90, 200, 90))
	end
end

-- 5. Звёздная ягода: кустик со светящимися ягодами
builders[5] = function(model: Model, ripe: boolean, color: Color3)
	p(model, Enum.PartType.Ball, Vector3.new(2.6, 2.6, 2.6), CFrame.new(0, 1.3, 0), Color3.fromRGB(40, 110, 90), Enum.Material.Grass)
	for k = 1, 6 do
		local a = k * math.pi / 3
		p(model, Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), CFrame.new(math.cos(a) * 1.15, 1.4 + (k % 2) * 0.6, math.sin(a) * 1.15),
			ripe and color or UNRIPE, ripe and Enum.Material.Neon or Enum.Material.SmoothPlastic)
	end
end

-- Строит 3 растения в ряд на грядке
function Plants.Fill(folder: Folder, bedCFrame: CFrame, seedLevel: number, stage: number)
	folder:ClearAllChildren()
	local seed = Config.GetSeed(seedLevel)
	local build = builders[math.clamp(seedLevel, 1, #builders)]
	local ripe = stage >= 3
	local scale = ({ 0.6, 0.55, 0.8, 1 })[stage + 1] or 1

	for k = -1, 1 do
		local model = Instance.new("Model")
		model.Name = "Plant"
		if stage == 0 then
			sprout(model)
		else
			build(model, ripe, seed.color)
		end
		model.WorldPivot = CFrame.new() -- точка опоры у земли
		model:ScaleTo(scale)
		model:PivotTo(bedCFrame * CFrame.new(k * 3.2, 0.3, 0) * CFrame.Angles(0, k * 0.8, 0))
		if ripe then
			local first = model:FindFirstChildWhichIsA("BasePart")
			if first and k == 0 then
				local sparkles = Instance.new("ParticleEmitter")
				sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 255, 180))
				sparkles.Size = NumberSequence.new(0.4, 0)
				sparkles.Rate = 4
				sparkles.Lifetime = NumberRange.new(0.8, 1.4)
				sparkles.Speed = NumberRange.new(1, 2)
				sparkles.SpreadAngle = Vector2.new(180, 180)
				sparkles.Parent = first
			end
		end
		model.Parent = folder
	end
end

return Plants
