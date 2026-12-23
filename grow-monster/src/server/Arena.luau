-- Арена боёв монстров.
-- Бой с ботом: подойди к красному камню. Бой с игроком: двое встают в очередь у синего камня.
-- Сила монстра зависит от размера, вида и мутации (Config.Power).
-- Сам бой идёт автоматически: монстры по очереди бьют друг друга, пока у кого-то не кончится здоровье.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local World = require(script.Parent:WaitForChild("World"))
local MonsterBuilder = require(script.Parent:WaitForChild("MonsterBuilder"))

local Arena = {}

Arena.Center = Vector3.new(0, 0, 76)
Arena.Radius = 20

local part = World.Part
local billboard = World.Billboard

local function promptOn(p: BasePart, action: string, object: string)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = p
	return pp
end

-- Постройка арены ------------------------------------------------------

local function build(map: Folder)
	local folder = Instance.new("Folder") -- Folder, а не Model: клиент не будет «покачивать» бойцов
	folder.Name = "Arena"
	folder.Parent = map
	local c = Arena.Center
	local r = Arena.Radius

	-- Дорожка от площади к арене
	part({
		Name = "ArenaPath",
		Size = Vector3.new(8, 0.4, c.Z - r - 36),
		Position = Vector3.new(0, 0.2, (36 + c.Z - r) / 2),
		Color = Color3.fromRGB(200, 180, 140),
		Material = Enum.Material.Cobblestone,
		Parent = folder,
	})
	-- Пол
	part({
		Name = "ArenaFloor",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, r * 2, r * 2),
		CFrame = CFrame.new(c + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(235, 200, 140),
		Material = Enum.Material.Sand,
		Parent = folder,
	})
	local ring = part({
		Name = "ArenaRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, r * 1.2, r * 1.2),
		CFrame = CFrame.new(c + Vector3.new(0, 1.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 120, 60),
		Material = Enum.Material.Neon,
		Transparency = 0.6,
		CanCollide = false,
		Parent = folder,
	})
	ring.CastShadow = false
	-- Низкая стенка с проходом со стороны площади и столбы с огнём
	local segments = 28
	for i = 0, segments - 1 do
		local a = (i + 0.5) / segments * math.pi * 2
		local dir = Vector3.new(math.sin(a), 0, -math.cos(a))
		if math.abs(math.deg(a)) < 14 or math.deg(a) > 346 then
			continue -- вход (смотрит на площадь)
		end
		local p = c + dir * (r + 0.8)
		part({
			Name = "Wall",
			Size = Vector3.new(r * 2 * math.pi / segments + 0.3, 2.2, 1.2),
			CFrame = CFrame.lookAt(p + Vector3.new(0, 1.1, 0), c + Vector3.new(0, 1.1, 0)),
			Color = Color3.fromRGB(150, 110, 80),
			Material = Enum.Material.Brick,
			Parent = folder,
		})
		if i % 4 == 0 then
			local post = part({
				Name = "Torch",
				Size = Vector3.new(1, 6, 1),
				Position = p + Vector3.new(0, 3, 0),
				Color = Color3.fromRGB(90, 70, 60),
				Material = Enum.Material.Wood,
				Parent = folder,
			})
			local fire = Instance.new("Fire")
			fire.Size = 3
			fire.Heat = 6
			fire.Parent = post
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 160, 80)
			light.Range = 14
			light.Parent = post
		end
	end
	-- Вывеска над входом
	part({
		Name = "Gate",
		Size = Vector3.new(1.2, 10, 1.2),
		Position = c + Vector3.new(-5, 5, -r - 1),
		Color = Color3.fromRGB(120, 80, 60),
		Material = Enum.Material.Wood,
		Parent = folder,
	})
	part({
		Name = "Gate",
		Size = Vector3.new(1.2, 10, 1.2),
		Position = c + Vector3.new(5, 5, -r - 1),
		Color = Color3.fromRGB(120, 80, 60),
		Material = Enum.Material.Wood,
		Parent = folder,
	})
	local sign = part({
		Name = "ArenaSign",
		Size = Vector3.new(12, 2.4, 0.6),
		Position = c + Vector3.new(0, 10, -r - 1),
		Color = Color3.fromRGB(200, 50, 40),
		Material = Enum.Material.Wood,
		Parent = folder,
	})
	billboard(sign, "⚔️ АРЕНА", 2.5, Color3.fromRGB(255, 200, 80), 10, 2.6)

	-- Камни запуска боя у входа
	local botStone = part({
		Name = "BotStone",
		Size = Vector3.new(3, 3, 3),
		Position = c + Vector3.new(-9, 1.5, -r - 5),
		Color = Color3.fromRGB(230, 60, 60),
		Material = Enum.Material.Neon,
		Parent = folder,
	})
	billboard(botStone, "🤖 Бой с ботом", 3.5, Color3.fromRGB(255, 150, 150), 8, 2)
	local pvpStone = part({
		Name = "PvpStone",
		Size = Vector3.new(3, 3, 3),
		Position = c + Vector3.new(9, 1.5, -r - 5),
		Color = Color3.fromRGB(60, 120, 255),
		Material = Enum.Material.Neon,
		Parent = folder,
	})
	local pvpBB = billboard(pvpStone, "🧑‍🤝‍🧑 Бой с игроком", 3.5, Color3.fromRGB(150, 190, 255), 8, 2.6)

	-- Табло над ареной
	local board = part({
		Name = "Scoreboard",
		Size = Vector3.new(1, 1, 1),
		Position = c + Vector3.new(0, 16, 0),
		Transparency = 1,
		CanCollide = false,
		Parent = folder,
	})
	local boardBB = billboard(board, "Арена свободна", 0, Color3.new(1, 1, 1), 26, 3)
	boardBB.MaxDistance = 200

	return {
		folder = folder,
		botPrompt = promptOn(botStone, "Сразиться", "Монстр-бот"),
		pvpPrompt = promptOn(pvpStone, "Встать в очередь", "Бой с игроком"),
		pvpLabel = pvpBB:FindFirstChild("Label") :: TextLabel,
		boardLabel = boardBB:FindFirstChild("Label") :: TextLabel,
		spotA = CFrame.lookAt(c + Vector3.new(-8, 1, 0), c + Vector3.new(0, 1, 0)),
		spotB = CFrame.lookAt(c + Vector3.new(8, 1, 0), c + Vector3.new(0, 1, 0)),
	}
