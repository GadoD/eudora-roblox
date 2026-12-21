-- GameServer.server.lua (Script em ServerScriptService)
-- Servidor da Eudora no Roblox: herois, combate, monstros, ondas,
-- portais, drops, XP/nivel, ouro, inventario e ciclo dia/noite.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage:WaitForChild("EudoraData"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ChooseHeroRemote = Remotes:WaitForChild("ChooseHero")
local AttackRemote = Remotes:WaitForChild("Attack")
local PowerRemote = Remotes:WaitForChild("Power")
local InventoryRemote = Remotes:WaitForChild("InventoryUpdate")
local ToastRemote = Remotes:WaitForChild("Toast")

local FOUNTAIN = Vector3.new(0, 6, 14)
local VILLAGE_FIELD = Vector3.new(0, 4, -95)

local playerState = {} -- [player] = { HeroId, Cooldowns={}, Items={}, BonusDamage=0, PortalDebounce=0 }
local monsters = {}    -- [model] = { Humanoid, Root, Damage, XP, Gold, IslandId, Kind, LastHitBy, Home }
local islandState = {} -- [islandId] = { Kills=0, Phase="monsters"|"miniboss"|"boss"|"done" }

for _, island in ipairs(Data.Islands) do
	islandState[island.Id] = { Kills = 0, Phase = "monsters" }
end

local function colorOf(rgb)
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function toast(player, text)
	ToastRemote:FireClient(player, text)
end

----------------------------------------------------------------------
-- Jogador: atributos (nivel, XP, ouro, mana) e estado
----------------------------------------------------------------------
local function setupPlayer(player)
	player:SetAttribute("Level", 1)
	player:SetAttribute("XP", 0)
	player:SetAttribute("Gold", 100)
	player:SetAttribute("Mana", 80)
	player:SetAttribute("MaxMana", 80)
	player:SetAttribute("HeroId", "francisco")
	player:SetAttribute("BonusDamage", 0)
	playerState[player] = {
		HeroId = "francisco",
		Cooldowns = {},
		Items = {},
		BonusDamage = 0,
		PortalDebounce = 0,
	}
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local level = Instance.new("IntValue")
	level.Name = "Nivel"
	level.Value = 1
	level.Parent = leaderstats
	local gold = Instance.new("IntValue")
	gold.Name = "Ouro"
	gold.Value = 100
	gold.Parent = leaderstats
	leaderstats.Parent = player
end

local function syncLeaderstats(player)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Nivel.Value = player:GetAttribute("Level")
		ls.Ouro.Value = player:GetAttribute("Gold")
	end
end

local function gainXP(player, amount)
	local level = player:GetAttribute("Level")
	local xp = player:GetAttribute("XP") + amount
	while xp >= Data.XPForLevel(level) do
		xp = xp - Data.XPForLevel(level)
		level = level + 1
		toast(player, "Nivel " .. level .. "!")
		for _, hero in ipairs(Data.Heroes) do
			if hero.UnlockLevel == level then
				toast(player, "Novo heroi desbloqueado: " .. hero.Name .. " (tecla C)")
			end
		end
		local char = player.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = hum.MaxHealth
			end
		end
	end
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", xp)
	syncLeaderstats(player)
end

local function gainGold(player, amount)
	player:SetAttribute("Gold", player:GetAttribute("Gold") + amount)
	syncLeaderstats(player)
end

----------------------------------------------------------------------
-- Aparencia do heroi (morph simples: cores + acessorio + nome)
----------------------------------------------------------------------
local function clearAccessories(character)
	for _, obj in ipairs(character:GetChildren()) do
		if obj:GetAttribute("EudoraAccessory") then
			obj:Destroy()
		end
	end
	local head = character:FindFirstChild("Head")
	if head then
		local tag = head:FindFirstChild("HeroTag")
		if tag then
			tag:Destroy()
		end
	end
end

local function weldPart(character, basePart, name, size, offset, color, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.Massless = true
	if shape then
		part.Shape = shape
	end
	part:SetAttribute("EudoraAccessory", true)
	part.CFrame = basePart.CFrame * offset
	part.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = basePart
	weld.Part1 = part
	weld.Parent = part
	return part
end

local function applyHero(player)
	local state = playerState[player]
	local hero = Data.HeroById[state.HeroId]
	local character = player.Character
	if not character or not hero then
		return
	end
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid then
		return
	end
	clearAccessories(character)
	-- cores do corpo (funciona em R6 e R15)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			local n = part.Name
			if n == "Head" then
				part.Color = Color3.fromRGB(245, 205, 170)
			elseif string.find(n, "Leg") or string.find(n, "Foot") then
				part.Color = colorOf(hero.Secondary)
			elseif n ~= "HumanoidRootPart" then
				part.Color = colorOf(hero.Primary)
			end
		end
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local head = character:FindFirstChild("Head")
	if hero.Accessory == "cape" and torso then
		weldPart(character, torso, "Capa", Vector3.new(1.9, 3.4, 0.15),
			CFrame.new(0, -0.7, 0.65) * CFrame.Angles(math.rad(8), 0, 0), colorOf(hero.AccessoryColor))
	elseif hero.Accessory == "bandana" and head then
		weldPart(character, head, "Bandana", Vector3.new(1.25, 0.45, 1.25),
			CFrame.new(0, 0.35, 0), colorOf(hero.AccessoryColor))
	elseif hero.Accessory == "scarf" and torso then
		weldPart(character, torso, "Lenco", Vector3.new(1.5, 0.5, 1.1),
			CFrame.new(0, 0.85, 0), colorOf(hero.AccessoryColor))
		weldPart(character, torso, "LencoCauda", Vector3.new(0.5, 2.2, 0.12),
			CFrame.new(0.45, -0.4, 0.6) * CFrame.Angles(math.rad(10), 0, math.rad(-6)), colorOf(hero.AccessoryColor))
	elseif hero.Accessory == "circlet" and head then
		weldPart(character, head, "Diadema", Vector3.new(1.2, 0.22, 1.2),
			CFrame.new(0, 0.42, 0), colorOf(hero.AccessoryColor))
		weldPart(character, head, "Gema", Vector3.new(0.35, 0.35, 0.35),
			CFrame.new(0, 0.42, -0.62), colorOf(hero.Accent), Enum.PartType.Ball)
	end
	-- etiqueta com nome do heroi
	if head then
		local gui = Instance.new("BillboardGui")
		gui.Name = "HeroTag"
		gui.Size = UDim2.new(0, 160, 0, 36)
		gui.StudsOffset = Vector3.new(0, 2.2, 0)
		gui.AlwaysOnTop = true
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = hero.Name .. " - " .. hero.Class
		label.TextColor3 = colorOf(hero.Accent)
		label.TextStrokeTransparency = 0.4
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.Parent = gui
		gui.Parent = head
	end
	-- atributos de combate
	local levelBonus = (player:GetAttribute("Level") - 1) * 6
	humanoid.MaxHealth = hero.MaxHealth + levelBonus
	humanoid.Health = humanoid.MaxHealth
	humanoid.WalkSpeed = hero.WalkSpeed
	player:SetAttribute("MaxMana", hero.MaxMana)
	player:SetAttribute("Mana", hero.MaxMana)
	player:SetAttribute("HeroId", hero.Id)
end

ChooseHeroRemote.OnServerEvent:Connect(function(player, heroId)
	local hero = Data.HeroById[heroId]
	if not hero then
		return
	end
	if player:GetAttribute("Level") < hero.UnlockLevel then
		toast(player, hero.Name .. " desbloqueia no nivel " .. hero.UnlockLevel)
		return
	end
	playerState[player].HeroId = heroId
	applyHero(player)
	toast(player, "Voce agora e " .. hero.Name .. " (" .. hero.Class .. ")")
end)

----------------------------------------------------------------------
-- Efeitos e dano
----------------------------------------------------------------------
local function effectSphere(position, radius, color)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1, 1, 1)
	part.Position = position
	part.Color = color
	part.Transparency = 0.35
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Material = Enum.Material.Neon
	part.Parent = Workspace
	local tween = TweenService:Create(part, TweenInfo.new(0.45), {
		Size = Vector3.new(radius * 2, radius * 2, radius * 2),
		Transparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		part:Destroy()
	end)
end

local function damageMonster(model, amount, attacker)
	local info = monsters[model]
	if not info or info.Humanoid.Health <= 0 then
		return
	end
	info.LastHitBy = attacker
	info.Humanoid:TakeDamage(amount)
end

local function aoeDamage(player, center, radius, amount)
	for model, info in pairs(monsters) do
		if info.Root and (info.Root.Position - center).Magnitude <= radius then
			damageMonster(model, amount, player)
		end
	end
end

local function fireProjectile(player, hero, damage, speed, color, size)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(size, size, size)
	part.Color = color
	part.Material = Enum.Material.Neon
	part.CanCollide = false
	part.Anchored = false
	part.Massless = true
	part.CFrame = root.CFrame * CFrame.new(0, 0.5, -2)
	part.AssemblyLinearVelocity = root.CFrame.LookVector * speed
	part.Parent = Workspace
	local hit = false
	part.Touched:Connect(function(other)
		if hit then
			return
		end
		local model = other:FindFirstAncestorOfClass("Model")
		if model and monsters[model] then
			hit = true
			damageMonster(model, damage, player)
			effectSphere(part.Position, 3, color)
			part:Destroy()
		end
	end)
	task.delay(2.5, function()
		if part.Parent then
			part:Destroy()
		end
	end)
end

local function heroDamage(player, hero, mult)
	local levelBonus = 1 + (player:GetAttribute("Level") - 1) * 0.08
	return (hero.Damage + playerState[player].BonusDamage) * mult * levelBonus
end

local function usePower(player, powerIndex)
	local state = playerState[player]
	local hero = Data.HeroById[state.HeroId]
	local power = hero and hero.Powers[powerIndex]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not power or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	if (state.Cooldowns[power.Key] or 0) > now then
		return
	end
	local mana = player:GetAttribute("Mana")
	if mana < power.Mana then
		toast(player, "Mana insuficiente para " .. power.Name)
		return
	end
	state.Cooldowns[power.Key] = now + power.Cooldown
	player:SetAttribute("Mana", mana - power.Mana)
	local damage = heroDamage(player, hero, power.DamageMult)
	local color = colorOf(hero.Accent)

	if power.Kind == "melee" then
		local center = root.Position + root.CFrame.LookVector * 4
		effectSphere(center, 4, color)
		aoeDamage(player, center, 6, damage)
	elseif power.Kind == "projectile" then
		fireProjectile(player, hero, damage, 90, color, 1.1)
	elseif power.Kind == "burst" then
		for i = 1, 3 do
			task.delay((i - 1) * 0.15, function()
				fireProjectile(player, hero, damage / 2, 95, color, 0.9)
			end)
		end
	elseif power.Kind == "aoe" then
		effectSphere(root.Position, 11, color)
		aoeDamage(player, root.Position, 12, damage)
	elseif power.Kind == "heal" then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.35)
		effectSphere(root.Position, 5, Color3.fromRGB(120, 255, 160))
	elseif power.Kind == "drain" then
		effectSphere(root.Position, 10, color)
		local before = 0
		for model, info in pairs(monsters) do
			if info.Root and (info.Root.Position - root.Position).Magnitude <= 12 then
				before = before + 1
				damageMonster(model, damage, player)
			end
		end
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + before * 12)
	elseif power.Kind == "dash" then
		root.CFrame = root.CFrame + root.CFrame.LookVector * 18
		effectSphere(root.Position, 4, color)
		aoeDamage(player, root.Position, 7, damage)
	elseif power.Kind == "signature" then
		effectSphere(root.Position, 20, color)
		aoeDamage(player, root.Position, 22, damage)
		for i = 1, 5 do
			task.delay(i * 0.12, function()
				fireProjectile(player, hero, damage / 3, 80, color, 1.4)
			end)
		end
		toast(player, power.Name .. "!")
	end
