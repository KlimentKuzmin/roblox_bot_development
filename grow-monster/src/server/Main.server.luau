-- Главный серверный скрипт игры «Вырасти монстра».
-- Здесь: сохранение, участки, грядки, кормление, яйца, мутации, доход.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local World = require(script.Parent:WaitForChild("World"))
local MonsterBuilder = require(script.Parent:WaitForChild("MonsterBuilder"))
local Plants = require(script.Parent:WaitForChild("Plants"))
local Arena = require(script.Parent:WaitForChild("Arena"))

-- Сетевые события для интерфейса
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local notifyEvent = Instance.new("RemoteEvent")
notifyEvent.Name = "Notify"
notifyEvent.Parent = remotes
local hatchEvent = Instance.new("RemoteEvent")
hatchEvent.Name = "Hatch"
hatchEvent.Parent = remotes
local goHomeEvent = Instance.new("RemoteEvent")
goHomeEvent.Name = "GoHome"
goHomeEvent.Parent = remotes
local popEvent = Instance.new("RemoteEvent")
popEvent.Name = "Pop"
popEvent.Parent = remotes
local fixHeadEvent = Instance.new("RemoteEvent")
fixHeadEvent.Name = "FixHead"
fixHeadEvent.Parent = remotes

-- Если голова аватара не загрузилась (бывает в Studio), ставим классическую голову.
-- Срабатывает не больше одного раза на каждого персонажа.
fixHeadEvent.OnServerEvent:Connect(function(player)
	local char = player.Character
	if not char or char:GetAttribute("HeadFixed") then
		return
	end
	char:SetAttribute("HeadFixed", true)
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local ok, err = pcall(function()
		local desc = humanoid:GetAppliedDescription()
		desc.Head = 0
		desc.Face = 0
		humanoid:ApplyDescription(desc)
	end)
	local head = char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.Transparency = 0
	end
	if not ok then
		warn("[HeadFix] Не удалось заменить голову: " .. tostring(err))
	end
end)

-- Сохранение
local store = nil
local ok, err = pcall(function()
	store = DataStoreService:GetDataStore("GrowAMonster_v1")
end)
if not ok then
	warn("Сохранение выключено: " .. tostring(err))
end

-- Карта
World.SetupLighting()
local map = World.BuildGround()
local shop = World.BuildShop(map)
local plots = {}
for i = 1, World.PlotCount do
	plots[i] = World.BuildPlot(map, i)
end

local profiles: { [Player]: any } = {}
local playerPlot: { [Player]: any } = {}
local monsters: { [Player]: Model } = {}

local function notify(player: Player, text: string, color: Color3?)
	notifyEvent:FireClient(player, text, color)
end

local function notifyAll(text: string, color: Color3?)
	notifyEvent:FireAllClients(text, color)
end

local function newProfile()
	local beds = {}
	local now = os.time()
	for i = 1, Config.BedsPerPlot do
		beds[i] = { t = now - Config.Seeds[1].growTime, s = 1 } -- первая морковка сразу готова
	end
	return {
		coins = Config.StartCoins,
		size = Config.StartSize,
		food = 0,
		species = "Blob",
		mutation = nil,
		seedLevel = 1,
		beds = beds,
		lastDaily = 0,
		lastSeen = 0,
		hatches = 0,
		arenaWins = 0,
		receipts = {}, -- номера уже выданных покупок за Робуксы (чтобы не выдать дважды)
	}
end

local function monsterTitle(data): string
	local species = Config.GetSpecies(data.species)
	local mut = Config.GetMutation(data.mutation)
	if mut then
		return mut.name .. " " .. species.name
	end
	return species.name
end