end

-- Бой ---------------------------------------------------------------

-- Боец на арене: копия монстра + полоска здоровья
local function makeFighter(arena, spot: CFrame, name: string, speciesId: string, mutationId: string?, size: number)
	local model = MonsterBuilder.Build(speciesId, mutationId)
	model:SetAttribute("IsMonster", nil)
	local scale = math.clamp(Config.VisualScale(size), 1, 3)
	model:ScaleTo(scale)
	model:PivotTo(spot)
	local cf, ext = model:GetBoundingBox()
	local bottom = cf.Position.Y - ext.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, spot.Position.Y - bottom, 0))
	model.Name = "Fighter"
	model.Parent = arena.folder

	local body = model.PrimaryPart :: BasePart
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(8, 1.8)
	bb.StudsOffsetWorldSpace = Vector3.new(0, ext.Y / 2 + 2, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 200
	bb.Adornee = body
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.55)
	title.BackgroundTransparency = 1
	title.Text = name
	title.TextScaled = true
	title.Font = Enum.Font.FredokaOne
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.2
	title.Parent = bb
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0, 0.62)
	back.Size = UDim2.fromScale(1, 0.38)
	back.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	back.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.4, 0)
	corner.Parent = back
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(90, 230, 90)
	fill.Parent = back
	corner:Clone().Parent = fill
	bb.Parent = body

	return { model = model, fill = fill, base = model:GetPivot(), height = ext.Y }
end