end

AttackRemote.OnServerEvent:Connect(function(player)
	usePower(player, 1)
end)

PowerRemote.OnServerEvent:Connect(function(player, powerIndex)
	if type(powerIndex) == "number" and powerIndex >= 1 and powerIndex <= 5 then
		usePower(player, powerIndex)
	end
end)

----------------------------------------------------------------------
-- Drops e inventario
----------------------------------------------------------------------
local function rollRarity(boss)
	if boss then
		return Data.Rarities[5]
	end
	local roll = math.random()
	local acc = 0
	for _, rarity in ipairs(Data.Rarities) do
		acc = acc + rarity.Chance
		if roll <= acc then
			return rarity
		end
	end
	return Data.Rarities[1]
end

local function dropItem(position, boss)
	local rarity = rollRarity(boss)
	local itemName = Data.ItemNames[math.random(1, #Data.ItemNames)] .. " " .. rarity.Name
	local orb = Instance.new("Part")
	orb.Name = "Drop"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(1.4, 1.4, 1.4)
	orb.Position = position + Vector3.new(0, 2, 0)
	orb.Color = colorOf(rarity.Color)
	orb.Material = Enum.Material.Neon
	orb.Anchored = true
	orb.CanCollide = false
	orb.Parent = Workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 140, 0, 30)
	gui.StudsOffset = Vector3.new(0, 2, 0)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = itemName
	label.TextColor3 = colorOf(rarity.Color)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui
	gui.Parent = orb
	local taken = false
	orb.Touched:Connect(function(other)
		if taken then
			return
		end
		local player = Players:GetPlayerFromCharacter(other:FindFirstAncestorOfClass("Model"))
		if not player then
			return
		end
		taken = true
		local state = playerState[player]
		table.insert(state.Items, { Name = itemName, Bonus = rarity.BonusDamage })
		state.BonusDamage = state.BonusDamage + rarity.BonusDamage
		player:SetAttribute("BonusDamage", state.BonusDamage)
		InventoryRemote:FireClient(player, state.Items)
		toast(player, "Pegou " .. itemName .. " (+" .. rarity.BonusDamage .. " dano)")
		orb:Destroy()
	end)
	task.delay(60, function()
		if orb.Parent then
			orb:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- Monstros
----------------------------------------------------------------------
local onIslandKill -- definido abaixo (ondas)

local function makeMonster(name, position, color, hp, damage, xp, gold, scale, islandId, kind)
	local model = Instance.new("Model")
	model.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2.2 * scale, 2.6 * scale, 1.4 * scale)
	root.Color = color
	root.Material = Enum.Material.SmoothPlastic
	root.Position = position
	root.Parent = model
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.5 * scale, 1.5 * scale, 1.5 * scale)
	head.Color = color
	head.Material = Enum.Material.SmoothPlastic
	head.CanCollide = false
	head.CFrame = root.CFrame * CFrame.new(0, 2.1 * scale, 0)
	head.Parent = model
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = head
	-- olhos brilhantes
	for _, side in ipairs({ -0.35, 0.35 }) do
		local eye = Instance.new("Part")
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.28 * scale, 0.28 * scale, 0.28 * scale)
		eye.Color = Color3.fromRGB(255, 60, 60)
		eye.Material = Enum.Material.Neon
		eye.CanCollide = false
		eye.CFrame = head.CFrame * CFrame.new(side * scale, 0.1 * scale, -0.65 * scale)
		eye.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = eye
		w.Parent = eye
	end
	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = hp
	humanoid.Health = hp
	humanoid.WalkSpeed = 10 + scale * 2
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model
	model.PrimaryPart = root
	-- barra de HP
	local gui = Instance.new("BillboardGui")
	gui.Name = "HPBar"
	gui.Size = UDim2.new(0, 150, 0, 40)
	gui.StudsOffset = Vector3.new(0, 3.6 * scale, 0)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.new(1, 0, 0.55, 0)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.3
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Position = UDim2.new(0.1, 0, 0.6, 0)
	back.Size = UDim2.new(0.8, 0, 0.28, 0)
	back.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(220, 60, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = head
	humanoid.HealthChanged:Connect(function(health)
		fill.Size = UDim2.new(math.clamp(health / hp, 0, 1), 0, 1, 0)
	end)
	model.Parent = Workspace
	local info = {
		Humanoid = humanoid, Root = root, Damage = damage, XP = xp, Gold = gold,
		IslandId = islandId, Kind = kind, LastHitBy = nil, Home = position, AttackCooldown = 0,
	}
	monsters[model] = info
	humanoid.Died:Connect(function()
		monsters[model] = nil
		local killer = info.LastHitBy
		if killer and killer.Parent then
			gainXP(killer, xp)
			gainGold(killer, gold)
			toast(killer, "+" .. xp .. " XP  +" .. gold .. " ouro")
		end
		if math.random() < 0.45 or kind ~= "monster" then
			dropItem(root.Position, kind == "boss")
		end
		if islandId then
			onIslandKill(islandId, kind, killer)
		end
		task.delay(1.5, function()
			model:Destroy()
		end)
	end)
	return model
end

local function nearestPlayer(position, maxDist)
	local best, bestDist = nil, maxDist
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local dist = (root.Position - position).Magnitude
			if dist < bestDist then
				best, bestDist = player, dist
			end
		end
	end
	return best, bestDist
end

-- IA simples: persegue e ataca
task.spawn(function()
	while true do
		task.wait(0.25)
		for model, info in pairs(monsters) do
			if info.Humanoid.Health > 0 and info.Root.Parent then
				local player, dist = nearestPlayer(info.Root.Position, 90)
				if player then
					local target = player.Character.HumanoidRootPart.Position
					info.Humanoid:MoveTo(target)
					if dist < 6 and os.clock() >= info.AttackCooldown then
						info.AttackCooldown = os.clock() + 1.1
						local hum = player.Character:FindFirstChildOfClass("Humanoid")
						if hum then
							hum:TakeDamage(info.Damage)
						end
					end
				else
					info.Humanoid:MoveTo(info.Home)
				end
			end
		end
	end
end)

----------------------------------------------------------------------
-- Ondas das ilhas: monstros -> mini-chefe -> chefao
----------------------------------------------------------------------
local KILLS_FOR_MINIBOSS = 8

local function islandById(id)
	for _, island in ipairs(Data.Islands) do
		if island.Id == id then
			return island
		end
	end
	return nil
end

local function spawnIslandMonster(island, kind)
	local center = Vector3.new(island.Center[1], island.Center[2], island.Center[3])
	local offset = Vector3.new(math.random(-35, 35), 4, math.random(-35, 35))
	if kind == "miniboss" then
		makeMonster(island.MiniBossName, center + Vector3.new(0, 5, -20), colorOf(island.MonsterColor),
			island.BaseHP * 6, island.BaseDamage * 1.8, island.XP * 5, island.Gold * 5, 1.7, island.Id, "miniboss")
	elseif kind == "boss" then
		makeMonster(island.BossName, center + Vector3.new(0, 6, -25), colorOf(island.MonsterColor),
			island.BaseHP * 16, island.BaseDamage * 2.6, island.XP * 14, island.Gold * 14, 2.4, island.Id, "boss")
	else
		makeMonster(island.MonsterName, center + offset, colorOf(island.MonsterColor),
			island.BaseHP, island.BaseDamage, island.XP, island.Gold, 1, island.Id, "monster")
	end
end

onIslandKill = function(islandId, kind, killer)
	local island = islandById(islandId)
	local state = islandState[islandId]
	if not island or not state then
		return
	end
	if kind == "monster" and state.Phase == "monsters" then
		state.Kills = state.Kills + 1
		if state.Kills >= KILLS_FOR_MINIBOSS then
			state.Phase = "miniboss"
			spawnIslandMonster(island, "miniboss")
			if killer then
				toast(killer, "Mini-chefe apareceu: " .. island.MiniBossName .. "!")
			end
		else
			spawnIslandMonster(island, "monster")
		end
	elseif kind == "miniboss" then
		state.Phase = "boss"
		spawnIslandMonster(island, "boss")
		if killer then
			toast(killer, "CHEFÃO: " .. island.BossName .. "!")
		end
	elseif kind == "boss" then
		state.Phase = "monsters"
		state.Kills = 0
		if killer then
			toast(killer, "Ilha limpa! As ondas recomecam...")
		end
		for _ = 1, 5 do
			spawnIslandMonster(island, "monster")
		end
	end
end

-- monstros iniciais: campo da vila + cada ilha
local function spawnVillageMonster()
	local offset = Vector3.new(math.random(-45, 45), 4, math.random(-25, 25))
	makeMonster("Goblin da Vila", VILLAGE_FIELD + offset, Color3.fromRGB(95, 160, 80),
		55, 6, 26, 16, 1, nil, "monster")
end

for _ = 1, 6 do
	spawnVillageMonster()
end
for _, island in ipairs(Data.Islands) do
	for _ = 1, 5 do
		spawnIslandMonster(island, "monster")
	end
end
-- reposicao no campo da vila
task.spawn(function()
	while true do
		task.wait(12)
		local count = 0
		for _, info in pairs(monsters) do
			if not info.IslandId then
				count = count + 1
			end
		end
		if count < 6 then
			spawnVillageMonster()
		end
	end
end)

----------------------------------------------------------------------
-- Portais (Parts nomeadas no mapa: PortalGelo, PortalVulcao, PortalSombria, PortalVoltar)
----------------------------------------------------------------------
local PORTALS = {
	PortalGelo = { Dest = Vector3.new(600, 8, 38), Label = "Ilha do Gelo - mate 8 monstros p/ chamar o mini-chefe" },
	PortalVulcao = { Dest = Vector3.new(1200, 8, 38), Label = "Ilha do Vulcao - mate 8 monstros p/ chamar o mini-chefe" },
	PortalSombria = { Dest = Vector3.new(1800, 8, 38), Label = "Ilha Sombria - mate 8 monstros p/ chamar o mini-chefe" },
	PortalVoltar = { Dest = FOUNTAIN, Label = "Vila do Paulo" },
}

local function hookPortals()
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") and PORTALS[obj.Name] then
			local info = PORTALS[obj.Name]
			obj.Touched:Connect(function(other)
				local player = Players:GetPlayerFromCharacter(other:FindFirstAncestorOfClass("Model"))
				if not player then
					return
				end
				local state = playerState[player]
				if not state or os.clock() < state.PortalDebounce then
					return
				end
				state.PortalDebounce = os.clock() + 2
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root then
					root.CFrame = CFrame.new(info.Dest)
					toast(player, info.Label)
				end
			end)
		end
	end
end
hookPortals()

----------------------------------------------------------------------
-- Regeneracao de mana + ciclo dia/noite
----------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, player in ipairs(Players:GetPlayers()) do
			local mana = player:GetAttribute("Mana")
			local maxMana = player:GetAttribute("MaxMana")
			if mana and maxMana and mana < maxMana then
				player:SetAttribute("Mana", math.min(maxMana, mana + 4))
			end
		end
	end
end)

Lighting.ClockTime = 16.5
task.spawn(function()
	while true do
		task.wait(2)
		Lighting.ClockTime = (Lighting.ClockTime + 0.02) % 24
	end
end)

----------------------------------------------------------------------
-- Entrada / respawn
----------------------------------------------------------------------
Players.PlayerAdded:Connect(function(player)
	setupPlayer(player)
	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root then
			root.CFrame = CFrame.new(FOUNTAIN)
		end
		task.wait(0.2)
		applyHero(player)
		InventoryRemote:FireClient(player, playerState[player].Items)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerState[player] = nil
end)

print("[Eudora] Servidor iniciado: herois, ondas, portais e drops ativos.")