-- Обновить числа, которые видит интерфейс и таблица лидеров
local function syncStats(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	player:SetAttribute("Coins", data.coins)
	player:SetAttribute("Food", data.food)
	player:SetAttribute("Size", data.size)
	player:SetAttribute("Income", Config.Income(data.size, data.species, data.mutation))
	player:SetAttribute("MonsterName", monsterTitle(data))
	player:SetAttribute("SeedLevel", data.seedLevel)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		(ls :: any)["💰 Монеты"].Value = data.coins;
		(ls :: any)["📏 Размер"].Value = math.floor(data.size)
	end
end

-- Поставить (или перестроить) монстра на участке
local function placeMonster(player: Player)
	local data = profiles[player]
	local plot = playerPlot[player]
	if not data or not plot then
		return
	end
	if monsters[player] then
		monsters[player]:Destroy()
	end
	local model = MonsterBuilder.Build(data.species, data.mutation)
	local scale = Config.VisualScale(data.size)
	model:ScaleTo(scale)
	model:PivotTo(plot.monsterSpot)
	-- Не даём монстру проваливаться в землю: низ модели ставим на участок
	local cf, extents = model:GetBoundingBox()
	local bottom = cf.Position.Y - extents.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, plot.monsterSpot.Position.Y - bottom, 0))
	model.Name = player.Name .. "_Monster"

	model:SetAttribute("BaseCFrame", model:GetPivot())
	model:SetAttribute("Scale", scale)

	local body = model.PrimaryPart :: BasePart
	local bb = World.Billboard(body, "", 0, Color3.fromRGB(255, 255, 200))
	bb.Name = "Title"
	bb.StudsOffsetWorldSpace = Vector3.new(0, extents.Y / 2 + 2, 0)
	bb.MaxDistance = 400
	bb.Size = UDim2.fromScale(9 + scale * 1.5, 2.6 + scale * 0.4);
	(bb:FindFirstChild("Label") :: TextLabel).Text = string.format(
		"%s\n📏 %s",
		monsterTitle(data),
		Config.Short(data.size)
	)

	model.Parent = plot.model
	monsters[player] = model
end

-- Грядки ------------------------------------------------------------

local function updateBeds(player: Player)
	local data = profiles[player]
	local plot = playerPlot[player]
	if not data or not plot then
		return
	end
	local now = os.time()
	for i, bedInfo in plot.beds do
		local state = data.beds[i]
		local seed = Config.GetSeed(state.s)
		local progress = math.clamp((now - state.t) / seed.growTime, 0, 1)
		local stage = progress >= 1 and 3 or math.floor(progress * 3)
		if stage ~= bedInfo.stage or state.s ~= bedInfo.level then
			bedInfo.stage = stage
			bedInfo.level = state.s
			Plants.Fill(bedInfo.plants, bedInfo.bed.CFrame, state.s, stage)
		end
		if progress >= 1 then
			bedInfo.prompt.ActionText = "Собрать"
			bedInfo.prompt.ObjectText = seed.name .. " (+" .. seed.food .. " еды)"
		else
			local left = math.ceil(seed.growTime - (now - state.t))
			bedInfo.prompt.ActionText = "Растёт..."
			bedInfo.prompt.ObjectText = seed.name .. ": " .. left .. " сек"
		end
	end
end

