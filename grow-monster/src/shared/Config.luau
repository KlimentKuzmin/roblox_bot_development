-- Все настройки игры в одном месте.
-- Меняй цифры здесь, чтобы сделать игру легче или сложнее.

local Config = {}

-- Стартовые значения для нового игрока
Config.StartCoins = 0
Config.StartSize = 1

-- Грядки
Config.BedsPerPlot = 8

-- Семена: чем дальше, тем дольше растёт и тем сытнее еда
Config.Seeds = {
	{ name = "Морковка",      growTime = 15,  food = 1,   cost = 0,     color = Color3.fromRGB(255, 140, 0) },
	{ name = "Яблоко",        growTime = 40,  food = 5,   cost = 150,   color = Color3.fromRGB(220, 30, 30) },
	{ name = "Арбуз",         growTime = 90,  food = 20,  cost = 1500,  color = Color3.fromRGB(40, 180, 60) },
	{ name = "Драконий фрукт", growTime = 180, food = 80,  cost = 15000, color = Color3.fromRGB(255, 50, 180) },
	{ name = "Звёздная ягода", growTime = 300, food = 300, cost = 120000, color = Color3.fromRGB(120, 200, 255) },
}

-- Виды монстров. mult = во сколько раз быстрее растёт и больше приносит монет
Config.Species = {
	{ id = "Blob",   name = "Слизень",  color = Color3.fromRGB(120, 220, 90),  mult = 1 },
	{ id = "Fluffy", name = "Пушистик", color = Color3.fromRGB(255, 180, 220), mult = 1.5 },
	{ id = "Rocky",  name = "Каменюка", color = Color3.fromRGB(140, 130, 120), mult = 2.5 },
	{ id = "Ghost",  name = "Призрак",  color = Color3.fromRGB(230, 230, 255), mult = 4 },
	{ id = "Dragon", name = "Дракон",   color = Color3.fromRGB(200, 40, 40),   mult = 8 },
	{ id = "Cosmo",  name = "Космозавр", color = Color3.fromRGB(60, 30, 140),  mult = 20 },
}

-- Яйца: цена и шансы видов (числа = вес, не обязательно сумма 100)
Config.Eggs = {
	{ id = "Basic",  name = "Обычное яйцо",     cost = 100,    color = Color3.fromRGB(240, 230, 200),
		chances = { Blob = 60, Fluffy = 35, Rocky = 5 } },
	{ id = "Rare",   name = "Редкое яйцо",      cost = 2500,   color = Color3.fromRGB(80, 160, 255),
		chances = { Fluffy = 40, Rocky = 45, Ghost = 14, Dragon = 1 } },
	{ id = "Legend", name = "Легендарное яйцо", cost = 50000,  color = Color3.fromRGB(255, 200, 40),
		chances = { Ghost = 55, Dragon = 40, Cosmo = 5 } },
	-- Донатное яйцо: покупается за Робуксы (Developer Product).
	-- robux — цена для надписи; настоящую цену ставят в панели Creator Dashboard.
	-- productId — номер продукта из Creator Dashboard (пока 0: в Studio яйцо выдаётся бесплатно для проверки).
	-- luck — во сколько раз чаще выпадают мутации.
	{ id = "Donate", name = "Донатное яйцо",     robux = 99, productId = 0, luck = 10,
		color = Color3.fromRGB(190, 80, 255),
		chances = { Ghost = 30, Dragon = 50, Cosmo = 20 } },
}

-- Мутации: шанс "1 из N", множитель силы
-- Проверяются сверху вниз, первая выпавшая побеждает
Config.Mutations = {
	{ id = "Cosmic",  name = "КОСМИЧЕСКИЙ", oneIn = 10000, mult = 100 },
	{ id = "Rainbow", name = "Радужный",    oneIn = 500,   mult = 15 },
	{ id = "Golden",  name = "Золотой",     oneIn = 100,   mult = 6 },
	{ id = "Fire",    name = "Огненный",    oneIn = 20,    mult = 2.5 },
}

-- Доход: монет в секунду = (Base + размер * PerSize) * множители
Config.IncomeBase = 1
Config.IncomePerSize = 0.5

-- Офлайн-доход: сколько максимум секунд считается, и какая доля дохода
Config.OfflineMaxSeconds = 2 * 60 * 60
Config.OfflineRate = 0.5

-- Ежедневная награда
Config.DailyCooldown = 20 * 60 * 60
Config.DailyRewardPerSize = 20
Config.DailyRewardMin = 200

-- Арена: сила монстра, награды и отдых между боями
Config.ArenaCooldown = 10 -- секунд между боями
Config.ArenaRewardMin = 50 -- минимум монет за победу
Config.ArenaBotRewardSeconds = 30 -- победа над ботом = доход за 30 секунд
Config.ArenaPvpRewardSeconds = 60 -- победа над игроком = доход за 60 секунд

function Config.Power(size: number, speciesId: string, mutationId: string?): number
	return math.sqrt(size + 4) * math.sqrt(Config.TotalMult(speciesId, mutationId)) * 10
end

-- Внешний вид: во сколько раз увеличивается модель монстра
function Config.VisualScale(size: number): number
	return math.clamp(1 + math.sqrt(size) * 0.25, 1, 40)
end

function Config.GetSeed(level: number)
	return Config.Seeds[math.clamp(level, 1, #Config.Seeds)]
end

function Config.GetSpecies(id: string)
	for _, s in Config.Species do
		if s.id == id then
			return s
		end
	end
	return Config.Species[1]
end

function Config.GetMutation(id: string?)
	if not id then
		return nil
	end
	for _, m in Config.Mutations do
		if m.id == id then
			return m
		end
	end
	return nil
end

function Config.GetEgg(id: string)
	for _, e in Config.Eggs do
		if e.id == id then
			return e
		end
	end
	return nil
end

function Config.TotalMult(speciesId: string, mutationId: string?): number
	local mult = Config.GetSpecies(speciesId).mult
	local mut = Config.GetMutation(mutationId)
	if mut then
		mult *= mut.mult
	end
	return mult
end

function Config.Income(size: number, speciesId: string, mutationId: string?): number
	return math.floor((Config.IncomeBase + size * Config.IncomePerSize) * Config.TotalMult(speciesId, mutationId))
end

-- Красивая запись больших чисел: 1500 -> 1.5K
function Config.Short(n: number): string
	local suffixes = { "", "K", "M", "B", "T", "Qa" }
	local i = 1
	while math.abs(n) >= 1000 and i < #suffixes do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n))
	end
	return string.format("%.1f%s", n, suffixes[i])
end

return Config