local function lunge(f, target: Vector3)
	local base = f.base
	local dir = (target - base.Position) * Vector3.new(1, 0, 1)
	local cfValue = Instance.new("CFrameValue")
	cfValue.Value = base
	local conn = cfValue.Changed:Connect(function(v)
		f.model:PivotTo(v)
	end)
	local forward = TweenService:Create(cfValue, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Value = base + dir.Unit * 4 + Vector3.new(0, 1.5, 0),
	})
	forward:Play()
	forward.Completed:Wait()
	local back = TweenService:Create(cfValue, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = base })
	back:Play()
	back.Completed:Wait()
	conn:Disconnect()
	cfValue:Destroy()
	f.model:PivotTo(base)
end

local function setHp(f, hp: number, maxHp: number)
	local k = math.clamp(hp / maxHp, 0, 1)
	f.fill.Size = UDim2.fromScale(k, 1)
	f.fill.BackgroundColor3 = Color3.fromRGB(255, 80, 80):Lerp(Color3.fromRGB(90, 230, 90), k)
end

-- ctx: { profiles, notify, notifyAll, syncStats, pop, monsterTitle }
function Arena.Init(map: Folder, ctx)
	local arena = build(map)
	local busy = false
	local waiting: Player? = nil
	local lastFight: { [Player]: number } = {}

	local function canFight(player: Player): boolean
		if not ctx.profiles[player] then
			return false
		end
		local t = lastFight[player]
		if t and os.clock() - t < Config.ArenaCooldown then
			ctx.notify(player, "Монстр отдыхает после боя ещё " .. math.ceil(Config.ArenaCooldown - (os.clock() - t)) .. " сек 💤")
			return false
		end
		if busy then
			ctx.notify(player, "На арене идёт бой, подожди немного ⚔️")
			return false
		end
		return true
	end

	-- a и b: { name, species, mutation, size, power, player? }
	-- Возвращает победителя ("a" или "b")
	local function fight(a, b): string
		busy = true
		arena.boardLabel.Text = a.name .. "  ⚔️  " .. b.name
		local fa = makeFighter(arena, arena.spotA, a.name, a.species, a.mutation, a.size)
		local fb = makeFighter(arena, arena.spotB, b.name, b.species, b.mutation, b.size)
		local maxA, maxB = a.power * 6, b.power * 6
		local hpA, hpB = maxA, maxB
		task.wait(1.5)
		local turn = math.random(1, 2) == 1 and "a" or "b"
		local rounds = 0
		while hpA > 0 and hpB > 0 and rounds < 40 do
			rounds += 1
			local attacker, victim = fa, fb
			local dmg = a.power
			if turn == "b" then
				attacker, victim = fb, fa
				dmg = b.power
			end
			local crit = math.random() < 0.15
			dmg *= (0.75 + math.random() * 0.5) * (crit and 2 or 1)
			lunge(attacker, victim.base.Position)
			if turn == "a" then
				hpB -= dmg
				setHp(fb, hpB, maxB)
			else
				hpA -= dmg
				setHp(fa, hpA, maxA)
			end
			ctx.pop(victim.base.Position + Vector3.new(0, victim.height + 1, 0),
				(crit and "💥 " or "-") .. Config.Short(dmg),
				crit and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(255, 90, 90))
			turn = turn == "a" and "b" or "a"
			task.wait(0.35)
		end
		local winner = hpA >= hpB and "a" or "b"
		local winF = winner == "a" and fa or fb
		local loseF = winner == "a" and fb or fa
		ctx.pop(winF.base.Position, "BURST", Color3.new(1, 1, 1))
		-- Проигравший «падает»
		loseF.model:PivotTo(loseF.base * CFrame.Angles(0, 0, math.rad(80)))
		arena.boardLabel.Text = "🏆 Победа: " .. (winner == "a" and a.name or b.name)
		task.wait(3)
		fa.model:Destroy()
		fb.model:Destroy()
		arena.boardLabel.Text = "Арена свободна"
		busy = false
		return winner
	end

	local function fighterOf(player: Player)
		local data = ctx.profiles[player]
		return {
			name = player.DisplayName .. ": " .. ctx.monsterTitle(data),
			species = data.species,
			mutation = data.mutation,
			size = data.size,
			power = Config.Power(data.size, data.species, data.mutation),
			player = player,
		}
	end

	local function reward(player: Player, mult: number): number
		local data = ctx.profiles[player]
		if not data then
			return 0
		end
		local coins = math.max(Config.ArenaRewardMin, math.floor(Config.Income(data.size, data.species, data.mutation) * mult))
		data.coins += coins
		data.arenaWins = (data.arenaWins or 0) + 1
		ctx.syncStats(player)
		return coins
	end

	arena.botPrompt.Triggered:Connect(function(player)
		if not canFight(player) then
			return
		end
		lastFight[player] = os.clock()
		local me = fighterOf(player)
		-- Бот: случайный вид, сила примерно как у игрока
		local sp = Config.Species[math.random(1, #Config.Species)]
		local botPower = me.power * (0.6 + math.random() * 0.65)
		local bot = {
			name = "🤖 Дикий " .. sp.name,
			species = sp.id,
			mutation = nil,
			size = me.size,
			power = botPower,
		}
		ctx.notify(player, "Бой начинается! ⚔️")
		local winner = fight(me, bot)
		if not player.Parent then
			return
		end
		if winner == "a" then
			local coins = reward(player, Config.ArenaBotRewardSeconds)
			ctx.notify(player, "Победа! +" .. Config.Short(coins) .. " 💰", Color3.fromRGB(255, 220, 80))
		else
			ctx.notify(player, "Бот победил 😢 Покорми монстра и попробуй ещё!", Color3.fromRGB(255, 150, 150))
		end
	end)

	local function updatePvpLabel()
		if waiting then
			arena.pvpLabel.Text = "🧑‍🤝‍🧑 Бой с игроком\nЖдёт: " .. waiting.DisplayName
		else
			arena.pvpLabel.Text = "🧑‍🤝‍🧑 Бой с игроком"
		end
	end

	arena.pvpPrompt.Triggered:Connect(function(player)
		if waiting == player then
			waiting = nil
			updatePvpLabel()
			ctx.notify(player, "Ты вышел из очереди")
			return
		end
		if not canFight(player) then
			return
		end
		if not waiting or not waiting.Parent then
			waiting = player
			updatePvpLabel()
			ctx.notify(player, "Ждём соперника… Позови друга к синему камню! 🧑‍🤝‍🧑")
			ctx.notifyAll(player.DisplayName .. " ищет соперника на арене ⚔️")
			return
		end
		local other = waiting :: Player
		waiting = nil
		updatePvpLabel()
		lastFight[player] = os.clock()
		lastFight[other] = os.clock()
		local a, b = fighterOf(other), fighterOf(player)
		ctx.notifyAll("⚔️ Бой на арене: " .. other.DisplayName .. " против " .. player.DisplayName .. "!")
		local winner = fight(a, b)
		local w = winner == "a" and other or player
		local l = winner == "a" and player or other
		if w.Parent then
			local coins = reward(w, Config.ArenaPvpRewardSeconds)
			ctx.notify(w, "Ты победил " .. l.DisplayName .. "! +" .. Config.Short(coins) .. " 💰", Color3.fromRGB(255, 220, 80))
		end
		if l.Parent then
			ctx.notify(l, w.DisplayName .. " победил. В следующий раз повезёт! 💪", Color3.fromRGB(255, 150, 150))
		end
		ctx.notifyAll("🏆 " .. w.DisplayName .. " победил на арене!", Color3.fromRGB(255, 220, 80))
	end)

	Players.PlayerRemoving:Connect(function(player)
		if waiting == player then
			waiting = nil
			updatePvpLabel()
		end
		lastFight[player] = nil
	end)
end

return Arena
