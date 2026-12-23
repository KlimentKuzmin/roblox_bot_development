-- Строит карту: землю, освещение, центр с магазином и участки игроков.
-- Всё создаётся кодом, поэтому игра работает даже в пустом месте.
-- Ребёнок может потом заменить детали на свои модели.

local Lighting = game:GetService("Lighting")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local World = {}

World.PlotCount = 6
World.PlotRadius = 130

local rng = Random.new(2026) -- одинаковая карта при каждом запуске

local function part(props)
	local p = Instance.new(props.ClassName or "Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "Parent" and k ~= "ClassName" then
			(p :: any)[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end
World.Part = part

-- Надпись над предметом. width/height в "studs", поэтому вдали она становится меньше
local function billboard(adornee: BasePart, text: string, offsetY: number, color: Color3?, width: number?, height: number?)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(width or 8, height or 2)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 120
	bb.Adornee = adornee
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Parent = bb
	bb.Parent = adornee
	return bb
end
World.Billboard = billboard

local function prompt(parentPart: BasePart, action: string, object: string, distance: number?)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.HoldDuration = 0
	pp.MaxActivationDistance = distance or 12
	pp.RequiresLineOfSight = false
	pp.Parent = parentPart
	return pp
end
World.Prompt = prompt

-- Освещение и небо --------------------------------------------------

function World.SetupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.5
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 160)
	Lighting.GlobalShadows = true

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(200, 225, 255)
	atmosphere.Decay = Color3.fromRGB(120, 160, 220)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.18
	cc.Contrast = 0.08
	cc.Brightness = 0.02
	cc.TintColor = Color3.fromRGB(255, 250, 240)
	cc.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.6
	rays.Parent = Lighting

	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.6
	clouds.Parent = workspace.Terrain
end

-- Декорации ----------------------------------------------------------

local LEAF_COLORS = {
	Color3.fromRGB(70, 160, 60),
	Color3.fromRGB(90, 180, 70),
	Color3.fromRGB(60, 140, 80),
	Color3.fromRGB(255, 170, 200), -- сакура
}

function World.Tree(parent: Instance, pos: Vector3, scale: number?)
	local s = scale or 1
	local m = Instance.new("Model")
	m.Name = "Tree"
	local h = rng:NextNumber(8, 12) * s
	part({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, 1.6 * s, 1.6 * s),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
		Parent = m,
	})
	local leaf = LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)]
	for i = 1, 4 do
		local r = rng:NextNumber(5, 7.5) * s
		local offset = Vector3.new(rng:NextNumber(-2.5, 2.5) * s, h + rng:NextNumber(-1, 2.5) * s, rng:NextNumber(-2.5, 2.5) * s)
		if i == 1 then
			offset = Vector3.new(0, h + 1.5 * s, 0)
		end
		part({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(r, r, r),
			Position = pos + offset,
			Color = leaf:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.12)),
			Material = Enum.Material.Grass,
			CastShadow = true,
			Parent = m,
		})
	end
	m.Parent = parent
	return m
end

local FLOWER_COLORS = {
	Color3.fromRGB(255, 90, 120),
	Color3.fromRGB(255, 220, 60),
	Color3.fromRGB(170, 120, 255),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 150, 60),
}

