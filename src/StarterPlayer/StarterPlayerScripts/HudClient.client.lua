-- HudClient.client.lua (LocalScript em StarterPlayerScripts)
-- HUD opaca e simples: barras HP/mana/XP, nivel, ouro, poderes com
-- recarga, escolha de heroi (tecla C) e inventario (tecla I).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("EudoraData"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ChooseHeroRemote = Remotes:WaitForChild("ChooseHero")
local AttackRemote = Remotes:WaitForChild("Attack")
local PowerRemote = Remotes:WaitForChild("Power")
local InventoryRemote = Remotes:WaitForChild("InventoryUpdate")
local ToastRemote = Remotes:WaitForChild("Toast")
local UseItemRemote = Remotes:WaitForChild("UseItem")

local gui = Instance.new("ScreenGui")
gui.Name = "EudoraHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local DARK = Color3.fromRGB(28, 26, 38)
local PANEL = Color3.fromRGB(40, 38, 56)
local WHITE = Color3.fromRGB(255, 255, 255)

local function frame(parent, name, pos, size, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color or PANEL
	f.BorderSizePixel = 0
	f.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = f
	return f
end

local function label(parent, text, pos, size, textSize, color)
	local l = Instance.new("TextLabel")
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = color or WHITE
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize or 16
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

local function bar(parent, y, color, text)
	local back = frame(parent, "BarBack", UDim2.new(0, 14, 0, y), UDim2.new(0, 280, 0, 20), DARK)
	local fill = frame(back, "Fill", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), color)
	local l = label(back, text, UDim2.new(0, 8, 0, 0), UDim2.new(1, -8, 1, 0), 14)
	return fill, l
end

-- painel principal (canto inferior esquerdo)
local main = frame(gui, "Main", UDim2.new(0, 16, 1, -196), UDim2.new(0, 308, 0, 180))
local heroLabel = label(main, "Francisco - Paladino", UDim2.new(0, 14, 0, 8), UDim2.new(1, -20, 0, 24), 19)
local levelLabel = label(main, "Nivel 1   Ouro 100", UDim2.new(0, 14, 0, 34), UDim2.new(1, -20, 0, 20), 15,
	Color3.fromRGB(255, 215, 110))
local hpFill, hpLabel = bar(main, 60, Color3.fromRGB(215, 60, 60), "HP")
local manaFill, manaLabel = bar(main, 88, Color3.fromRGB(70, 130, 255), "Mana")
local xpFill, xpLabel = bar(main, 116, Color3.fromRGB(150, 90, 255), "XP")
label(main, "C herois | I inventario | clique/Q ataca", UDim2.new(0, 14, 0, 146), UDim2.new(1, -20, 0, 18), 13,
	Color3.fromRGB(190, 190, 205))

-- barra de poderes (centro inferior)
local powerBar = frame(gui, "Powers", UDim2.new(0.5, -265, 1, -86), UDim2.new(0, 530, 0, 70))
local powerSlots = {}
for i = 1, 5 do
	local slot = frame(powerBar, "Slot" .. i, UDim2.new(0, 8 + (i - 1) * 104, 0, 8), UDim2.new(0, 96, 0, 54), DARK)
	local keyLabel = label(slot, "Q", UDim2.new(0, 6, 0, 2), UDim2.new(0, 30, 0, 20), 16,
		Color3.fromRGB(255, 215, 110))
	local nameLabel = label(slot, "Poder", UDim2.new(0, 6, 0, 24), UDim2.new(1, -10, 0, 28), 12)
	nameLabel.TextWrapped = true
	local cdLabel = label(slot, "", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), 22,
		Color3.fromRGB(255, 120, 120))
	cdLabel.TextXAlignment = Enum.TextXAlignment.Center
	powerSlots[i] = { Slot = slot, Key = keyLabel, Name = nameLabel, Cooldown = cdLabel, ReadyAt = 0 }
end

-- aviso (toast) no topo
local toastLabel = label(gui, "", UDim2.new(0.5, -300, 0, 26), UDim2.new(0, 600, 0, 34), 20,
	Color3.fromRGB(255, 230, 150))
toastLabel.TextXAlignment = Enum.TextXAlignment.Center
toastLabel.TextStrokeTransparency = 0.4
local questLabel = label(gui, "Missao: derrote os goblins no campo ao norte da praca",
	UDim2.new(0.5, -300, 0, 62), UDim2.new(0, 600, 0, 24), 15, Color3.fromRGB(210, 225, 255))
questLabel.TextXAlignment = Enum.TextXAlignment.Center
questLabel.TextStrokeTransparency = 0.4
local toastUntil = 0
ToastRemote.OnClientEvent:Connect(function(text)
	toastLabel.Text = text
	toastUntil = os.clock() + 3.5
end)

