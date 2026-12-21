-- Carregador do Kit (plugin local do Roblox Studio)
-- Puxa os scripts mais novos do GitHub e escreve na place antes do Play.
-- So mexe em places que tem a pasta ServerStorage > KitGitHub (as outras places ficam intactas).
-- Instalar uma vez: na place, clique direito no script ServerStorage > KitGitHub > CarregadorGitHub > "Save as Local Plugin".

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- So no modo de edicao (no Play o plugin tambem carrega, mas nao deve fazer nada la)
if not RunService:IsEdit() then return end

local VERSAO_PLUGIN = 2
local REPO_PADRAO = "Sammywyz/Videos-Sam"
local PASTA_PADRAO = "studio"
-- Branches tentadas em ordem; a primeira que tiver <pasta>/kit.json vale.
local BRANCHES_PADRAO = { "main", "claude/project-thread-ds7rdc" }
local INTERVALO = 90 -- segundos entre checagens automaticas (o GitHub deixa ~60 consultas por hora sem login)
local VOLTA_COMPLETA = 6 -- a cada 6 checagens automaticas, confere todas as branches de novo

local ativo = true
local ocupado = false
local etags = {}      -- branch -> etag da ultima resposta
local shas = {}       -- branch -> ultimo sha visto
local semKit = {}     -- sha -> true quando esse commit nao tem kit.json
local kitDoSha = {}   -- sha -> kit.json ja lido
local branchAtual = nil -- branch onde o kit foi achado

local function log(msg) print("[KIT] " .. msg) end
local function aviso(msg) warn("[KIT] " .. msg) end

local function pastaKit()
	local f = ServerStorage:FindFirstChild("KitGitHub")
	if f and (f:IsA("Folder") or f:IsA("Configuration")) then return f end
	return nil
end

local function valor(cfg, nome, padrao)
	local v = cfg:FindFirstChild(nome)
	if v and v:IsA("StringValue") and v.Value ~= "" then return v.Value end
	return padrao
end

local function escreveValor(cfg, nome, texto)
	local v = cfg:FindFirstChild(nome)
	if not v then
		v = Instance.new("StringValue"); v.Name = nome; v.Parent = cfg
	end
	v.Value = texto
end

local function trim(s) return (string.gsub(s, "^%s*(.-)%s*$", "%1")) end

local function split(s, sep)
	local out = {}
	local i = 1
	while true do
		local a, b = string.find(s, sep, i, true)
		if not a then table.insert(out, string.sub(s, i)); break end
		table.insert(out, string.sub(s, i, a - 1))
		i = b + 1
	end
	return out
end

local function trocaTexto(s, de, para)
	local partes = split(s, de)
	return table.concat(partes, para)
end

local function pedir(url, cabecalhos)
	local ok, res = pcall(function()
		return HttpService:RequestAsync({ Url = url, Method = "GET", Headers = cabecalhos or {} })
	end)
	if not ok then return nil, tostring(res) end
	return res, nil
end

local function erroHttp(msg)
	msg = tostring(msg)
	if string.find(msg, "not enabled", 1, true) or string.find(msg, "HttpEnabled", 1, true) then
		aviso("O Studio bloqueou o acesso a internet. Ligue em Home > Game Settings > Security > Allow HTTP Requests e salve.")
	elseif string.find(string.lower(msg), "permission", 1, true) or string.find(string.lower(msg), "denied", 1, true) then
		aviso("O plugin precisa de permissao para acessar github.com. Abra Plugins > Manage Plugins e libere o acesso HTTP do CarregadorGitHub.")
	else
		aviso("Falha na internet: " .. msg)
	end
end

-- Pergunta ao GitHub o commit mais novo da branch. Com ETag, resposta 304 = nada mudou (nao gasta limite).
local function shaDaBranch(repo, branch)
	local url = "https://api.github.com/repos/" .. repo .. "/commits/" .. HttpService:UrlEncode(branch)
	local cab = { ["Accept"] = "application/vnd.github.sha" }
	if etags[branch] and shas[branch] then cab["If-None-Match"] = etags[branch] end
	local res, err = pedir(url, cab)
	if not res then return nil, err end
	if res.StatusCode == 304 then return shas[branch], nil end
	if res.StatusCode == 200 then
		local sha = trim(res.Body)
		if string.len(sha) ~= 40 then
			-- se o cabecalho Accept nao passou, o GitHub manda JSON
			local okJ, j = pcall(function() return HttpService:JSONDecode(res.Body) end)
			if okJ and type(j) == "table" and type(j.sha) == "string" then sha = j.sha end
		end
		if string.len(sha) == 40 then
			shas[branch] = sha
			local et = nil
			for k, v in pairs(res.Headers or {}) do
				if string.lower(k) == "etag" then et = v end
			end
			etags[branch] = et
			return sha, nil
		end
		return nil, "resposta estranha do GitHub"
	end
	if res.StatusCode == 404 or res.StatusCode == 422 then return nil, "branch nao existe" end
	if res.StatusCode == 403 or res.StatusCode == 429 then return nil, "limite do GitHub atingido, tenta de novo em alguns minutos" end
	return nil, "GitHub respondeu " .. tostring(res.StatusCode)