function World.Flower(parent: Instance, pos: Vector3)
	local stemH = rng:NextNumber(0.8, 1.6)
	part({
		Name = "Stem",
		Size = Vector3.new(0.15, stemH, 0.15),
		Position = pos + Vector3.new(0, stemH / 2, 0),
		Color = Color3.fromRGB(60, 150, 50),
		CanCollide = false,
		CastShadow = false,
		Parent = parent,
	})
	part({
		Name = "Petals",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.6, 0.6, 0.6),
		Position = pos + Vector3.new(0, stemH + 0.1, 0),
		Color = FLOWER_COLORS[rng:NextInteger(1, #FLOWER_COLORS)],
		CanCollide = false,
		CastShadow = false,
		Parent = parent,
	})
end

function World.Rock(parent: Instance, pos: Vector3)
	local s = rng:NextNumber(1.5, 4)
	part({
		Name = "Rock",
		Size = Vector3.new(s * 1.3, s * 0.8, s),
		CFrame = CFrame.new(pos + Vector3.new(0, s * 0.25, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
		Color = Color3.fromRGB(130, 130, 135),
		Material = Enum.Material.Rock,
		Parent = parent,
	})
end

-- Земля и центр -------------------------------------------------------

function World.BuildGround()
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace

	local terrain = workspace.Terrain
	terrain:FillBlock(CFrame.new(0, -4, 0), Vector3.new(1000, 8, 1000), Enum.Material.Grass)
	terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(105, 175, 75))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(90, 160, 70))

	-- Пруды между участками
	for i = 1, World.PlotCount do
		local a = (i - 0.5) / World.PlotCount * math.pi * 2
		local p = Vector3.new(math.cos(a) * 250, -2, math.sin(a) * 250)
		terrain:FillCylinder(CFrame.new(p), 4, rng:NextNumber(14, 22), Enum.Material.Water)
		terrain:FillCylinder(CFrame.new(p + Vector3.new(0, -2.5, 0)), 1, 26, Enum.Material.Sand)
	end

	local deco = Instance.new("Folder")
	deco.Name = "Decorations"
	deco.Parent = map

	-- Площадь
	part({
		Name = "Plaza",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 76, 76),
		CFrame = CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(225, 210, 180),
		Material = Enum.Material.Cobblestone,
		Parent = map,
	})
	part({
		Name = "PlazaRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 80, 80),
		CFrame = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(170, 160, 150),
		Material = Enum.Material.Slate,
		Parent = map,
	})

	-- Фонтан в центре
	part({
		Name = "FountainBase",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 14, 14),
		CFrame = CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(200, 200, 210),
		Material = Enum.Material.Marble,
		Parent = map,
	})
	part({
		Name = "FountainWater",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 12, 12),
		CFrame = CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(80, 180, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
		CanCollide = false,
		Parent = map,
	})
	local pillar = part({
		Name = "FountainPillar",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(6, 2, 2),
		CFrame = CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(200, 200, 210),
		Material = Enum.Material.Marble,
		Parent = map,
	})
	local splash = Instance.new("ParticleEmitter")
	splash.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	splash.Color = ColorSequence.new(Color3.fromRGB(170, 220, 255))
	splash.Size = NumberSequence.new(0.6, 0.2)
	splash.Transparency = NumberSequence.new(0.2, 1)
	splash.Rate = 40
	splash.Lifetime = NumberRange.new(1, 1.5)
	splash.Speed = NumberRange.new(10, 14)
	splash.SpreadAngle = Vector2.new(25, 25)
	splash.Acceleration = Vector3.new(0, -25, 0)
	splash.EmissionDirection = Enum.NormalId.Right -- цилиндр повёрнут, "право" смотрит вверх
	splash.Parent = pillar

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.Position = Vector3.new(0, 0.5, 18)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = map

	-- Дорожки от площади к каждому участку
	for i = 1, World.PlotCount do
		local a = (i - 1) / World.PlotCount * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local startR, endR = 38, World.PlotRadius - 40
		local mid = dir * (startR + endR) / 2
		part({
			Name = "Path",
			Size = Vector3.new(12, 0.4, endR - startR + 2),
			CFrame = CFrame.lookAt(mid + Vector3.new(0, 0.2, 0), dir * endR + Vector3.new(0, 0.2, 0)),
			Color = Color3.fromRGB(205, 175, 130),
			Material = Enum.Material.Pavement,
			Parent = deco,
		})
		-- Фонари вдоль дорожки
		for _, side in { -1, 1 } do
			local right = Vector3.new(-dir.Z, 0, dir.X)
			local lp = dir * ((startR + endR) / 2) + right * side * 8
			part({
				Name = "LampPost",
				Size = Vector3.new(0.6, 9, 0.6),
				Position = lp + Vector3.new(0, 4.5, 0),
				Color = Color3.fromRGB(50, 50, 60),
				Material = Enum.Material.Metal,
				Parent = deco,
			})
			local bulb = part({
				Name = "Lamp",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(1.6, 1.6, 1.6),
				Position = lp + Vector3.new(0, 9.5, 0),
				Color = Color3.fromRGB(255, 230, 160),
				Material = Enum.Material.Neon,
				Parent = deco,
			})
			local light = Instance.new("PointLight")
			light.Range = 14
			light.Brightness = 1
			light.Color = Color3.fromRGB(255, 220, 160)
			light.Parent = bulb
		end
	end

	-- Деревья, камни и цветы вокруг (не на участках и не на дорожках)
	local function freeSpot(p: Vector3): boolean
		local r = p.Magnitude
		if r < 48 then
			return false
		end
		-- арена и дорожка к ней (см. Arena.luau: центр 0,0,76, радиус 20)
		if (p - Vector3.new(0, 0, 76)).Magnitude < 32 or (math.abs(p.X) < 8 and p.Z > 0 and p.Z < 80) then
			return false
		end
		for i = 1, World.PlotCount do
			local a = (i - 1) / World.PlotCount * math.pi * 2
			local c = Vector3.new(math.cos(a), 0, math.sin(a)) * World.PlotRadius
			if (p - c).Magnitude < 62 then
				return false
			end
			-- дорожка
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local along = p:Dot(dir)
			local across = (p - dir * along).Magnitude
			if along > 0 and along < World.PlotRadius and across < 12 then
				return false
			end
		end
		return true
	end

	local placed = 0
	while placed < 70 do
		local p = Vector3.new(rng:NextNumber(-320, 320), 0, rng:NextNumber(-320, 320))
		if freeSpot(p) then
			placed += 1
			World.Tree(deco, p, rng:NextNumber(0.9, 1.5))
		end
	end
	placed = 0
	while placed < 40 do
		local p = Vector3.new(rng:NextNumber(-300, 300), 0, rng:NextNumber(-300, 300))
		if freeSpot(p) then
			placed += 1
			World.Rock(deco, p)
		end
	end
	placed = 0
	while placed < 250 do
		local p = Vector3.new(rng:NextNumber(-260, 260), 0, rng:NextNumber(-260, 260))
		if freeSpot(p) then
			placed += 1
			World.Flower(deco, p)
		end
	end

	return map
