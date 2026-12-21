-- AssetsGratis.server.lua (Script em ServerScriptService)
-- Eudora Roblox v3: busca modelos GRATUITOS da Creator Store do Roblox
-- (InsertService:GetFreeModelsAsync) e coloca nos pontos de decoracao
-- da vila. A vila procedural ja vem completa no mapa; estes assets sao
-- um EXTRA. Se a busca/carga falhar (sem internet, asset bloqueado ou
-- a opcao de seguranca desligada), o jogo continua normal, sem erro.
--
-- SEGURANCA (obrigatorio): modelo gratis pode trazer script escondido
-- (backdoor). Por isso, ANTES de o modelo entrar no Workspace, este
-- script apaga TODOS os Script/LocalScript/ModuleScript, RemoteEvent,
-- RemoteFunction, PackageLink, Sound e guias interativas de dentro dele,
-- ancora as pecas e so entao posiciona. Nada de codigo de terceiros roda.
--
-- Se os assets nao aparecerem no Studio: abra Home > Game Settings >
-- Security e ligue "Allow Loading Third Party Assets" (permitir carregar
-- assets de terceiros). Sem isso, o Roblox bloqueia a carga e so a vila
-- procedural aparece (o jogo funciona do mesmo jeito).

local InsertService = game:GetService("InsertService")
local AssetService = game:GetService("AssetService")
local Workspace = game:GetService("Workspace")

local MAX_MODELOS = 36 -- teto pra nao pesar o jogo
local carregados = 0
local removidosScripts = 0

-- Cada item: termo de busca (ingles acha mais), posicao, rotacao Y (graus),
-- altura alvo em studs (o modelo e escalado pra caber), nome na cena.
-- Posicoes pensadas pra NAO tapar rua, praca, fonte nem portais.
local SLOTS = {
	-- casas extras nas bordas da vila
	{ "medieval house", Vector3.new(-128, 0, -42), 90, 22, "CasaGratis1" },
	{ "medieval house", Vector3.new(128, 0, -42), -90, 22, "CasaGratis2" },
	{ "cottage house", Vector3.new(-128, 0, 52), 90, 18, "CasaGratis3" },
	{ "cottage house", Vector3.new(104, 0, 112), 180, 18, "CasaGratis4" },
	{ "blacksmith", Vector3.new(-104, 0, 112), 180, 18, "FerrariaGratis" },
	{ "windmill", Vector3.new(132, 0, -96), -35, 34, "MoinhoGratis" },
	{ "church", Vector3.new(-132, 0, -96), 35, 30, "IgrejaGratis" },
	{ "castle tower", Vector3.new(-150, 0, 124), 45, 34, "TorreGratis1" },
	{ "castle tower", Vector3.new(150, 0, 124), -45, 34, "TorreGratis2" },
	-- mercado e praca
	{ "market stall", Vector3.new(-42, 0, 42), 45, 10, "BarracaGratis1" },
	{ "market stall", Vector3.new(42, 0, 42), -45, 10, "BarracaGratis2" },
	{ "market stall", Vector3.new(-42, 0, -42), 135, 10, "BarracaGratis3" },
	{ "fountain", Vector3.new(26, 0, 124), 0, 9, "FonteSulGratis" },
	{ "well", Vector3.new(34, 0, -34), 0, 8, "PocoGratis" },
	{ "bench", Vector3.new(-24, 0, 24), 45, 4, "BancoGratis1" },
	{ "bench", Vector3.new(24, 0, 24), -45, 4, "BancoGratis2" },
	{ "cart", Vector3.new(-58, 0, 14), 90, 7, "CarrocaGratis" },
	{ "barrel", Vector3.new(52, 0, 34), 0, 4, "BarrilGratis1" },
	{ "crate", Vector3.new(-52, 0, 34), 20, 4, "CaixaGratis1" },
	{ "street lamp", Vector3.new(-14, 0, -34), 0, 11, "LampiaoGratis1" },
	{ "street lamp", Vector3.new(14, 0, 34), 0, 11, "LampiaoGratis2" },
	{ "banner flag", Vector3.new(-16, 0, 108), 0, 12, "Estandarte1" },
	{ "banner flag", Vector3.new(16, 0, 108), 0, 12, "Estandarte2" },
	-- natureza
	{ "low poly tree", Vector3.new(-86, 0, -18), 0, 16, "ArvoreGratis1" },
	{ "low poly tree", Vector3.new(86, 0, 62), 40, 16, "ArvoreGratis2" },
	{ "pine tree", Vector3.new(-96, 0, 84), 0, 18, "PinheiroGratis1" },
	{ "pine tree", Vector3.new(96, 0, -70), 70, 18, "PinheiroGratis2" },
	{ "bush", Vector3.new(-30, 0, 58), 0, 4, "ArbustoGratis1" },
	{ "bush", Vector3.new(30, 0, -58), 0, 4, "ArbustoGratis2" },
	{ "rock", Vector3.new(-66, 0, -48), 30, 6, "PedraGratis1" },
	{ "rock", Vector3.new(66, 0, 84), 80, 6, "PedraGratis2" },
	{ "farm", Vector3.new(116, 0, 120), 180, 16, "FazendaGratis" },
	{ "bridge", Vector3.new(152, 0, -72), 90, 12, "PonteGratis" },
	{ "portal", Vector3.new(-52, 0, 124), 0, 14, "PortalDecorGratis" },
	{ "statue", Vector3.new(58, 0, -58), -45, 12, "EstatuaGratis" },
}