end

local function arquivoNoCommit(repo, sha, caminho)
	local url = "https://raw.githubusercontent.com/" .. repo .. "/" .. sha .. "/" .. caminho
	local res, err = pedir(url, nil)
	if not res then return nil, err end
	if res.StatusCode == 200 then return res.Body, nil end
	return nil, "arquivo " .. caminho .. " (" .. tostring(res.StatusCode) .. ")"
end

local function acharLugar(caminho)
	local nomes = split(caminho, ".")
	local obj = game:GetService(nomes[1])
	for i = 2, #nomes do
		local filho = obj:FindFirstChild(nomes[i])
		if not filho then
			local ok, novo = pcall(function() return Instance.new(nomes[i]) end)
			if not ok then novo = Instance.new("Folder") end
			novo.Name = nomes[i]; novo.Parent = obj
			filho = novo
		end
		obj = filho
	end
	return obj
end

local function resolveValor(v)
	if type(v) == "string" and string.sub(v, 1, 5) == "Enum." then
		local p = split(v, ".")
		local ok, e = pcall(function() return Enum[p[2]][p[3]] end)
		if ok then return e end
	end
	return v
end

local function escreveFonte(s, fonte)
	local ok, err = pcall(function() s.Source = fonte end)
	if ok then return true end
	local ok2, err2 = pcall(function()
		game:GetService("ScriptEditorService"):UpdateSourceAsync(s, function() return fonte end)
	end)
	if ok2 then return true end
	aviso("Nao consegui escrever o script " .. s.Name .. ". Se o Studio perguntar sobre 'Script Injection', clique Allow. (" .. tostring(err) .. " / " .. tostring(err2) .. ")")
	return false
end

-- Procura o kit nas branches e devolve repo, pasta, branch, sha, kit
local function acharKit(cfg, rapido)
	local repo = valor(cfg, "Repo", REPO_PADRAO)
	local pasta = valor(cfg, "Pasta", PASTA_PADRAO)
	local branches = BRANCHES_PADRAO
	local b = valor(cfg, "Branch", nil)
	if b then branches = { b } elseif rapido and branchAtual then branches = { branchAtual } end
	local ultimoErro = nil
	for _, branch in ipairs(branches) do
		local sha, err = shaDaBranch(repo, branch)
		if sha and kitDoSha[sha] then
			branchAtual = branch
			return repo, pasta, branch, sha, kitDoSha[sha]
		elseif sha and not semKit[sha] then
			local txt, err2 = arquivoNoCommit(repo, sha, pasta .. "/kit.json")
			if txt then
				local ok, kit = pcall(function() return HttpService:JSONDecode(txt) end)
				if ok and type(kit) == "table" then
					kitDoSha[sha] = kit
					branchAtual = branch
					return repo, pasta, branch, sha, kit
				end
				ultimoErro = "kit.json com erro na branch " .. branch
			else
				semKit[sha] = true
				ultimoErro = err2
			end
		elseif sha and semKit[sha] then
			-- branch sem kit, tenta a proxima
		else
			ultimoErro = err
		end
	end
	return nil, ultimoErro
end

