-- Собирает модель монстра из простых деталей.
-- Вид монстра влияет на цвет и детали, мутация добавляет эффекты.

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local MonsterBuilder = {}

local function ball(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.Reflectance = 0.04
	p.Parent = model
	return p
end

local function block(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.Parent = model
	return p
end

local function wedgeHorn(model: Model, cf: CFrame, color: Color3)
	local p = Instance.new("WedgePart")
	p.Name = "Horn"
	p.Size = Vector3.new(0.4, 1.2, 0.8)
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.Parent = model
	return p
end

-- Монстр строится "лицом" в сторону -Z, низ на высоте 0
function MonsterBuilder.Build(speciesId: string, mutationId: string?): Model
	local species = Config.GetSpecies(speciesId)
	local model = Instance.new("Model")
	model.Name = "Monster"

	local color = species.color
	local material = Enum.Material.SmoothPlastic
	if mutationId == "Golden" then
		color = Color3.fromRGB(255, 200, 40)
		material = Enum.Material.Foil
	elseif mutationId == "Cosmic" then
		color = Color3.fromRGB(40, 10, 90)
		material = Enum.Material.Neon
	end

	local body = ball(model, "Body", Vector3.new(4, 4, 4), CFrame.new(0, 2.4, 0), color, material)
	if speciesId == "Ghost" then
		body.Transparency = 0.3
	end
	model.PrimaryPart = body

	-- Глаза
	for _, side in { -1, 1 } do
		ball(model, "Eye", Vector3.new(1.2, 1.2, 1.2), CFrame.new(side * 0.8, 3.1, -1.5), Color3.new(1, 1, 1))
		ball(model, "Pupil", Vector3.new(0.6, 0.6, 0.6), CFrame.new(side * 0.8, 3.1, -2.05), Color3.new(0, 0, 0))
	end
	-- Блеск в глазах
	for _, side in { -1, 1 } do
		ball(model, "Pupil", Vector3.new(0.2, 0.2, 0.2), CFrame.new(side * 0.8 - 0.1, 3.22, -2.32), Color3.new(1, 1, 1), Enum.Material.Neon)
	end
	-- Щёчки
	for _, side in { -1, 1 } do
		ball(model, "Eye", Vector3.new(0.7, 0.7, 0.7), CFrame.new(side * 1.35, 2.3, -1.35), Color3.fromRGB(255, 140, 160))
	end
	-- Рот и зубки
	block(model, "Mouth", Vector3.new(1.2, 0.4, 0.3), CFrame.new(0, 2, -1.9), Color3.fromRGB(80, 0, 20))
	for _, side in { -1, 1 } do
		block(model, "Pupil", Vector3.new(0.25, 0.25, 0.1), CFrame.new(side * 0.3, 2.13, -2.07), Color3.new(1, 1, 1))
	end

	-- Ножки
	for _, side in { -1, 1 } do
		ball(model, "Foot", Vector3.new(1.4, 0.8, 1.6), CFrame.new(side * 1.1, 0.4, -0.3), color, material)
	end

	-- Детали по виду
	if speciesId == "Fluffy" then
		for _, side in { -1, 1 } do
			ball(model, "Ear", Vector3.new(1, 1.4, 1), CFrame.new(side * 1.2, 4.3, 0), color, material)
		end
	elseif speciesId == "Rocky" or speciesId == "Dragon" then
		for _, side in { -1, 1 } do
			wedgeHorn(model, CFrame.new(side * 0.9, 4.6, 0), Color3.fromRGB(250, 240, 220))
		end
	end
	if speciesId == "Dragon" or speciesId == "Cosmo" then
		for _, side in { -1, 1 } do
			block(model, "Wing", Vector3.new(0.2, 2, 3), CFrame.new(side * 2.3, 3, 0.8) * CFrame.Angles(0, 0, math.rad(side * -25)), color, material)
		end
		block(model, "Tail", Vector3.new(0.6, 0.6, 2.5), CFrame.new(0, 1.2, 2.6) * CFrame.Angles(math.rad(-20), 0, 0), color, material)
	end
	if speciesId == "Cosmo" then
		ball(model, "Antenna", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 5.2, 0), Color3.fromRGB(255, 255, 120), Enum.Material.Neon)
	end

	-- Эффекты мутаций
	if mutationId == "Fire" then
		local fire = Instance.new("Fire")
		fire.Size = 6
		fire.Heat = 8
		fire.Parent = body
	elseif mutationId == "Golden" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 230, 100)
		sparkles.Parent = body
	elseif mutationId == "Rainbow" then
		body:SetAttribute("Rainbow", true)
		local sparkles = Instance.new("Sparkles")
		sparkles.Parent = body
	elseif mutationId == "Cosmic" then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(170, 120, 255)
		light.Range = 20
		light.Brightness = 3
		light.Parent = body
		local stars = Instance.new("ParticleEmitter")
		stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		stars.Color = ColorSequence.new(Color3.fromRGB(200, 170, 255), Color3.fromRGB(120, 220, 255))
		stars.Rate = 25
		stars.Lifetime = NumberRange.new(1, 2)
		stars.Speed = NumberRange.new(2, 5)
		stars.SpreadAngle = Vector2.new(180, 180)
		stars.Parent = body
	end

	model.WorldPivot = CFrame.new() -- точка опоры у ног
	model:SetAttribute("IsMonster", true)
	return model
end

return MonsterBuilder