-- Еда в кормушке: чем больше еды, тем больше горка
local function updateFoodPile(player: Player)
	local data = profiles[player]
	local plot = playerPlot[player]
	if not data or not plot then
		return
	end
	local want = math.clamp(math.ceil(data.food / 3), 0, 12)
	local pile = plot.foodPile :: Folder
	if #pile:GetChildren() == want then
		return
	end
	pile:ClearAllChildren()
	local seed = Config.GetSeed(data.seedLevel)
	local r = Random.new(7)
	for k = 1, want do
		local ball = World.Part({
			Name = "Food",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.1, 1.1, 1.1),
			CFrame = plot.trough.CFrame * CFrame.new(r:NextNumber(-3.5, 3.5), 0.8 + (k // 6) * 0.5, r:NextNumber(-1, 1)),
			Color = seed.color,
			CanCollide = false,
			Parent = pile,
		})
		ball.CastShadow = false
	end
end

local function resetPlot(plot)
	(plot.sign:FindFirstChild("Label") :: TextLabel).Text = "Свободный участок"
	for _, bedInfo in plot.beds do
		bedInfo.plants:ClearAllChildren()
		bedInfo.stage = -1
		bedInfo.level = 0
		bedInfo.prompt.ActionText = "Растёт..."
		bedInfo.prompt.ObjectText = "Грядка"
	end
	plot.foodPile:ClearAllChildren()
end

for _, plot in plots do
	for i, bedInfo in plot.beds do
		bedInfo.prompt.Triggered:Connect(function(player)
			if plot.owner ~= player then
				notify(player, "Это чужая грядка!")
				return
			end
			local data = profiles[player]
			local state = data.beds[i]
			local seed = Config.GetSeed(state.s)
			if os.time() - state.t < seed.growTime then
				notify(player, "Ещё не созрело ⏳")
				return
			end
			data.food += seed.food
			data.beds[i] = { t = os.time(), s = data.seedLevel }
			popEvent:FireClient(player, bedInfo.bed.Position + Vector3.new(0, 3, 0), "+" .. seed.food .. " 🥕", seed.color)
			syncStats(player)
			updateBeds(player)
			updateFoodPile(player)
		end)
	end

	plot.feedPrompt.Triggered:Connect(function(player)
		if plot.owner ~= player then
			notify(player, "Это чужой монстр!")
			return
		end
		local data = profiles[player]
		if data.food <= 0 then
			notify(player, "Нет еды. Собери урожай на грядках! 🌱")
			return
		end
		local mult = Config.TotalMult(data.species, data.mutation)
		local growth = data.food * mult
		data.size += growth
		data.food = 0
		notify(player, "Ням! Монстр вырос на " .. Config.Short(growth) .. " 📏", Color3.fromRGB(150, 255, 150))
		syncStats(player)
		placeMonster(player)
		updateFoodPile(player)
		local m = monsters[player]
		if m then
			local cf, ext = m:GetBoundingBox()
			popEvent:FireClient(player, cf.Position + Vector3.new(0, ext.Y / 2 + 2, 0), "+" .. Config.Short(growth) .. " 📏", Color3.fromRGB(150, 255, 150))
			popEvent:FireClient(player, cf.Position, "BURST", Color3.fromRGB(255, 255, 255))
		end
	end)
end

-- Магазин ------------------------------------------------------------

local function rollWeighted(chances: { [string]: number }): string
	local total = 0
	for _, w in chances do
		total += w
	end
	local r = math.random() * total
	for id, w in chances do
		r -= w
		if r <= 0 then
			return id
		end
	end
	local first = next(chances)
	return first :: string
end

local function rollMutation(luck: number?): string?
	for _, m in Config.Mutations do
		if math.random(1, math.max(1, math.floor(m.oneIn / (luck or 1)))) == 1 then
			return m.id
		end
	end
	return nil
end

-- Вылупить яйцо (монеты уже списаны или Робуксы уже оплачены)
local function hatchEgg(player: Player, egg)
	local data = profiles[player]
	data.hatches += 1

	local speciesId = rollWeighted(egg.chances)
	local mutationId = rollMutation(egg.luck)
	local newMult = Config.TotalMult(speciesId, mutationId)
	local oldMult = Config.TotalMult(data.species, data.mutation)
	local kept = newMult < oldMult

	local result = Config.GetSpecies(speciesId).name
	local mut = Config.GetMutation(mutationId)
	if mut then
		result = mut.name .. " " .. result
	end

	if not kept then
		data.species = speciesId
		data.mutation = mutationId
		placeMonster(player)
	end
	hatchEvent:FireClient(player, {
		result = result,
		speciesId = speciesId,
		mutationId = mutationId,
		mult = newMult,
		kept = kept,
	})
	if mut and mut.oneIn >= 100 then
		notifyAll("🔥 " .. player.DisplayName .. " вылупил: " .. result .. " (1 из " .. mut.oneIn .. ")!", Color3.fromRGB(255, 220, 80))
	end
	syncStats(player)
end

local function donateEggByProduct(productId: number)
	for _, egg in Config.Eggs do
		if egg.robux and egg.productId == productId then
			return egg
		end
	end
	return nil
end

for eggId, pp in shop.eggPrompts do
	pp.Triggered:Connect(function(player)
		local data = profiles[player]
		if not data then
			return
		end
		local egg = Config.GetEgg(eggId)
		if egg.robux then
			if egg.productId and egg.productId > 0 then
				MarketplaceService:PromptProductPurchase(player, egg.productId)
			elseif RunService:IsStudio() then
				notify(player, "Тест в Studio: донатное яйцо бесплатно (в игре будет за R$ " .. egg.robux .. ")")
				hatchEgg(player, egg)
			else
				notify(player, "Донатное яйцо скоро появится в продаже! 🥚")
			end
			return
		end
		if data.coins < egg.cost then
			notify(player, "Не хватает монет: нужно " .. Config.Short(egg.cost) .. " 💰")
			return
		end
		data.coins -= egg.cost
		hatchEgg(player, egg)
	end)
end

shop.seedPrompt.Triggered:Connect(function(player)
	local data = profiles[player]
	if not data then
		return
	end
	if data.seedLevel >= #Config.Seeds then
		notify(player, "У тебя уже лучшие семена! ⭐")
		return
	end
	local nextSeed = Config.Seeds[data.seedLevel + 1]
	if data.coins < nextSeed.cost then
		notify(player, "Семена «" .. nextSeed.name .. "» стоят " .. Config.Short(nextSeed.cost) .. " 💰")
		return
	end
	data.coins -= nextSeed.cost
	data.seedLevel += 1
	notify(player, "Новые семена: " .. nextSeed.name .. "! Они посадятся после сбора урожая 🌱", nextSeed.color)
	syncStats(player)
end)

shop.dailyPrompt.Triggered:Connect(function(player)
	local data = profiles[player]
	if not data then
		return
	end
	local wait = data.lastDaily + Config.DailyCooldown - os.time()
	if wait > 0 then
		notify(player, string.format("Следующий подарок через %d ч %d мин 🎁", wait // 3600, (wait % 3600) // 60))
		return
	end
	local reward = math.max(Config.DailyRewardMin, math.floor(data.size * Config.DailyRewardPerSize))
	data.coins += reward
	data.lastDaily = os.time()
	notify(player, "Подарок дня: +" .. Config.Short(reward) .. " 💰", Color3.fromRGB(255, 220, 80))
	syncStats(player)
end)

-- Арена -------------------------------------------------------------

local function popAll(position: Vector3, text: string, color: Color3?)
	popEvent:FireAllClients(position, text, color)
end

Arena.Init(map, {
	profiles = profiles,
	notify = notify,
	notifyAll = notifyAll,
	syncStats = syncStats,
	pop = popAll,
	monsterTitle = monsterTitle,
})

-- Игроки ------------------------------------------------------------

local function loadData(player: Player)
	if not store then
		return newProfile()
	end
	local data
	local success, e = pcall(function()
		data = store:GetAsync("p_" .. player.UserId)
	end)
	if not success then
		warn("Не удалось загрузить данные " .. player.Name .. ": " .. tostring(e))
	end
	if type(data) ~= "table" then
		return newProfile()
	end
	-- Добавить поля, которых не было в старых сохранениях
	local default = newProfile()
	for k, v in default do
		if data[k] == nil then
			data[k] = v
		end
	end
	for i = 1, Config.BedsPerPlot do
		if not data.beds[i] then
			data.beds[i] = default.beds[i]
		end
	end
	return data
end

local function saveData(player: Player)
	local data = profiles[player]
	if not data or not store then
		return
	end
	data.lastSeen = os.time()
	local success, e = pcall(function()
		store:SetAsync("p_" .. player.UserId, data)
	end)
	if not success then
		warn("Не удалось сохранить " .. player.Name .. ": " .. tostring(e))
	end
end

-- Покупки за Робуксы. Roblox вызывает это после оплаты (и повторяет, пока не вернём PurchaseGranted).
MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local data = player and profiles[player]
	if not player or not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if data.receipts[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local egg = donateEggByProduct(info.ProductId)
	if not egg then
		warn("Неизвестный продукт " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	data.receipts[info.PurchaseId] = os.time()
	hatchEgg(player, egg)
	notify(player, "Спасибо за покупку! 💜", Color3.fromRGB(200, 140, 255))
	saveData(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function teleportHome(player: Player)
	local plot = playerPlot[player]
	local char = player.Character
	if plot and char then
		char:PivotTo(plot.spawnCFrame)
	end
end

goHomeEvent.OnServerEvent:Connect(teleportHome)

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("NumberValue")
	coins.Name = "💰 Монеты"
	coins.Parent = leaderstats
	local size = Instance.new("NumberValue")
	size.Name = "📏 Размер"
	size.Parent = leaderstats
	leaderstats.Parent = player

	local data = loadData(player)
	if not player.Parent then
		return
	end
	profiles[player] = data

	-- Найти свободный участок
	local plot
	for _, p in plots do
		if not p.owner then
			plot = p
			break
		end
	end
	if plot then
		plot.owner = player
		playerPlot[player] = plot;
		(plot.sign:FindFirstChild("Label") :: TextLabel).Text = "Участок: " .. player.DisplayName
	end

	-- Офлайн-доход
	if data.lastSeen > 0 then
		local away = math.min(os.time() - data.lastSeen, Config.OfflineMaxSeconds)
		local earned = math.floor(Config.Income(data.size, data.species, data.mutation) * away * Config.OfflineRate)
		if earned > 0 then
			data.coins += earned
			task.delay(4, notify, player, "Пока тебя не было, монстр заработал " .. Config.Short(earned) .. " 💰", Color3.fromRGB(255, 220, 80))
		end
	end

	syncStats(player)
	placeMonster(player)
	updateBeds(player)
	updateFoodPile(player)

	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		teleportHome(player)
	end)
	if player.Character then
		teleportHome(player)
	end

	if data.hatches == 0 then
		task.delay(3, notify, player, "Привет! Собери морковку на грядках и покорми своего монстра 🥕")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	saveData(player)
	local plot = playerPlot[player]
	if plot then
		plot.owner = nil
		resetPlot(plot)
	end
	if monsters[player] then
		monsters[player]:Destroy()
	end
	profiles[player] = nil
	playerPlot[player] = nil
	monsters[player] = nil
end)

game:BindToClose(function()
	if RunService:IsStudio() and not store then
		return
	end
	for _, player in Players:GetPlayers() do
		task.spawn(saveData, player)
	end
	task.wait(3)
end)

-- Каждую секунду: монеты и грядки
task.spawn(function()
	while true do
		task.wait(1)
		for player, data in profiles do
			data.coins += Config.Income(data.size, data.species, data.mutation)
			syncStats(player)
			updateBeds(player)
		end
	end
end)

-- Радужные монстры переливаются цветами
task.spawn(function()
	local hue = 0
	while true do
		task.wait(0.15)
		hue = (hue + 0.03) % 1
		for _, model in monsters do
			local body = model.PrimaryPart
			if body and body:GetAttribute("Rainbow") then
				local c = Color3.fromHSV(hue, 0.8, 1)
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") and d.Name ~= "Eye" and d.Name ~= "Pupil" and d.Name ~= "Mouth" then
						d.Color = c
					end
				end
			end
		end
	end
end)

-- Автосохранение раз в минуту
task.spawn(function()
	while true do
		task.wait(60)
		for player in profiles do
			task.spawn(saveData, player)
		end
	end
end)