end

-- Прилавок с навесом в полоску
local function stall(parent: Instance, cf: CFrame, color1: Color3, color2: Color3)
	part({
		Name = "Counter",
		Size = Vector3.new(10, 3, 4),
		CFrame = cf * CFrame.new(0, 1.5, 2),
		Color = Color3.fromRGB(150, 100, 60),
		Material = Enum.Material.WoodPlanks,
		Parent = parent,
	})
	for _, x in { -4.6, 4.6 } do
		part({
			Name = "Pole",
			Size = Vector3.new(0.6, 9, 0.6),
			CFrame = cf * CFrame.new(x, 4.5, 3.6),
			Color = Color3.fromRGB(240, 240, 240),
			Parent = parent,
		})
	end
	for s = 0, 4 do
		part({
			Name = "Awning",
			Size = Vector3.new(2, 0.3, 6),
			CFrame = cf * CFrame.new(-4 + s * 2, 9.2, 1.5) * CFrame.Angles(math.rad(-15), 0, 0),
			Color = (s % 2 == 0) and color1 or color2,
			Material = Enum.Material.Fabric,
			Parent = parent,
		})
	end
end

-- Центр: 3 яйца, стойка семян, сундук ежедневной награды
function World.BuildShop(map: Folder)
	local shop = Instance.new("Folder")
	shop.Name = "Shop"
	shop.Parent = map

	local eggPrompts = {}
	for i, egg in Config.Eggs do
		local angle = math.rad(-35 + (i - 1) * 35)
		local pos = Vector3.new(math.sin(angle) * 26, 0, -math.cos(angle) * 26)
		local face = CFrame.lookAt(pos, Vector3.new(0, 0, 0))
		-- Пьедестал
		part({
			Name = egg.id .. "Pedestal",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 8, 8),
			CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(245, 240, 230),
			Material = Enum.Material.Marble,
			Parent = shop,
		})
		local ring = part({
			Name = egg.id .. "Glow",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 8.6, 8.6),
			CFrame = CFrame.new(pos + Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = egg.color,
			Material = Enum.Material.Neon,
			Parent = shop,
		})
		ring.CastShadow = false
		local eggPart = part({
			Name = egg.id .. "Egg",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(5, 5, 5),
			CFrame = face + Vector3.new(0, 7, 0),
			Color = egg.color,
			Material = Enum.Material.SmoothPlastic,
			Reflectance = 0.1,
			Parent = shop,
		})
		eggPart:SetAttribute("SpinningEgg", true)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(1, 1.3, 1)
		mesh.Parent = eggPart
		local light = Instance.new("PointLight")
		light.Color = egg.color
		light.Range = 12
		light.Brightness = 2
		light.Parent = eggPart
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(egg.color)
		sparkle.Size = NumberSequence.new(0.5, 0)
		sparkle.Rate = 6
		sparkle.Lifetime = NumberRange.new(1, 2)
		sparkle.Speed = NumberRange.new(1, 2)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Parent = eggPart
		local priceText = egg.robux and ("R$ " .. egg.robux) or ("💰 " .. Config.Short(egg.cost))
		billboard(eggPart, egg.name .. "\n" .. priceText, 5.5, egg.color, 10, 3.2)
		eggPrompts[egg.id] = prompt(eggPart, egg.robux and "Купить за Робуксы" or "Купить и вылупить", egg.name)
	end

	-- Лавка семян
	local seedCF = CFrame.lookAt(Vector3.new(-28, 0, 14), Vector3.new(0, 0, 0))
	local seedShop = Instance.new("Model")
	seedShop.Name = "SeedShop"
	stall(seedShop, seedCF, Color3.fromRGB(90, 190, 80), Color3.fromRGB(255, 255, 255))
	seedShop.Parent = shop
	for k = -1, 1 do
		local seed = Config.Seeds[k + 3]
		part({
			Name = "SeedBag",
			Size = Vector3.new(1.6, 2, 1),
			CFrame = seedCF * CFrame.new(k * 3, 4, 2),
			Color = seed.color,
			Material = Enum.Material.Fabric,
			Parent = seedShop,
		})
	end
	local seedCounter = seedShop:FindFirstChild("Counter") :: BasePart
	billboard(seedCounter, "🌱 Семена", 8, Color3.fromRGB(180, 255, 150), 8, 2)
	local seedPrompt = prompt(seedCounter, "Улучшить семена", "Лавка семян")

	-- Сундук с подарком дня
	local chestCF = CFrame.lookAt(Vector3.new(28, 0, 14), Vector3.new(0, 0, 0))
	local chestModel = Instance.new("Model")
	chestModel.Name = "DailyChest"
	stall(chestModel, chestCF, Color3.fromRGB(255, 190, 40), Color3.fromRGB(230, 60, 60))
	local chest = part({
		Name = "Chest",
		Size = Vector3.new(4, 2.4, 2.6),
		CFrame = chestCF * CFrame.new(0, 4.2, 2),
		Color = Color3.fromRGB(150, 90, 40),
		Material = Enum.Material.Wood,
		Parent = chestModel,
	})
	part({
		Name = "ChestTrim",
		Size = Vector3.new(4.2, 0.4, 2.8),
		CFrame = chestCF * CFrame.new(0, 4.8, 2),
		Color = Color3.fromRGB(255, 200, 40),
		Material = Enum.Material.Metal,
		Parent = chestModel,
	})
	chestModel.Parent = shop
	local chestSparkles = Instance.new("Sparkles")
	chestSparkles.SparkleColor = Color3.fromRGB(255, 220, 80)
	chestSparkles.Parent = chest
	billboard(chest, "🎁 Подарок дня", 6, Color3.fromRGB(255, 220, 80), 8, 2)
	local dailyPrompt = prompt(chest, "Забрать подарок", "Сундук")

	return {
		eggPrompts = eggPrompts,
		seedPrompt = seedPrompt,
		dailyPrompt = dailyPrompt,
	}
