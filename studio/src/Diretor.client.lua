-- Diretor: anima todo mundo por codigo (modulo Anim) e controla a camera. Grave com o OBS a partir do Play.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunS = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Anim = require(RS:WaitForChild("Anim"))
local V3 = Vector3.new

-- ajuste aqui se o ovo ficar torto na mao (x = pro lado da palma, y = descendo o braco, z = frente/tras)
local OVO_NA_MAO = CFrame.new(-0.95, -0.35, 0)

local cam = workspace.CurrentCamera
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(V3(0, 60, 130), V3(0, 0, 30))

print("[DIRETOR] esperando o Sam e a Mae carregarem...")
while not RS:GetAttribute("Pronto") do task.wait(0.1) end
local MODO = RS:GetAttribute("Modo") or "teste"
local pasta = workspace:WaitForChild("Atores")
local atores = {}
local function liga(m)
	if atores[m.Name] then return atores[m.Name] end
	m:WaitForChild("HumanoidRootPart", 5)
	local a = Anim.novo(m)
	if a then atores[m.Name] = a else warn("[DIRETOR] nao deu pra animar " .. m.Name) end
	return a
end
for _, m in ipairs(pasta:GetChildren()) do liga(m) end
Anim.ligar()
print("[DIRETOR] modo " .. MODO .. ", animando " .. #pasta:GetChildren() .. " atores (os outros entram quando carregarem)")

-- ================= camera =================
local tiro = nil
local tremida = 0
local function corte(s) s.t0 = os.clock(); s.inicio = nil; tiro = s end
RunS:BindToRenderStep("CameraCena", Enum.RenderPriority.Camera.Value + 1, function()
	local s = tiro
	if not s then return end
	local t = math.clamp((os.clock() - s.t0) / (s.dur or 1), 0, 1)
	local e = 1 - (1 - t) ^ 3
	local alvo = s.alvo()
	local off = s.de:Lerp(s.para or s.de, e)
	if s.rel then off = CFrame.Angles(0, s.rel.yaw, 0):VectorToWorldSpace(off) end
	local mira = s.mira or V3(0, -0.3, 0)
	if s.rel and s.miraRel then mira = CFrame.Angles(0, s.rel.yaw, 0):VectorToWorldSpace(mira) end
	local cf = CFrame.lookAt(alvo + off, alvo + mira)
	if tremida > 0 then cf = cf * CFrame.new((math.random() - 0.5) * tremida, (math.random() - 0.5) * tremida, 0) end
	if s.suave and s.inicio then cam.CFrame = cam.CFrame:Lerp(cf, s.suave) else cam.CFrame = cf; s.inicio = true end
	local f0 = s.f0 or 50
	cam.FieldOfView = f0 + ((s.f1 or f0) - f0) * e
end)

local function voo(pontos, dur)
	tiro = nil
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local ti = os.clock()
		while true do
			local t = math.clamp((os.clock() - ti) / dur, 0, 1)
			local e = t * t * (3 - 2 * t)
			cam.CFrame = CFrame.lookAt(a[1]:Lerp(b[1], e), a[2]:Lerp(b[2], e))
			if t >= 1 then break end
			RunS.RenderStepped:Wait()
		end
	end
end

-- ================= legenda (so no modo teste) =================
-- (sem personagem o PlayerGui pode nao existir: a legenda nunca trava o roteiro, e sai no Output tambem)
local rotulo = nil
if MODO == "teste" then
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") or Players.LocalPlayer:WaitForChild("PlayerGui", 2)
	local gui = Instance.new("ScreenGui"); gui.Name = "Legenda"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false
	gui.Parent = pg or workspace.CurrentCamera
	rotulo = Instance.new("TextLabel"); rotulo.Size = UDim2.new(1, 0, 0, 64); rotulo.Position = UDim2.new(0, 0, 0, 24)
	rotulo.BackgroundTransparency = 1; rotulo.Font = Enum.Font.FredokaOne; rotulo.TextScaled = true
	rotulo.TextColor3 = Color3.fromRGB(255, 230, 60); rotulo.TextStrokeTransparency = 0; rotulo.Text = ""; rotulo.Parent = gui
end
local function legenda(txt)
	if rotulo then rotulo.Text = txt end
	if MODO == "teste" and txt ~= "" then print("[TESTE] " .. txt) end
end

-- ================= figurantes vivos =================
-- logica do Steal an Egg: quem upou velocidade na esteira rouba ovo dos bichos no corredor e leva correndo pro plot;
-- no caminho outro jogador corre atras pra roubar (do plot ninguem pega, so pagando Robux).
local ROTAS = {
	fundo = {V3(22, 0, -930), V3(22, 0, -20), V3(40, 0, 28), V3(40, 0, 62)},
	entrada = {V3(-30, 0, -170), V3(-30, 0, -12), V3(-40, 0, 28), V3(-40, 0, 62)},
}
local estado = {}
local function ovoNoChao(m, pos)
	local c = m.PrimaryPart
	m:PivotTo(CFrame.new(pos + V3(0, c and c.Size.Y / 2 or 1, 0)))
end
local function rastro(a, ligar)
	if not a.trilha then
		local h = a.hrp
		local a0 = Instance.new("Attachment"); a0.Position = V3(0, 1.1, 0); a0.Parent = h
		local a1 = Instance.new("Attachment"); a1.Position = V3(0, -1.6, 0); a1.Parent = h
		local tr = Instance.new("Trail"); tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.35
		tr.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 220, 255))
		tr.Transparency = NumberSequence.new(0.35, 1); tr.LightEmission = 0.6; tr.FaceCamera = true; tr.Parent = h
		a.trilha = tr
	end
	a.trilha.Enabled = ligar