local pasta = Workspace:FindFirstChild("AssetsGratis")
if not pasta then
	pasta = Instance.new("Folder")
	pasta.Name = "AssetsGratis"
	pasta.Parent = Workspace
end

-- Apaga qualquer codigo/objeto perigoso de dentro do modelo carregado.
-- Roda com o modelo ainda FORA do Workspace: nenhum script chega a rodar.
local function sanitizar(modelo)
	for _, desc in ipairs(modelo:GetDescendants()) do
		if desc:IsA("LuaSourceContainer") -- Script, LocalScript, ModuleScript
			or desc:IsA("RemoteEvent")
			or desc:IsA("RemoteFunction")
			or desc:IsA("BindableEvent")
			or desc:IsA("BindableFunction")
			or desc:IsA("PackageLink")
			or desc:IsA("Sound")
			or desc:IsA("ClickDetector")
			or desc:IsA("ProximityPrompt")
			or desc:IsA("Humanoid")
			or desc:IsA("Tool")
			or desc:IsA("Decal")
			or desc:IsA("Texture")
		then
			removidosScripts += 1
			desc:Destroy()
		elseif desc:IsA("BasePart") then
			desc.Anchored = true
			desc.CanTouch = false
			-- pecas gigantes/escondidas de modelos ruins nao tapam a vila
			if desc.Size.Magnitude > 220 then
				desc:Destroy()
			end
		end
	end
	-- segunda passada: se sobrou algum script, o modelo inteiro e descartado
	for _, desc in ipairs(modelo:GetDescendants()) do
		if desc:IsA("LuaSourceContainer") then
			return false
		end
	end
	return true
end

local function buscarIds(termo)
	local ok, resultado = pcall(function()
		return InsertService:GetFreeModelsAsync(termo, 0)
	end)
	if not ok or type(resultado) ~= "table" then
		return {}
	end
	-- formato: { [1] = { Results = { { AssetId = ..., Name = ... }, ... } } }
	local pagina = resultado[1]
	local lista = (type(pagina) == "table" and pagina.Results) or resultado.Results or resultado
	local ids = {}
	if type(lista) == "table" then
		for _, item in ipairs(lista) do
			if type(item) == "table" and tonumber(item.AssetId) then
				table.insert(ids, tonumber(item.AssetId))
			end
		end
	end
	return ids
end

local function carregar(assetId)
	-- tenta o servico novo; se nao der, o classico
	local ok, modelo = pcall(function()
		return AssetService:LoadAssetAsync(assetId)
	end)
	if not ok or not modelo then
		ok, modelo = pcall(function()
			return InsertService:LoadAsset(assetId)
		end)
	end
	if not ok then
		return nil
	end
	return modelo
end

local function posicionar(modelo, slot)
	local _, posicao, rotY, alturaAlvo, nome = table.unpack(slot)
	modelo.Name = nome
	-- mede o modelo e escala pra altura alvo (sem exagero)
	local ok, cf, tamanho = pcall(function()
		return modelo:GetBoundingBox()
	end)
	if not ok or not tamanho or tamanho.Y <= 0.1 then
		return false
	end
	if tamanho.X > 160 or tamanho.Z > 160 then
		return false -- modelo grande demais pra vila
	end
	local escala = math.clamp(alturaAlvo / tamanho.Y, 0.05, 8)
	pcall(function()
		modelo:ScaleTo(escala)
	end)
	local _, tamanho2 = modelo:GetBoundingBox()
	local destino = CFrame.new(posicao + Vector3.new(0, tamanho2.Y / 2, 0))
		* CFrame.Angles(0, math.rad(rotY), 0)
	modelo:PivotTo(destino)
	modelo.Parent = pasta
	return true
end

local function tentarSlot(slot, indice)
	local termo = slot[1]
	local ids = buscarIds(termo)
	if #ids == 0 then
		return false
	end
	-- varia o resultado por slot pra nao repetir o mesmo modelo sempre
	local inicio = ((indice - 1) % math.min(#ids, 6)) + 1
	for tentativa = 0, math.min(#ids, 6) - 1 do
		local assetId = ids[((inicio + tentativa - 1) % #ids) + 1]
		local modelo = carregar(assetId)
		if modelo then
			if sanitizar(modelo) and posicionar(modelo, slot) then
				carregados += 1
				print(("[AssetsGratis] %s <- '%s' (id %d)"):format(slot[5], termo, assetId))
				return true
			end
			modelo:Destroy()
		end
	end
	return false
end

task.spawn(function()
	print("[AssetsGratis] buscando modelos gratuitos da Creator Store...")
	for indice, slot in ipairs(SLOTS) do
		if carregados >= MAX_MODELOS then
			break
		end
		local ok, erro = pcall(tentarSlot, slot, indice)
		if not ok then
			warn("[AssetsGratis] slot " .. slot[5] .. " falhou: " .. tostring(erro))
		end
		task.wait(0.35) -- carrega aos poucos, sem travar o servidor
	end
	print(("[AssetsGratis] pronto: %d modelos gratuitos na vila, %d objetos perigosos removidos."):format(
		carregados, removidosScripts))
	if carregados == 0 then
		warn("[AssetsGratis] nenhum asset carregou. Confira Game Settings > Security > "
			.. "'Allow Loading Third Party Assets'. A vila procedural continua completa.")
	end
end)