-- painel de herois (tecla C)
local heroPanel = frame(gui, "HeroPanel", UDim2.new(0.5, -320, 0.5, -230), UDim2.new(0, 640, 0, 460))
heroPanel.Visible = false
label(heroPanel, "Escolha seu heroi (C fecha)", UDim2.new(0, 20, 0, 14), UDim2.new(1, -40, 0, 30), 22)
local function closeButton(panel)
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.new(1, -46, 0, 10)
	btn.Size = UDim2.new(0, 36, 0, 36)
	btn.BackgroundColor3 = Color3.fromRGB(180, 50, 55)
	btn.BorderSizePixel = 0
	btn.Text = "X"
	btn.TextColor3 = WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 18
	btn.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)
	return btn
end
closeButton(heroPanel)
local heroButtons = {}
for i, hero in ipairs(Data.Heroes) do
	local col = (i - 1) % 3
	local row = math.floor((i - 1) / 3)
	local btn = Instance.new("TextButton")
	btn.Name = hero.Id
	btn.Position = UDim2.new(0, 20 + col * 205, 0, 60 + row * 185)
	btn.Size = UDim2.new(0, 190, 0, 170)
	btn.BackgroundColor3 = Color3.fromRGB(hero.Primary[1], hero.Primary[2], hero.Primary[3])
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = true
	btn.Parent = heroPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = btn
	local nameL = label(btn, hero.Name, UDim2.new(0, 10, 0, 10), UDim2.new(1, -20, 0, 28), 20)
	local classL = label(btn, hero.Class, UDim2.new(0, 10, 0, 40), UDim2.new(1, -20, 0, 22), 15)
	local statsL = label(btn, "HP " .. hero.MaxHealth .. "  Mana " .. hero.MaxMana .. "\nDano " .. hero.Damage,
		UDim2.new(0, 10, 0, 70), UDim2.new(1, -20, 0, 44), 14)
	local lockL = label(btn, "", UDim2.new(0, 10, 0, 126), UDim2.new(1, -20, 0, 30), 16,
		Color3.fromRGB(255, 120, 120))
	heroButtons[hero.Id] = { Button = btn, Lock = lockL, Hero = hero }
	btn.MouseButton1Click:Connect(function()
		ChooseHeroRemote:FireServer(hero.Id)
		heroPanel.Visible = false
	end)
end

-- inventario (tecla I ou Tab): grade de itens, clique usa/equipa
local invPanel = frame(gui, "Inventory", UDim2.new(1, -396, 0.5, -250), UDim2.new(0, 380, 0, 500))
invPanel.Visible = false
label(invPanel, "Inventario (I fecha)", UDim2.new(0, 16, 0, 12), UDim2.new(1, -70, 0, 28), 20)
closeButton(invPanel)
local invBonus = label(invPanel, "Bonus de dano: +0", UDim2.new(0, 16, 0, 44), UDim2.new(1, -32, 0, 22), 15,
	Color3.fromRGB(255, 215, 110))
label(invPanel, "Clique num item pra usar a pocao ou equipar/desequipar.",
	UDim2.new(0, 16, 0, 68), UDim2.new(1, -32, 0, 20), 13, Color3.fromRGB(190, 190, 205))
local invGrid = Instance.new("ScrollingFrame")
invGrid.Name = "Grid"
invGrid.Position = UDim2.new(0, 12, 0, 94)
invGrid.Size = UDim2.new(1, -24, 1, -106)
invGrid.BackgroundTransparency = 1
invGrid.BorderSizePixel = 0
invGrid.ScrollBarThickness = 6
invGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
invGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
invGrid.Parent = invPanel
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 168, 0, 74)
gridLayout.CellPadding = UDim2.new(0, 8, 0, 8)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = invGrid

