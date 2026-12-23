-- Иногда в Roblox Studio голова аватара не загружается
-- (модель головы не скачалась), и персонаж ходит без головы.
-- Этот скрипт проверяет голову и, если она пропала, просит сервер
-- поставить обычную классическую голову.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function headIsBroken(head: BasePart): boolean
	if head.Transparency >= 0.99 then
		return true
	end
	if head:IsA("MeshPart") then
		if head.MeshId == "" then
			return true
		end
		local failed = false
		ContentProvider:PreloadAsync({ head }, function(_, status)
			if status == Enum.AssetFetchStatus.Failure then
				failed = true
			end
		end)
		return failed
	end
	return false
end

local function check(char: Model)
	local head = char:WaitForChild("Head", 10)
	if not head or not head:IsA("BasePart") then
		return
	end
	if not player:HasAppearanceLoaded() then
		player.CharacterAppearanceLoaded:Wait()
	end
	task.wait(1)
	head = char:FindFirstChild("Head")
	if head and head:IsA("BasePart") and headIsBroken(head) then
		warn("[HeadFix] Голова аватара не загрузилась, ставлю классическую голову")
		remotes.FixHead:FireServer()
	end
end

player.CharacterAdded:Connect(check)
if player.Character then
	task.spawn(check, player.Character)
end