-- congela o visual dos personagens (lista em ServerStorage > Personagens): cada um e salvo UMA vez como
-- HumanoidDescription em ServerStorage > KitGitHub > Visuais. Se o jogador trocar de skin, o personagem nao muda.
local function congelarPersonagens(cfg)
	local mod = ServerStorage:FindFirstChild("Personagens")
	if not (mod and mod:IsA("ModuleScript")) then return end
	local copia = mod:Clone() -- copia nova pra nao pegar a lista velha do cache do require
	copia.Parent = cfg
	local ok, lista = pcall(require, copia)
	copia:Destroy()
	if not ok or type(lista) ~= "table" then aviso("Nao consegui ler a lista de personagens: " .. tostring(lista)); return end
	local vis = cfg:FindFirstChild("Visuais")
	if not vis then vis = Instance.new("Folder"); vis.Name = "Visuais"; vis.Parent = cfg end
	local Players = game:GetService("Players")
	local novos, falhas = {}, {}
	for _, p in ipairs(lista) do
		if type(p) == "table" and p.nome and p.userId and not vis:FindFirstChild(p.nome) then
			local okD, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(p.userId) end)
			if okD and d then
				d.Name = p.nome
				d:SetAttribute("UserId", p.userId)
				d:SetAttribute("CongeladoEm", os.date("%d/%m/%Y %H:%M"))
				d.Parent = vis
				table.insert(novos, p.nome)
			else
				table.insert(falhas, p.nome .. " (" .. tostring(p.userId) .. ")")
			end
		end
	end
	if #novos > 0 then
		log("Visual congelado de " .. #novos .. " personagens: " .. table.concat(novos, ", ") .. ". Salve a place (Ctrl+S) pra guardar.")
	end
	if #falhas > 0 then aviso("Nao achei o avatar de: " .. table.concat(falhas, ", ")) end
end

local function aplicar(forcar, rapido)
	if ocupado then return end
	local cfg = pastaKit()
	if not cfg then return end
	ocupado = true
	local ok, erro = pcall(function()
		local repo, pasta, branch, sha, kit = acharKit(cfg, rapido)
		if not repo then
			local e = pasta or "kit nao encontrado"
			if string.find(tostring(e), "Http", 1, true) or string.find(tostring(e), "http", 1, true) then erroHttp(e) else aviso(e) end
			escreveValor(cfg, "Status", "erro: " .. tostring(e))
			return
		end
		if tonumber(kit.versaoPlugin) and tonumber(kit.versaoPlugin) > VERSAO_PLUGIN then
			aviso("Tem plugin novo! Clique direito em ServerStorage > KitGitHub > CarregadorGitHub > Save as Local Plugin (substituir).")
		end
		local modo = valor(cfg, "Modo", kit.modo or "cena")
		local marca = sha .. "|" .. modo
		if not forcar and valor(cfg, "Aplicado", "") == marca then return end

		-- baixa tudo antes de mexer em qualquer coisa
		local fontes = {}
		for i, item in ipairs(kit.scripts or {}) do
			local txt, err = arquivoNoCommit(repo, sha, pasta .. "/" .. item.arquivo)
			if not txt then error("nao baixei " .. tostring(err)) end
			if type(item.trocar) == "table" then
				for de, para in pairs(item.trocar) do
					if para == "$modo" then para = modo end
					txt = trocaTexto(txt, de, para)
				end
			end
			fontes[i] = txt
		end

		local gravando = nil
		pcall(function() gravando = ChangeHistoryService:TryBeginRecording("Atualizar kit do GitHub") end)

		local usados = {}
		for i, item in ipairs(kit.scripts or {}) do
			local lugar = acharLugar(item.onde)
			local s = lugar:FindFirstChild(item.nome)
			if s and s.ClassName ~= item.classe then s:Destroy(); s = nil end
			if not s then
				s = Instance.new(item.classe); s.Name = item.nome; s.Parent = lugar
			end
			s:SetAttribute("KitGitHub", true)
			escreveFonte(s, fontes[i])
			usados[s] = true
		end
		-- apaga scripts que o kit criou antes e que sairam do kit.json
		for _, d in ipairs(game:GetDescendants()) do
			local okA, marcado = pcall(function() return d:GetAttribute("KitGitHub") end)
			if okA and marcado == true and d:IsA("LuaSourceContainer") and not usados[d] then d:Destroy() end
		end
		for _, a in ipairs(kit.ajustes or {}) do
			pcall(function() game:GetService(a.onde)[a.prop] = resolveValor(a.valor) end)
		end

		if gravando then pcall(function() ChangeHistoryService:FinishRecording(gravando, Enum.FinishRecordingOperation.Commit) end) end

		congelarPersonagens(cfg)
		escreveValor(cfg, "Aplicado", marca)
		escreveValor(cfg, "Status", "ok: " .. string.sub(sha, 1, 7) .. " (" .. branch .. "), modo " .. modo .. ", " .. os.date("%d/%m %H:%M"))
		log("Atualizado para " .. string.sub(sha, 1, 7) .. " da branch " .. branch .. ", modo " .. modo .. ". Pode dar Play.")
	end)
	ocupado = false
	if not ok then
		aviso("Erro ao atualizar: " .. tostring(erro))
		local cfg2 = pastaKit()
		if cfg2 then pcall(function() escreveValor(cfg2, "Status", "erro: " .. tostring(erro)) end) end
	end
end

-- Botao na barra de ferramentas
local toolbar = plugin:CreateToolbar("Kit GitHub")
local botao = toolbar:CreateButton("Atualizar kit", "Puxa o codigo mais novo do GitHub agora", "")
botao.ClickableWhenViewportHidden = true
botao.Click:Connect(function()
	botao:SetActive(false)
	if not pastaKit() then
		aviso("Esta place nao tem ServerStorage > KitGitHub, entao nao mexo nela.")
		return
	end
	log("Atualizando...")
	aplicar(true)
end)

plugin.Unloading:Connect(function() ativo = false end)

-- Trocar o Modo na place (ServerStorage > KitGitHub > Modo) reaplica na hora
local function ligarModo(cfg)
	local m = cfg:FindFirstChild("Modo")
	if m and m:IsA("StringValue") then
		m.Changed:Connect(function() if ativo then aplicar(false) end end)
	end
end

task.spawn(function()
	task.wait(2)
	local cfg = pastaKit()
	if cfg then
		log("Kit encontrado nesta place (plugin v" .. tostring(VERSAO_PLUGIN) .. "). Checando o GitHub...")
		ligarModo(cfg)
		aplicar(false)
		-- congela quem ainda nao foi congelado (ex.: plugin acabou de ser atualizado)
		local okC, errC = pcall(congelarPersonagens, cfg)
		if not okC then aviso("Erro ao congelar personagens: " .. tostring(errC)) end
	end
	local volta = 0
	while ativo do
		task.wait(INTERVALO)
		volta = volta + 1
		if ativo and pastaKit() then aplicar(false, volta % VOLTA_COMPLETA ~= 0) end
	end
end)