end

-- Один участок игрока --------------------------------------------------

function World.BuildPlot(map: Folder, index: number)
	local angle = (index - 1) / World.PlotCount * math.pi * 2
	local pos = Vector3.new(math.cos(angle) * World.PlotRadius, 0, math.sin(angle) * World.PlotRadius)
	local origin = CFrame.lookAt(pos, Vector3.new(0, 0, 0))

	local model = Instance.new("Model")
	model.Name = "Plot" .. index

	local base = part({
		Name = "Base",
		Size = Vector3.new(80, 0.6, 80),
		CFrame = origin * CFrame.new(0, 0.3, 0),
		Color = Color3.fromRGB(120, 195, 85),
		Material = Enum.Material.Grass,
		Parent = model,
	})
	model.PrimaryPart = base

	-- Забор по краю, с проходом спереди
	local fenceColor = Color3.fromRGB(240, 235, 225)
	local function fenceLine(from: Vector3, to: Vector3)
		local len = (to - from).Magnitude
		local n = math.floor(len / 5)
		for k = 0, n do
			local p = from:Lerp(to, k / n)
			part({
				Name = "FencePost",
				Size = Vector3.new(0.8, 4, 0.8),
				CFrame = origin * CFrame.new(p + Vector3.new(0, 2.6, 0)),
				Color = fenceColor,
				Material = Enum.Material.Wood,
				Parent = model,
			})
		end
		local mid = (from + to) / 2
		for _, y in { 1.8, 3.4 } do
			part({
				Name = "FenceRail",
				Size = Vector3.new(0.4, 0.5, len),
				CFrame = origin * CFrame.lookAt(mid + Vector3.new(0, y, 0), to + Vector3.new(0, y, 0)),
				Color = fenceColor,
				Material = Enum.Material.Wood,
				Parent = model,
			})
		end
	end
	local e = 39
	fenceLine(Vector3.new(-e, 0, e), Vector3.new(e, 0, e))
	fenceLine(Vector3.new(-e, 0, -e), Vector3.new(-e, 0, e))
	fenceLine(Vector3.new(e, 0, -e), Vector3.new(e, 0, e))
	fenceLine(Vector3.new(-e, 0, -e), Vector3.new(-8, 0, -e))
	fenceLine(Vector3.new(8, 0, -e), Vector3.new(e, 0, -e))

	-- Арка над входом с именем владельца
	for _, x in { -7, 7 } do
		part({
			Name = "ArchPost",
			Size = Vector3.new(1.4, 12, 1.4),
			CFrame = origin * CFrame.new(x, 6.6, -e),
			Color = Color3.fromRGB(130, 90, 55),
			Material = Enum.Material.Wood,
			Parent = model,
		})
	end
	local archTop = part({
		Name = "ArchTop",
		Size = Vector3.new(17, 2.4, 1.2),
		CFrame = origin * CFrame.new(0, 13.4, -e),
		Color = Color3.fromRGB(150, 105, 65),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	local sign = billboard(archTop, "Свободный участок", 3, Color3.new(1, 1, 1), 16, 3)
	sign.Name = "OwnerSign"
	sign.MaxDistance = 200

	-- Дорожка внутри участка до монстра
	part({
		Name = "InnerPath",
		Size = Vector3.new(6, 0.2, 60),
		CFrame = origin * CFrame.new(0, 0.65, -8),
		Color = Color3.fromRGB(205, 175, 130),
		Material = Enum.Material.Pavement,
		Parent = model,
	})

	-- Грядки: 2 ряда по 3, с деревянными рамками
	local beds = {}
	local i = 0
	for row = 0, 1 do
		for col = -1, 1 do
			if col == 0 then
				continue -- в центре дорожка
			end
			for sub = 0, 1 do
				i += 1
				local x = col * (8 + sub * 13)
				local bedCF = origin * CFrame.new(x, 0.9, -24 + row * 13)
				local soil = part({
					Name = "Bed" .. i,
					Size = Vector3.new(10, 0.6, 9),
					CFrame = bedCF,
					Color = Color3.fromRGB(95, 60, 35),
					Material = Enum.Material.Ground,
					Parent = model,
				})
				-- Рамка
				for _, side in { -1, 1 } do
					part({
						Name = "Frame",
						Size = Vector3.new(11, 1.2, 0.6),
						CFrame = bedCF * CFrame.new(0, 0.1, side * 4.8),
						Color = Color3.fromRGB(160, 110, 65),
						Material = Enum.Material.WoodPlanks,
						Parent = model,
					})
					part({
						Name = "Frame",
						Size = Vector3.new(0.6, 1.2, 9),
						CFrame = bedCF * CFrame.new(side * 5.2, 0.1, 0),
						Color = Color3.fromRGB(160, 110, 65),
						Material = Enum.Material.WoodPlanks,
						Parent = model,
					})
				end
				local plants = Instance.new("Folder")
				plants.Name = "Plants"
				plants.Parent = soil
				local pp = prompt(soil, "Растёт...", "Грядка", 9)
				beds[i] = { bed = soil, plants = plants, prompt = pp, stage = -1, level = 0 }
			end
		end
	end

	-- Кормушка: деревянное корыто с едой
	local troughCF = origin * CFrame.new(0, 0.6, 6)
	local trough = part({
		Name = "Trough",
		Size = Vector3.new(9, 1, 4),
		CFrame = troughCF * CFrame.new(0, 0.5, 0),
		Color = Color3.fromRGB(150, 100, 55),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	for _, side in { -1, 1 } do
		part({
			Name = "TroughSide",
			Size = Vector3.new(9, 1.6, 0.5),
			CFrame = troughCF * CFrame.new(0, 1.3, side * 1.8),
			Color = Color3.fromRGB(130, 85, 45),
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		part({
			Name = "TroughSide",
			Size = Vector3.new(0.5, 1.6, 4),
			CFrame = troughCF * CFrame.new(side * 4.3, 1.3, 0),
			Color = Color3.fromRGB(130, 85, 45),
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end
	local foodPile = Instance.new("Folder")
	foodPile.Name = "FoodPile"
	foodPile.Parent = model
	billboard(trough, "🍖 Покорми меня!", 3, Color3.fromRGB(255, 230, 150), 7, 1.6)
	local feedPrompt = prompt(trough, "Покормить монстра", "Кормушка", 14)

	-- Немного цветов и пара деревьев в углах участка
	for _, c in { Vector3.new(-32, 0, 32), Vector3.new(32, 0, 32) } do
		World.Tree(model, (origin * CFrame.new(c)).Position + Vector3.new(0, 0.6, 0), 0.9)
	end
	for _ = 1, 30 do
		local lp = Vector3.new(rng:NextNumber(-36, 36), 0.6, rng:NextNumber(-36, 36))
		if math.abs(lp.X) > 30 or lp.Z > 30 then
			World.Flower(model, (origin * CFrame.new(lp)).Position)
		end
	end

	model.Parent = map

	return {
		index = index,
		model = model,
		origin = origin,
		sign = sign,
		beds = beds,
		feedPrompt = feedPrompt,
		trough = trough,
		foodPile = foodPile,
		monsterSpot = origin * CFrame.new(0, 0.6, 22),
		spawnCFrame = origin * CFrame.new(0, 4, -46) * CFrame.Angles(0, math.pi, 0),
		owner = nil :: Player?,
	}
end

return World