local function renderInventory(items)
	for _, child in ipairs(invGrid:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	if #items == 0 then
		local empty = Instance.new("TextButton")
		empty.Size = UDim2.new(0, 168, 0, 74)
		empty.BackgroundColor3 = DARK
		empty.BorderSizePixel = 0
		empty.Text = "Nenhum item ainda. Mate monstros e pegue os orbes coloridos!"
		empty.TextColor3 = WHITE
		empty.Font = Enum.Font.GothamBold
		empty.TextSize = 13
		empty.TextWrapped = true
		empty.Parent = invGrid
		return
	end
	for i, item in ipairs(items) do
		local btn = Instance.new("TextButton")
		btn.Name = "Item" .. i
		btn.LayoutOrder = i
		btn.BackgroundColor3 = DARK
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.AutoButtonColor = true
		btn.Parent = invGrid
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn
		local rarityColor = item.Color and Color3.fromRGB(item.Color[1], item.Color[2], item.Color[3])
			or Color3.fromRGB(200, 200, 200)
		local stripe = frame(btn, "Stripe", UDim2.new(0, 0, 0, 0), UDim2.new(0, 8, 1, 0), rarityColor)
		stripe.ZIndex = 2
		local title = item.Name
		if item.Count and item.Count > 1 then
			title = title .. " x" .. item.Count
		end
		label(btn, title, UDim2.new(0, 14, 0, 6), UDim2.new(1, -20, 0, 34), 14).TextWrapped = true
		local detail
		if item.Kind == "potion" then
			detail = "Clique: cura 50% do HP"
		elseif item.Kind == "mana" then
			detail = "Clique: enche a mana"
		else
			detail = "+" .. (item.Bonus or 0) .. " dano" .. (item.Equipped and "  [EQUIPADO]" or "  [clique equipa]")
		end
		label(btn, detail, UDim2.new(0, 14, 0, 42), UDim2.new(1, -20, 0, 26), 12, rarityColor).TextWrapped = true
		local index = i
		btn.MouseButton1Click:Connect(function()
			UseItemRemote:FireServer(index)
		end)
	end
end

InventoryRemote.OnClientEvent:Connect(renderInventory)

-- botoes na tela (ajuda no celular)
local function screenButton(text, x)
	local btn = Instance.new("TextButton")
	btn.Position = UDim2.new(1, x, 0, 16)
	btn.Size = UDim2.new(0, 110, 0, 44)
	btn.BackgroundColor3 = PANEL
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = WHITE
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 16
	btn.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	return btn
end
screenButton("Herois (C)", -126).MouseButton1Click:Connect(function()
	heroPanel.Visible = not heroPanel.Visible
end)
screenButton("Itens (I)", -246).MouseButton1Click:Connect(function()
	invPanel.Visible = not invPanel.Visible
end)

-- entrada: ataque e poderes
local KEY_TO_POWER = {
	[Enum.KeyCode.Q] = 1, [Enum.KeyCode.E] = 2, [Enum.KeyCode.R] = 3,
	[Enum.KeyCode.F] = 4, [Enum.KeyCode.G] = 5,
}

local function currentHero()
	return Data.HeroById[player:GetAttribute("HeroId") or "francisco"]
end

local function tryPower(index)
	local hero = currentHero()
	local power = hero and hero.Powers[index]
	if not power then
		return
	end
	local slot = powerSlots[index]
	if os.clock() < slot.ReadyAt then
		return
	end
	slot.ReadyAt = os.clock() + power.Cooldown
	if index == 1 then
		AttackRemote:FireServer()
	else
		PowerRemote:FireServer(index)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.C then
		heroPanel.Visible = not heroPanel.Visible
		return
	elseif input.KeyCode == Enum.KeyCode.I or input.KeyCode == Enum.KeyCode.Tab then
		invPanel.Visible = not invPanel.Visible
		return
	end
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		tryPower(1)
		return
	end
	if KEY_TO_POWER[input.KeyCode] then
		tryPower(KEY_TO_POWER[input.KeyCode])
	end
end)

-- atualizacao da HUD
RunService.RenderStepped:Connect(function()
	local hero = currentHero()
	local level = player:GetAttribute("Level") or 1
	local xp = player:GetAttribute("XP") or 0
	local gold = player:GetAttribute("Gold") or 0
	local mana = player:GetAttribute("Mana") or 0
	local maxMana = player:GetAttribute("MaxMana") or 1
	if hero then
		heroLabel.Text = hero.Name .. " - " .. hero.Class
		for i, power in ipairs(hero.Powers) do
			local slot = powerSlots[i]
			slot.Key.Text = power.Key
			slot.Name.Text = power.Name
			local left = slot.ReadyAt - os.clock()
			slot.Cooldown.Text = left > 0.05 and string.format("%.1f", left) or ""
			slot.Slot.BackgroundColor3 = mana >= power.Mana and DARK or Color3.fromRGB(70, 35, 45)
		end
	end
	levelLabel.Text = "Nivel " .. level .. "    Ouro " .. gold
	manaFill.Size = UDim2.new(math.clamp(mana / maxMana, 0, 1), 0, 1, 0)
	manaLabel.Text = "Mana " .. math.floor(mana) .. "/" .. maxMana
	local xpNeed = Data.XPForLevel(level)
	xpFill.Size = UDim2.new(math.clamp(xp / xpNeed, 0, 1), 0, 1, 0)
	xpLabel.Text = "XP " .. xp .. "/" .. xpNeed
	invBonus.Text = "Bonus de dano: +" .. (player:GetAttribute("BonusDamage") or 0)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		hpFill.Size = UDim2.new(math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1), 0, 1, 0)
		hpLabel.Text = "HP " .. math.ceil(humanoid.Health) .. "/" .. humanoid.MaxHealth
	end
	for _, entry in pairs(heroButtons) do
		local locked = level < entry.Hero.UnlockLevel
		entry.Lock.Text = locked and ("Bloqueado - nivel " .. entry.Hero.UnlockLevel) or "Liberado"
		entry.Button.BackgroundTransparency = locked and 0.45 or 0
	end
	if os.clock() > toastUntil then
		toastLabel.Text = ""
	end
end)