end
local function carrega(a)
	local m = a.model
	local rota = ROTAS[m:GetAttribute("Rota") or ""]
	local ovoM = workspace:WaitForChild("Mapa"):WaitForChild("OvoDe_" .. m.Name, 10)
	if not (rota and ovoM) then return end
	local st = {comOvo = false}; estado[m.Name] = st
	local inicio, fim = rota[1], rota[#rota]
	local ida, volta = {}, {}
	for i = 2, #rota do table.insert(ida, rota[i]) end
	for i = #rota - 1, 1, -1 do table.insert(volta, rota[i]) end
	while m.Parent do
		local noChao = inicio + V3(0, 0, -2.2) -- ovo do bicho, la pro fundo do corredor
		ovoNoChao(ovoM, noChao)
		a:virarPara(noChao, true)
		a:acao("pegar", {eventos = {pega = function() a:segurar(ovoM, OVO_NA_MAO); a:postura("segurarOvo", true); st.comOvo = true end}})
		rastro(a, true)
		a:irPara(ida, "turbo")
		a:segurar(nil); a:postura("segurarOvo", false); st.comOvo = false; rastro(a, false)
		ovoNoChao(ovoM, fim + V3(math.random(-6, 6), 0, math.random(-2, 4)))
		a:acao("comemorar")
		task.wait(1 + math.random())
		a:irPara(volta, "correr")
		task.wait(1 + math.random() * 2)
	end
end
local function persegue(a)
	local m = a.model
	local nomeAlvo = m:GetAttribute("Alvo") or ""
	local esp = 0
	while not (atores[nomeAlvo] and estado[nomeAlvo]) and esp < 30 do task.wait(0.5); esp = esp + 0.5 end
	local alvo, st = atores[nomeAlvo], estado[nomeAlvo]
	if not (alvo and st) then return end
	local casa = a.pos
	while m.Parent do
		while not st.comOvo do
			task.wait(0.3)
			if math.random() < 0.03 then a:acao("olharLados") end
		end
		-- viu o ovo: aponta e corre atras, mas o outro upou mais velocidade e escapa
		a:olhar(alvo); a:virarPara(alvo, true)
		a:acao("apontar")
		local t0 = os.clock()
		while st.comOvo and os.clock() - t0 < 6 do
			a:irPara({alvo.pos}, "correr", true)
			task.wait(0.25)
		end
		local dir = (alvo.pos - a.pos)
		dir = dir.Magnitude > 0.1 and dir.Unit or V3(0, 0, 1)
		a:irPara({a.pos + dir * 4}, "correr")
		a:olhar(nil)
		a:acao("olharLados")
		task.wait(0.6)
		a:irPara({casa}, "correr")
		a:virarPara(casa + V3(0, 0, 10))
		while st.comOvo do task.wait(0.3) end
	end
end
-- esteira: corre parado, a velocidade sobe (+1 SPEED) e a lona anda junto
local velEsteira = {}
local function naEsteira(a)
	local m = a.model
	local i = m:GetAttribute("Esteira")
	local est = workspace:WaitForChild("Mapa"):WaitForChild("Esteiras"):WaitForChild("Esteira_" .. tostring(i), 10)
	if not est then return end
	local c = est:GetAttribute("Centro") or a.pos
	a:colocar(V3(c.X, 0, c.Z - 1), 0) -- virado pro painel (pro corredor)
	local tela = est:FindFirstChild("Painel") and est.Painel:FindFirstChild("Tela") and est.Painel.Tela:FindFirstChild("Vel")
	local mais = est:FindFirstChild("Mais") and est.Mais:FindFirstChildOfClass("TextLabel")
	local speed = 16 + math.random(0, 60)
	local info = {vel = 0, pop = -10}; velEsteira[i] = info
	while m.Parent do
		local v = math.clamp(9 + (speed - 16) * 0.12, 9, 26)
		info.vel = v
		a:naEsteira(v, est:GetAttribute("AlturaLona") or 0.8)
		if tela then tela.Text = "SPEED " .. speed end
		if mais then mais.Text = "+1 SPEED" end
		info.pop = os.clock()
		task.wait(0.6 + math.random() * 0.4)
		speed = speed + 1
		if speed > 150 then speed = 16 end
	end
end
-- lona das esteiras correndo e o "+1 SPEED" sumindo
task.spawn(function()
	local pasta = workspace:WaitForChild("Mapa"):WaitForChild("Esteiras", 15)
	if not pasta then return end
	local lista = {}
	for _, est in ipairs(pasta:GetChildren()) do
		local i = tonumber(string.match(est.Name, "%d+"))
		local c = est:GetAttribute("Centro")
		local listras = {}
		for _, p in ipairs(est:GetChildren()) do if p.Name == "Listra" then table.insert(listras, {p = p, cf = p.CFrame}) end end
		local mais = est:FindFirstChild("Mais") and est.Mais:FindFirstChildOfClass("TextLabel")
		table.insert(lista, {i = i, c = c, listras = listras, mais = mais, off = 0})
	end
	RunS.RenderStepped:Connect(function(dt)
		for _, e in ipairs(lista) do
			local info = velEsteira[e.i]
			local v = info and info.vel or 0
			e.off = (e.off + v * dt) % 2
			for _, l in ipairs(e.listras) do l.p.CFrame = l.cf + V3(0, 0, e.off) end
			if e.mais then
				local t = info and math.clamp((os.clock() - info.pop) / 0.7, 0, 1) or 1
				e.mais.TextTransparency = t; e.mais.TextStrokeTransparency = t
				e.mais.Position = UDim2.fromScale(0, -0.4 * t)
			end
		end
	end)
end)

local function ambiente(a)
	local m = a.model
	local tipo = m:GetAttribute("Comportamento") or "parado"
	if tipo == "carrega" then carrega(a); return end
	if tipo == "persegue" then persegue(a); return end
	if tipo == "esteira" then naEsteira(a); return end
	task.wait(math.random() * 2)
	if tipo == "anda" then
		local A, B = m:GetAttribute("AndaA"), m:GetAttribute("AndaB")
		if not (A and B) then return end
		while m.Parent do
			a:irPara({B}, "andar"); task.wait(0.8 + math.random() * 2)
			if math.random() < 0.5 then a:acao("olharLados") end
			a:irPara({A}, "andar"); task.wait(0.8 + math.random() * 2)
		end
	elseif tipo == "conversa" then
		local nomePar = m:GetAttribute("Par") or ""
		local esp = 0
		while not atores[nomePar] and esp < 15 do task.wait(0.5); esp = esp + 0.5 end
		local par = atores[nomePar]
		if par then a:virarPara(par.pos); a:olhar(par) end
		while m.Parent do
			task.wait(1.2 + math.random() * 2.5)
			local r = math.random()
			if r < 0.55 then a:acao("conversa") elseif r < 0.8 then a:acao("rir") else
				a:olhar(a.pos + V3(math.random(-20, 20), 4, math.random(-20, 20))); task.wait(1.2); a:olhar(par)
			end
		end
	else
		while m.Parent do
			task.wait(2 + math.random() * 4)
			local r = math.random()
			if r < 0.4 then
				a:olhar(a.pos + V3(math.random(-25, 25), math.random(2, 8), math.random(-25, 25))); task.wait(1.5 + math.random()); a:olhar(nil)
			elseif r < 0.6 then a:acao("acenar")
			elseif r < 0.85 then a:acao("olharLados")
			end
		end
	end
end
for nome, a in pairs(atores) do
	if a.model:GetAttribute("Papel") == "figurante" then task.spawn(ambiente, a) end
end
-- figurantes que terminarem de carregar depois ja entram animados
pasta.ChildAdded:Connect(function(m)
	task.wait(0.2)
	local a = liga(m)
	if a and m:GetAttribute("Papel") == "figurante" then task.spawn(ambiente, a) end
end)

-- ================= dragao dormindo (respira e solta Zzz) =================
task.spawn(function()
	local dr = workspace:WaitForChild("Mapa"):WaitForChild("Dragao", 15)
	if not dr then return end
	local resp = {}
	for _, p in ipairs(dr:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("Respira") then
			local me = p:FindFirstChildOfClass("SpecialMesh"); if me then table.insert(resp, me) end
		end
	end
	local cab = dr:FindFirstChild("Cabeca")
	local z = cab and cab:FindFirstChild("Zzz")
	local tl = z and z:FindFirstChildOfClass("TextLabel")
	RunS.RenderStepped:Connect(function()
		local t = os.clock()
		local b = math.sin(t * 1.6)
		for _, me in ipairs(resp) do me.Scale = V3(1 + 0.02 * b, 1 + 0.05 * b, 1 + 0.015 * b) end
		if z and tl then
			local c = (t * 0.4) % 1
			z.StudsOffset = V3(1.5 + c * 1.5, 4 + c * 3.5, 0)
			tl.TextTransparency = c * c; tl.TextStrokeTransparency = c * c
		end
	end)
end)

-- ================= luz e cor por bioma (segue a camera) =================
do
	local Lighting = game:GetService("Lighting")
	local cc = Lighting:WaitForChild("CorBioma", 10)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local C3 = Color3.fromRGB
	-- {tinta, cor da neblina, densidade, brilho}
	local PLOTS = {C3(255, 250, 240), C3(200, 220, 255), 0.3, 0.02}
	local BIOMAS = {
		{C3(245, 255, 235), C3(190, 225, 200), 0.32, 0.02},  -- Floresta
		{C3(255, 250, 235), C3(215, 235, 255), 0.28, 0.05},  -- Praia
		{C3(255, 238, 205), C3(240, 215, 170), 0.36, 0.04},  -- Deserto
		{C3(255, 240, 210), C3(230, 210, 160), 0.34, 0.03},  -- Savana
		{C3(228, 240, 255), C3(215, 230, 255), 0.4, 0.04},   -- Neve
		{C3(225, 240, 215), C3(150, 175, 140), 0.48, -0.02}, -- Pantano
		{C3(255, 205, 180), C3(150, 80, 60), 0.45, -0.04},   -- Vulcao
		{C3(225, 245, 255), C3(170, 220, 255), 0.36, 0.03},  -- Cristal
		{C3(220, 205, 255), C3(70, 40, 120), 0.45, -0.05},   -- Cosmico
	}
	local SEG = 120
	local function alvoEm(z)
		if z > 0 then return PLOTS end
		local pos = -z / SEG                -- 0..9 ao longo do corredor
		local i = math.clamp(math.floor(pos) + 1, 1, #BIOMAS)
		local j = math.clamp(i + 1, 1, #BIOMAS)
		local f = math.clamp((pos - math.floor(pos) - 0.85) / 0.15, 0, 1) -- mistura no fim de cada bioma
		local a, b = BIOMAS[i], BIOMAS[j]
		return {a[1]:Lerp(b[1], f), a[2]:Lerp(b[2], f), a[3] + (b[3] - a[3]) * f, a[4] + (b[4] - a[4]) * f}
	end
	if cc then
		RunS.RenderStepped:Connect(function(dt)
			local t = alvoEm(cam.CFrame.Position.Z)
			local k = 1 - math.exp(-2.5 * dt)
			cc.TintColor = cc.TintColor:Lerp(t[1], k)
			cc.Brightness = cc.Brightness + (t[4] - cc.Brightness) * k
			if atm then
				atm.Color = atm.Color:Lerp(t[2], k)
				atm.Density = atm.Density + (t[3] - atm.Density) * k
			end
		end)
	end
end

-- ================= roteiro =================
local sam, mae = atores.Sam, atores.Mae
local ovoM = workspace:WaitForChild("Mapa"):WaitForChild("OvoDourado")

local function roteiro()
	if not (sam and mae) then warn("[DIRETOR] Sam ou Mae nao carregou"); return end
	-- Historia (tem que fazer sentido): no bioma Neve um dragao dorme em cima do ovo dourado. O Sam chega de fininho
	-- pra nao acordar ele e rouba o ovo. A mae (outra jogadora, cacando ovo mais pro fundo) ve, corre e para brava.
	-- O Sam foge pro lado dos plots (pra LONGE dela) e ela corre ATRAS dele.
	local NINHO = workspace.Mapa:GetAttribute("Ninho") or V3(-14, 0, -556)
	local OVO = V3(NINHO.X + 14, 0, NINHO.Z)
	local CAB_DRAGAO = V3(NINHO.X + 8, 3.6, NINHO.Z)
	sam:colocar(V3(14, 0, -500), sam:yawPara(OVO))
	mae:colocar(V3(20, 0, -660), mae:yawPara(V3(12, 0, -600)))
	local cabSam = function() return sam:cabeca() end
	local cabMae = function() return mae:cabeca() end
	task.wait(0.8)

	legenda("Corredor dos biomas")
	cam.FieldOfView = 70
	voo({{V3(0, 42, 40), V3(0, 0, -600)}, {V3(6, 18, -400), V3(6, 2, -560)}}, 4.5)

	legenda("Parado (respirando)")
	sam:olhar(CAB_DRAGAO)
	corte({alvo = cabSam, rel = sam, de = V3(2.5, 0.6, -8.5), para = V3(2, 0.4, -6.5), dur = 2.6, f0 = 45, f1 = 42})
	task.wait(2.6)

	legenda("Olhando pros lados (ninguem vendo?)")
	sam:olhar(nil)
	corte({alvo = cabSam, rel = sam, de = V3(-1.4, 0.3, -4.6), para = V3(-1.1, 0.2, -4), dur = 2.6, f0 = 42, f1 = 40})
	sam:acao("olharLados")

	legenda("Andando")
	corte({alvo = cabSam, rel = sam, de = V3(8, 1.2, -4), dur = 1, f0 = 50, suave = 0.15})
	sam:irPara({V3(9, 0, -528)}, "andar")

	legenda("Na ponta do pe (pra nao acordar o dragao)")
	sam:olhar(CAB_DRAGAO)
	corte({alvo = cabSam, rel = sam, de = V3(3.5, -0.6, -7), para = V3(2.6, -0.5, -5.5), dur = 3, f0 = 48, f1 = 44, suave = 0.2})
	sam:irPara({V3(5, 0, -544), V3(OVO.X + 2.1, 0, OVO.Z + 0.4)}, "fininho", true)
	task.wait(2.6)
	legenda("Dragao dormindo")
	corte({alvo = function() return CAB_DRAGAO end, de = V3(7, 1.2, 7), para = V3(6, 1, 5.5), dur = 2.2, f0 = 46, f1 = 40})
	while sam.rota do task.wait() end
	sam:olhar(nil)
	sam:virarPara(OVO, true)

	legenda("Pegando o ovo")
	corte({alvo = function() return sam:cabeca() - V3(0, 1, 0) end, rel = sam, de = V3(-3.6, 0.3, -3.8), para = V3(-2.9, 0.1, -3.1), dur = 1.6, f0 = 45, f1 = 40, suave = 0.3})
	sam:acao("pegar", {eventos = {pega = function() sam:segurar(ovoM, OVO_NA_MAO); sam:postura("segurarOvo", true) end}})

	legenda("Comemorando")
	corte({alvo = function() return sam:cabeca() + V3(0, 0.8, 0) end, rel = sam, de = V3(1.8, -1.7, -5.5), para = V3(1.5, -1.5, -4.6), dur = 1.8, f0 = 50, f1 = 46})
	sam:acao("comemorar")

	legenda("Correndo e freando (a mae viu)")
	mae:olhar(sam)
	corte({alvo = cabMae, rel = mae, de = V3(2.5, 0.8, -11), dur = 1, f0 = 50, suave = 0.18})
	mae:irPara({V3(12, 0, -600), V3(8, 0, -578)}, "correr")

	legenda("Apontando (brava)")
	mae:virarPara(sam)
	corte({alvo = cabMae, rel = mae, de = V3(1.4, 0.3, -4.6), para = V3(1.1, 0.2, -3.6), dur = 1.6, f0 = 42, f1 = 38})
	mae:acao("apontar", {async = true})
	task.wait(1.1)

	legenda("Susto")
	sam:olhar(mae) -- a cabeca vira primeiro...
	local paraMae = (mae.pos - sam.pos).Unit
	corte({alvo = cabSam, de = paraMae * 7 + V3(0, 0.3, 0), para = paraMae * 4 + V3(0, 0.1, 0), dur = 0.5, f0 = 46, f1 = 34})
	task.wait(0.25)
	sam:virarPara(mae) -- ...e o corpo vai depois
	task.wait(0.3)
	tremida = 0.25
	sam:acao("susto")
	tremida = 0

	legenda("Fugindo com o ovo (mae atras)")
	-- os dois vao pro lado dos plots: o Sam na frente, a mae seguindo o mesmo caminho atras dele
	local fuga = {V3(8, 0, -540), V3(12, 0, -500), V3(12, 0, -380)}
	sam:olhar(nil)
	task.spawn(function()
		task.wait(0.45)
		mae:olhar(sam)
		mae:irPara({V3(6, 0, -556), fuga[1], fuga[2], V3(12, 0, -396)}, "correr")
	end)
	-- camera na frente do Sam olhando pra tras: ele vindo e a mae atras dele
	corte({alvo = cabSam, rel = sam, de = V3(3, 1.4, -15), para = V3(2.5, 1, -12), dur = 3, f0 = 56, f1 = 54, suave = 0.12})
	task.delay(3.6, function()
		-- camera baixa atras da mae, lente aberta: os dois correndo pelo corredor enorme
		corte({alvo = cabMae, rel = mae, de = V3(-2.5, -1.8, 10), dur = 1, f0 = 74, suave = 0.1, mira = V3(0, 0, -40), miraRel = true})
	end)
	sam:irPara(fuga, "correr")
	task.wait(0.6)
	legenda(MODO == "teste" and "Fim do teste" or "")
	print("[CENA] fim")
end

local function tour()
	cam.FieldOfView = 60
	-- 1) visao alta do retangulo dos plots
	voo({{V3(0, 120, 170), V3(0, 0, 40)}, {V3(-60, 70, 120), V3(-40, 0, 40)}}, 5)
	-- 2) rasante pelos plots (filhotes gerando dinheiro), pela barraca Sell Eggs e pela entrada do corredor
	voo({{V3(-90, 10, 45), V3(-82, 2, 22)}, {V3(-30, 9, 30), V3(-54, 4, 7)}, {V3(60, 10, 45), V3(82, 2, 22)}}, 4)
	-- 3) entrando no corredor dos biomas
	cam.FieldOfView = 70
	voo({{V3(0, 30, 60), V3(0, 0, -40)}, {V3(0, 14, 0), V3(0, 2, -60)}}, 4)
	-- 4) corredor ate o dragao de gelo (Neve) e depois ate o fim (Cosmico)
	voo({{V3(0, 14, 0), V3(0, 2, -60)}, {V3(16, 9, -528), V3(-6, 2, -556)}}, 10)
	task.wait(1.5)
	voo({{V3(16, 9, -528), V3(-6, 2, -556)}, {V3(0, 14, -1040), V3(0, 2, -1076)}}, 9)
	-- 5) volta subindo pra ver o mapa todo
	voo({{V3(0, 14, -1040), V3(0, 2, -1076)}, {V3(180, 320, 100), V3(0, 0, -450)}}, 5)
	print("[CENA] fim")
end

if MODO == "tour" then
	if sam then task.spawn(ambiente, sam) end
	if mae then task.spawn(ambiente, mae) end
	tour()
else
	roteiro()
end
