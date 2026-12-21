-- Diretor: anima todo mundo por codigo (modulo Anim) e controla a camera. Grave com o OBS a partir do Play.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunS = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Anim = require(RS:WaitForChild("Anim"))
local V3 = Vector3.new

-- ovo carregado: em pe (ponta pra cima), abracado na altura da barriga com os dois bracos.
-- ajuste fino aqui: ALTURA sobe/desce o ovo (mais negativo = mais baixo), AFASTAR tira ele mais pra frente do corpo
local OVO_ALTURA, OVO_AFASTAR = -1.0, 0.1
local function offsetOvo(a, ovoM)
	local c = ovoM.PrimaryPart
	local t = a.model:FindFirstChild("UpperTorso") or a.model:FindFirstChild("Torso")
	local prof = (t and t.Size.Z or 1) / 2 + (c and c.Size.Z or 2) / 2 * 0.8 + OVO_AFASTAR
	return CFrame.new(0, OVO_ALTURA - (c and c.Size.Y or 2) * 0.08, -prof), t
end
local function carregarOvo(a, ovoM)
	a:segurar(ovoM, (offsetOvo(a, ovoM)), "peito")
	a:postura("carregarOvo", true)
end
local function soltarOvo(a)
	a:segurar(nil)
	a:postura("carregarOvo", false)
end

local cam = workspace.CurrentCamera
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(V3(0, 60, 130), V3(0, 0, 30))

print("[DIRETOR] esperando o Sam e a Mae carregarem...")
while not RS:GetAttribute("Pronto") do task.wait(0.1) end
local MODO = RS:GetAttribute("Modo") or "teste"
-- modos: "tour" (passeio pelo mapa), "dragao" (cena antiga de teste, com legendas) e qualquer outro = VIDEO
-- (o video da vez, sem nenhum texto de teste na tela)
local VIDEO = not (MODO == "tour" or MODO == "dragao")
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

-- ================= legenda (so no modo "dragao", a cena antiga de teste) =================
-- (sem personagem o PlayerGui pode nao existir: a legenda nunca trava o roteiro, e sai no Output tambem)
local rotulo = nil
if MODO == "dragao" then
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") or Players.LocalPlayer:WaitForChild("PlayerGui", 2)
	local gui = Instance.new("ScreenGui"); gui.Name = "Legenda"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false
	gui.Parent = pg or workspace.CurrentCamera
	rotulo = Instance.new("TextLabel"); rotulo.Size = UDim2.new(1, 0, 0, 64); rotulo.Position = UDim2.new(0, 0, 0, 24)
	rotulo.BackgroundTransparency = 1; rotulo.Font = Enum.Font.FredokaOne; rotulo.TextScaled = true
	rotulo.TextColor3 = Color3.fromRGB(255, 230, 60); rotulo.TextStrokeTransparency = 0; rotulo.Text = ""; rotulo.Parent = gui
end
local function legenda(txt)
	if rotulo then rotulo.Text = txt end
	if MODO == "dragao" and txt ~= "" then print("[TESTE] " .. txt) end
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
local function rastro(a, ligar, forte)
	if not a.trilha then
		local h = a.hrp
		local a0 = Instance.new("Attachment"); a0.Position = V3(0, 1.1, 0); a0.Parent = h
		local a1 = Instance.new("Attachment"); a1.Position = V3(0, -1.6, 0); a1.Parent = h
		local tr = Instance.new("Trail"); tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.35
		tr.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 220, 255))
		tr.Transparency = NumberSequence.new(0.35, 1); tr.LightEmission = 0.6; tr.FaceCamera = true; tr.Parent = h
		if forte then -- TOP runner: rastro mais comprido e dourado
			tr.Lifetime = 0.7; a0.Position = V3(0, 1.6, 0); a1.Position = V3(0, -2.2, 0)
			tr.Color = ColorSequence.new(Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 120, 200))
			tr.Transparency = NumberSequence.new(0.15, 1); tr.LightEmission = 0.8
		end
		a.trilha = tr
	end
	a.trilha.Enabled = ligar
end
-- TOP runner (cosplay de Uma Musume): as mais rapidas do servidor. Rastro dourado e poeira forte no pe.
local function efeitosTop(a)
	if a.efeitosTop then return a.efeitosTop end
	local at = Instance.new("Attachment"); at.Position = V3(0, -2.6, 0); at.Parent = a.hrp
	local e = Instance.new("ParticleEmitter"); e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rate = 45; e.Lifetime = NumberRange.new(0.4, 0.8); e.Speed = NumberRange.new(2, 5); e.SpreadAngle = Vector2.new(40, 40)
	e.Size = NumberSequence.new(1.2, 3.2); e.Transparency = NumberSequence.new(0.45, 1); e.Parent = at
	rastro(a, true, true)
	a.efeitosTop = e
	return e
end
-- fora do video: vai e volta no corredor pela faixa livre (x 16 a 28), sem chegar no bioma Neve
local function topRunner(a)
	local m = a.model
	task.wait(m:GetAttribute("Atraso") or 0)
	local e = efeitosTop(a)
	local ida = {V3(18, 0, -60), V3(18, 0, -420)}
	local volta = {V3(26, 0, -380), V3(26, 0, -4)}
	local primeiro = m:GetAttribute("Volta")
	while m.Parent do
		a:expressao("feliz")
		if not primeiro then a:irPara(ida, "top"); e.Enabled = false; task.wait(0.4 + math.random() * 0.8); e.Enabled = true end
		primeiro = false
		a:irPara(volta, "top")
		e.Enabled = false
		a:acao(math.random() < 0.5 and "comemorar" or "acenar")
		task.wait(0.6 + math.random())
		e.Enabled = true
	end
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
		a:expressao("malandro")
		a:acao("pegar", {eventos = {pega = function() carregarOvo(a, ovoM); st.comOvo = true end}})
		rastro(a, true)
		a:irPara(ida, "turbo")
		soltarOvo(a); st.comOvo = false; rastro(a, false)
		ovoNoChao(ovoM, fim + V3(math.random(-6, 6), 0, math.random(-2, 4)))
		a:expressao("feliz")
		a:acao("comemorar")
		task.wait(1 + math.random())
		a:expressao("normal")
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
		a:expressao("raiva")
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
		a:expressao("triste")
		a:acao("olharLados")
		task.wait(0.6)
		a:expressao("normal")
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
	a:expressao("raiva") -- forca na esteira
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

-- ================= VIDEO: "Nesse servidor, e PROIBIDO parar de correr" =================
-- No video NINGUEM fica parado: todo figurante corre. a.livre = false quando o roteiro assume o personagem.
-- Volta no retangulo dos plots (sem passar por cerca, esteira, placa ou barraca):
-- embaixo z 12..18, em cima z 49..51 (os plots do fundo comecam em z 53), lados x +-46..50.
local nVolta = 0
local function saiDoPlot(p)
	if p.Z > 52 then -- plots do fundo (abertos pro sul, centros -80 -40 0 40 80)
		local cx = math.floor((p.X + 80) / 40 + 0.5) * 40 - 80
		return {V3(cx, 0, p.Z), V3(cx, 0, 50)}
	elseif math.abs(p.X) > 64 and p.Z > 6 and p.Z < 38 then -- plots dos lados (abertos pro centro em z 22)
		local sx = p.X > 0 and 1 or -1
		return {V3(sx * 75, 0, 22), V3(sx * 60, 0, 22)}
	end
	return {}
end
local function voltaNoRetangulo(a, modo)
	nVolta = nVolta + 1
	local k = nVolta
	-- cada um numa faixa diferente (nunca dois no mesmo caminho): 5 x 4 x 2 = 40 combinacoes
	local jx, jzb, jzt = (k % 5) * 1.5, 12 + (k % 4) * 1.8, 49 + (k % 3) * 1
	local cantos = {V3(-50 + jx, 0, jzb), V3(50 - jx, 0, jzb), V3(50 - jx, 0, jzt), V3(-50 + jx, 0, jzt)}
	if k % 2 == 0 then cantos = {cantos[4], cantos[3], cantos[2], cantos[1]} end
	local saida = saiDoPlot(a.pos)
	if #saida > 0 then a:irPara(saida, modo) end
	while a.model.Parent do
		if a.livre == false then task.wait(0.2) else a:irPara(cantos, modo) end
	end
end
local function vaiVemNoCorredor(a, modo)
	local x, z = a.pos.X, a.pos.Z
	while a.model.Parent do
		if a.livre == false then task.wait(0.2) else
			a:irPara({V3(x, 0, z - 20)}, modo)
			if a.livre ~= false then a:irPara({V3(x, 0, z + 20)}, modo) end
		end
	end
end
local function ambienteVideo(a)
	local m = a.model
	local tipo = m:GetAttribute("Comportamento") or "parado"
	if tipo == "esteira" then naEsteira(a); return end
	if tipo == "topRunner" then
		efeitosTop(a); a:expressao("feliz")
		a.livre = false -- o roteiro manda nelas primeiro; depois ficam rodando o retangulo a toda
		while a.livre == false do task.wait(0.2) end
		voltaNoRetangulo(a, "top"); return
	end
	if tipo == "carrega" then
		-- carrega o ovo o tempo todo, indo e voltando na rota (sem parar pra comemorar)
		local rota = ROTAS[m:GetAttribute("Rota") or ""]
		local ovoM = workspace:WaitForChild("Mapa"):WaitForChild("OvoDe_" .. m.Name, 10)
		if not rota then return end
		estado[m.Name] = {comOvo = true}
		if ovoM then carregarOvo(a, ovoM) end
		a:expressao("malandro"); rastro(a, true)
		local volta = {}
		for i = #rota, 1, -1 do table.insert(volta, rota[i]) end
		while m.Parent do a:irPara(rota, "turbo"); a:irPara(volta, "turbo") end
		return
	end
	if tipo == "persegue" then
		local nomeAlvo = m:GetAttribute("Alvo") or ""
		local esp = 0
		while not atores[nomeAlvo] and esp < 30 do task.wait(0.5); esp = esp + 0.5 end
		local alvo = atores[nomeAlvo]
		if not alvo then vaiVemNoCorredor(a, "correr"); return end
		a:expressao("raiva"); a:olhar(alvo)
		while m.Parent do
			local d = alvo.pos - a.pos
			if d.Magnitude > 5 then a:irPara({alvo.pos - d.Unit * 4}, "correr", true) end
			task.wait(0.25)
		end
		return
	end
	a:expressao(math.random() < 0.5 and "feliz" or "normal")
	if a.pos.Z < -50 then vaiVemNoCorredor(a, "correr") else voltaNoRetangulo(a, "correr") end
end

local function ambiente(a)
	if VIDEO then ambienteVideo(a); return end
	local m = a.model
	local tipo = m:GetAttribute("Comportamento") or "parado"
	if tipo == "carrega" then carrega(a); return end
	if tipo == "persegue" then persegue(a); return end
	if tipo == "esteira" then naEsteira(a); return end
	if tipo == "topRunner" then topRunner(a); return end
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
			if r < 0.55 then a:expressao(math.random() < 0.5 and "normal" or "feliz"); a:acao("conversa")
			elseif r < 0.8 then a:expressao("feliz"); a:acao("rir") else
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

-- ================= dragao: dorme (respira, Zzz), acorda e corre a galope =================
local Dragao = {pos = V3(-14, 0, -556), yaw = math.rad(-90), vel = 0, fase = 0, acordado = false, lev = 0}
task.spawn(function()
	local dr = workspace:WaitForChild("Mapa"):WaitForChild("Guardiao", 15)
	if not dr then return end
	local ninho = workspace.Mapa:GetAttribute("Ninho") or V3(-14, 0, -556)
	Dragao.pos = V3(ninho.X, 0, ninho.Z)
	local base0 = CFrame.new(ninho) * CFrame.Angles(0, math.rad(-90), 0)
	Dragao.model = dr
	local resp, pecas = {}, {}
	local PULA = dr:GetAttribute("Pula") -- golem: o corpo todo anda aos pulos
	local CABECA = {Cabeca = 1, Focinho = 1, FocinhoClaro = 1, Narina = 1, OlhoFechado = 1, OlhoAberto = 1, Pupila = 1, Bochecha = 1, Chifre = 1, ChifrePonta = 1, Orelha = 1}
	for _, p in ipairs(dr:GetChildren()) do
		if p:IsA("BasePart") and not p:GetAttribute("Fixo") then
			local rel = base0:ToObjectSpace(p.CFrame)
			local g = "corpo"
			if PULA then g = "corpo"
			elseif p.Name == "PataFrente" or (p.Name == "Garra" and rel.Position.Z < -8) then g = "frente"
			elseif p.Name == "PeTras" or (p.Name == "Garra" and rel.Position.Z > -3) then g = "tras"
			elseif p.Name == "Coxa" then g = "coxa"
			elseif p.Name == "Rabo" or p.Name == "RaboCristal" then g = "rabo"
			elseif CABECA[p.Name] then g = "cabeca" end
			table.insert(pecas, {p = p, rel = rel, g = g})
			if p:GetAttribute("Respira") then
				local me = p:FindFirstChildOfClass("SpecialMesh"); if me then table.insert(resp, me) end
			end
		end
	end
	local cab = dr:FindFirstChild("Cabeca")
	local z = cab and cab:FindFirstChild("Zzz")
	local tl = z and z:FindFirstChildOfClass("TextLabel")
	Dragao.cab = cab
	function Dragao.cabeca() return cab and cab.Position or Dragao.pos + V3(0, 4, 0) end
	function Dragao.acordar()
		Dragao.acordado = true
		if z then z.Enabled = false end
		for _, x in ipairs(pecas) do
			if x.p.Name == "OlhoFechado" then x.p.Transparency = 1 end
			if x.p.Name == "OlhoAberto" or x.p.Name == "Pupila" then x.p.Transparency = 0 end
		end
		if cab then
			-- o "!" entra na edicao (desenho do Sam), aqui so marca o momento
			Anim.marca("Guardiao", "exclamacao.png")
		end
	end
	function Dragao.correr(pontos, vel) Dragao.rota = pontos; Dragao.rotaI = 1; Dragao.velMax = vel or 36 end
	-- poeira/neve levantando debaixo dele
	local poeira = Instance.new("ParticleEmitter"); poeira.Texture = "rbxasset://textures/particles/smoke_main.dds"
	poeira.Rate = 0; poeira.Lifetime = NumberRange.new(0.8, 1.4); poeira.Speed = NumberRange.new(3, 7); poeira.SpreadAngle = Vector2.new(60, 60)
	poeira.Size = NumberSequence.new(2.5, 6); poeira.Transparency = NumberSequence.new(0.4, 1); poeira.Color = ColorSequence.new(Color3.fromRGB(235, 240, 250))
	poeira.EmissionDirection = Enum.NormalId.Top; poeira.Acceleration = V3(0, 3, 0)
	local pp = dr.PrimaryPart or cab
	local apo = Instance.new("Attachment"); apo.Position = V3(0, -pp.Size.Y / 2 + 0.3, 0); apo.Parent = pp; poeira.Parent = apo
	Dragao.poeira = poeira
	RunS.RenderStepped:Connect(function(dt)
		local t = os.clock()
		local b = math.sin(t * (Dragao.acordado and 4 or 1.6))
		for _, me in ipairs(resp) do me.Scale = V3(1 + 0.02 * b, 1 + 0.05 * b, 1 + 0.015 * b) end
		if not Dragao.acordado then
			if z and tl then
				local c = (t * 0.4) % 1
				z.StudsOffset = V3(1.5 + c * 1.5, 4 + c * 3.5, 0)
				tl.TextTransparency = c * c; tl.TextStrokeTransparency = c * c
			end
			return
		end
		-- movimento pela rota (acelera rapido: as criaturas tambem sao rapidas)
		if Dragao.rota then
			local alvo = Dragao.rota[Dragao.rotaI]
			local d = V3(alvo.X, 0, alvo.Z) - Dragao.pos
			if d.Magnitude < 2 and Dragao.rotaI < #Dragao.rota then Dragao.rotaI = Dragao.rotaI + 1 end
			alvo = Dragao.rota[Dragao.rotaI]; d = V3(alvo.X, 0, alvo.Z) - Dragao.pos
			local resto = d.Magnitude
			-- freia so perto do FIM da rota (nao em cada ponto do caminho)
			local falta, ant = resto, V3(alvo.X, 0, alvo.Z)
			for i = Dragao.rotaI + 1, #Dragao.rota do local q = V3(Dragao.rota[i].X, 0, Dragao.rota[i].Z); falta = falta + (q - ant).Magnitude; ant = q end
			local vAlvo = math.min(Dragao.velMax, math.sqrt(2 * 40 * math.max(falta - 0.1, 0)))
			if vAlvo > Dragao.vel then Dragao.vel = math.min(vAlvo, Dragao.vel + 45 * dt) else Dragao.vel = math.max(vAlvo, Dragao.vel - 60 * dt) end
			if resto > 0.05 then
				local yawAlvo = math.atan2(-d.X, -d.Z)
				Dragao.yaw = Dragao.yaw + Anim.angulo(yawAlvo - Dragao.yaw) * (1 - math.exp(-6 * dt))
				Dragao.pos = Dragao.pos + d.Unit * math.min(Dragao.vel * dt, resto)
			end
			if Dragao.rotaI == #Dragao.rota and resto < 0.1 then Dragao.rota = nil end
		else
			Dragao.vel = math.max(0, Dragao.vel - 60 * dt)
		end
		Dragao.lev = Dragao.lev + ((PULA and 0 or 1.3) - Dragao.lev) * (1 - math.exp(-4 * dt)) -- levanta o corpo ao acordar
		Dragao.fase = (Dragao.fase + Dragao.vel * dt / (PULA and 11 or 13)) % 1
		local g = math.clamp(Dragao.vel / 12, 0, 1)
		local f = Dragao.fase * math.pi * 2
		poeira.Rate = Dragao.vel > 18 and 70 or 0
		local baseCF = CFrame.new(Dragao.pos.X, 0, Dragao.pos.Z) * CFrame.Angles(0, Dragao.yaw, 0)
		local bob = math.abs(math.sin(f)) * (PULA or 0.7) * g
		for _, x in ipairs(pecas) do
			local e
			if x.g == "frente" then
				e = CFrame.new(0, math.max(0, math.sin(f)) * 1.1 * g, -math.cos(f) * 2.2 * g)
			elseif x.g == "tras" then
				e = CFrame.new(0, math.max(0, math.sin(f + 2.6)) * 1.1 * g, -math.cos(f + 2.6) * 2.2 * g)
			elseif x.g == "coxa" then
				e = CFrame.new(0, Dragao.lev * 0.6 + bob * 0.5, -math.cos(f + 2.6) * 1.2 * g)
			elseif x.g == "rabo" then
				e = CFrame.new(math.sin(t * 6 + x.rel.Position.Z * 0.5) * (0.3 + 0.6 * g), Dragao.lev + bob, 0)
			elseif x.g == "cabeca" then
				e = CFrame.new(0, Dragao.lev * 1.3 + bob + math.sin(f * 2) * 0.35 * g, 0)
			elseif PULA then
				-- pulo: sobe, inclina pra frente no ar e amassa um pouco quando bate no chao
				e = CFrame.new(0, bob, 0) * CFrame.Angles(-math.cos(f) * 0.12 * g, 0, math.sin(t * 2) * 0.03)
			else
				e = CFrame.new(0, Dragao.lev + bob, 0)
			end
			x.p.CFrame = baseCF * e * x.rel
		end
	end)
end)

-- ================= efeitos de velocidade (linhas, desfoque, poeira, rastro) =================
local velocidade
do
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") or Players.LocalPlayer:WaitForChild("PlayerGui", 2)
	local gui = Instance.new("ScreenGui"); gui.Name = "Velocidade"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false; gui.Enabled = false
	gui.Parent = pg or workspace.CurrentCamera
	local linhas = {}
	for i = 1, 34 do
		local f = Instance.new("Frame"); f.AnchorPoint = Vector2.new(0.5, 0.5); f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.fromRGB(255, 255, 255); f.Parent = gui
		linhas[i] = {f = f, ang = math.random() * math.pi * 2, r = 0.5 + math.random() * 0.4, vel = 1.2 + math.random() * 1.2}
	end
	local blur = Instance.new("BlurEffect"); blur.Size = 0; blur.Parent = cam
	local ligado, forca = false, 0
	RunS.RenderStepped:Connect(function(dt)
		forca = forca + ((ligado and 1 or 0) - forca) * (1 - math.exp(-5 * dt))
		blur.Size = 3 * forca
		gui.Enabled = forca > 0.02
		if not gui.Enabled then return end
		local tam = gui.AbsoluteSize
		local cx, cy = tam.X / 2, tam.Y / 2
		local raio = math.sqrt(cx * cx + cy * cy)
		for _, l in ipairs(linhas) do
			l.r = l.r + l.vel * dt
			if l.r > 1.05 then l.r = 0.45 + math.random() * 0.1; l.ang = math.random() * math.pi * 2; l.vel = 1.2 + math.random() * 1.2 end
			local comp = raio * 0.18 * l.r
			local d = raio * l.r
			l.f.Position = UDim2.fromOffset(cx + math.cos(l.ang) * d, cy + math.sin(l.ang) * d)
			l.f.Size = UDim2.fromOffset(comp, 2 + 2 * l.r)
			l.f.Rotation = math.deg(l.ang)
			l.f.BackgroundTransparency = 1 - forca * 0.55 * (l.r - 0.4) / 0.65
		end
	end)
	velocidade = function(ligar) ligado = ligar end
end
-- poeira/neve levantando do pe de um ator quando ele corre muito rapido
local function poeiraNoPe(a)
	if a.poeira then return end
	local at = Instance.new("Attachment"); at.Position = V3(0, -2.6, 0); at.Parent = a.hrp
	local e = Instance.new("ParticleEmitter"); e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rate = 0; e.Lifetime = NumberRange.new(0.5, 0.9); e.Speed = NumberRange.new(2, 4); e.SpreadAngle = Vector2.new(50, 50)
	e.Size = NumberSequence.new(0.8, 2.6); e.Transparency = NumberSequence.new(0.45, 1); e.Color = ColorSequence.new(Color3.fromRGB(235, 240, 250))
	e.EmissionDirection = Enum.NormalId.Top; e.Parent = at
	a.poeira = e
	RunS.RenderStepped:Connect(function() e.Rate = a.vel > 18 and 45 or 0 end)
end

-- ================= luz e cor por bioma (segue a camera) =================
do
	local Lighting = game:GetService("Lighting")
	local cc = Lighting:WaitForChild("CorBioma", 10)
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local C3 = Color3.fromRGB
	-- {tinta, cor da neblina, densidade, brilho}
	local PLOTS = {C3(255, 250, 240), C3(200, 220, 255), 0.3, 0}
	local BIOMAS = {
		{C3(245, 255, 235), C3(190, 225, 200), 0.32, 0},  -- Floresta
		{C3(255, 250, 235), C3(215, 235, 255), 0.28, 0},  -- Praia
		{C3(255, 238, 205), C3(240, 215, 170), 0.36, -0.01},  -- Deserto
		{C3(255, 240, 210), C3(230, 210, 160), 0.34, 0},  -- Savana
		{C3(228, 238, 255), C3(215, 230, 255), 0.4, -0.04},   -- Neve (sem estourar o branco)
		{C3(225, 240, 215), C3(150, 175, 140), 0.48, -0.02}, -- Pantano
		{C3(255, 205, 180), C3(150, 80, 60), 0.45, -0.04},   -- Vulcao
		{C3(225, 245, 255), C3(170, 220, 255), 0.36, -0.02},  -- Cristal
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

-- ================= claquete =================
-- tela branca por 2 quadros no comeco da cena: no video gravado, esse flash e o "0.0s" das marcas do Output
local function claquete()
	local g = Instance.new("ScreenGui"); g.Name = "Claquete"; g.IgnoreGuiInset = true; g.DisplayOrder = 100
	local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.new(1, 1, 1); f.BorderSizePixel = 0; f.Parent = g
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Anim.claquete()
	RunS.RenderStepped:Wait(); RunS.RenderStepped:Wait(); RunS.RenderStepped:Wait()
	g:Destroy()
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
	local CAB_DRAGAO = V3(NINHO.X + 5, 6.5, NINHO.Z) -- olhos do golem guardiao
	sam:colocar(V3(14, 0, -500), sam:yawPara(OVO))
	mae:colocar(V3(20, 0, -660), mae:yawPara(V3(12, 0, -600)))
	local cabSam = function() return sam:cabeca() end
	local cabMae = function() return mae:cabeca() end
	sam.marcar, mae.marcar = true, true -- so os principais anotam simbolos no Output
	task.wait(0.8)
	claquete()

	legenda("Corredor dos biomas")
	cam.FieldOfView = 70
	voo({{V3(0, 42, 40), V3(0, 0, -600)}, {V3(6, 18, -400), V3(6, 2, -560)}}, 4.5)

	legenda("Parado (respirando)")
	sam:olhar(CAB_DRAGAO)
	corte({alvo = cabSam, rel = sam, de = V3(2.5, 0.6, -8.5), para = V3(2, 0.4, -6.5), dur = 2.6, f0 = 45, f1 = 42})
	task.wait(2.6)

	legenda("Olhando pros lados (ninguem vendo?)")
	sam:olhar(nil)
	sam:expressao("malandro")
	corte({alvo = cabSam, rel = sam, de = V3(-1.4, 0.3, -4.6), para = V3(-1.1, 0.2, -4), dur = 2.6, f0 = 42, f1 = 40})
	sam:acao("olharLados")

	legenda("Andando")
	corte({alvo = cabSam, rel = sam, de = V3(8, 1.2, -4), dur = 1, f0 = 50, suave = 0.15})
	sam:irPara({V3(9, 0, -528)}, "andar")

	legenda("Na ponta do pe (pra nao acordar o guardiao)")
	sam:olhar(CAB_DRAGAO)
	sam:expressao("medo")
	corte({alvo = cabSam, rel = sam, de = V3(3.5, -0.6, -7), para = V3(2.6, -0.5, -5.5), dur = 3, f0 = 48, f1 = 44, suave = 0.2})
	sam:irPara({V3(5, 0, -544), V3(OVO.X + 2.1, 0, OVO.Z + 0.4)}, "fininho", true)
	task.wait(2.6)
	legenda("Guardiao dormindo")
	corte({alvo = function() return CAB_DRAGAO end, de = V3(7, 1.2, 7), para = V3(6, 1, 5.5), dur = 2.2, f0 = 46, f1 = 40})
	while sam.rota do task.wait() end
	sam:olhar(nil)
	sam:virarPara(OVO, true)

	legenda("Pegando o ovo")
	sam:expressao("malandro")
	corte({alvo = function() return sam:cabeca() - V3(0, 1, 0) end, rel = sam, de = V3(-3.6, 0.3, -3.8), para = V3(-2.9, 0.1, -3.1), dur = 1.6, f0 = 45, f1 = 40, suave = 0.3})
	sam:acao("pegar", {eventos = {pega = function() carregarOvo(sam, ovoM) end}})

	legenda("Comemorando")
	sam:expressao("feliz")
	corte({alvo = function() return sam:cabeca() + V3(0, 0.8, 0) end, rel = sam, de = V3(1.8, -1.7, -5.5), para = V3(1.5, -1.5, -4.6), dur = 1.8, f0 = 50, f1 = 46})
	sam:acao("comemorar")

	legenda("Correndo e freando (a mae viu)")
	mae:olhar(sam)
	mae:expressao("raiva")
	corte({alvo = cabMae, rel = mae, de = V3(2.5, 0.8, -11), dur = 1, f0 = 50, suave = 0.18})
	-- ela vem do fundo pela lateral (longe do dragao) e para do lado do Sam
	mae:irPara({V3(20, 0, -610), V3(17, 0, -575), V3(14, 0, -561)}, "correr")

	legenda("Apontando (brava)")
	mae:virarPara(sam)
	corte({alvo = cabMae, rel = mae, de = V3(1.4, 0.3, -4.6), para = V3(1.1, 0.2, -3.6), dur = 1.6, f0 = 42, f1 = 38})
	mae:acao("apontar", {async = true})
	task.wait(1.1)

	legenda("Susto")
	sam:olhar(mae)
	local paraMae = (mae.pos - sam.pos).Unit
	corte({alvo = cabSam, de = paraMae * 7 + V3(0, 0.3, 0), para = paraMae * 4 + V3(0, 0.1, 0), dur = 0.5, f0 = 46, f1 = 34})
	task.wait(0.25)
	sam:virarPara(mae)
	task.wait(0.3)
	tremida = 0.25
	sam:expressao("susto")
	sam:acao("susto")
	tremida = 0

	legenda("O guardiao acordou!")
	-- a gritaria acorda o dragao: os dois olham pra ele
	if Dragao.acordar then
		sam:olhar(function() return Dragao.cabeca() end); mae:olhar(function() return Dragao.cabeca() end)
		corte({alvo = function() return Dragao.cabeca() end, de = V3(9, 1.2, 6), para = V3(6.5, 0.8, 4.5), dur = 1.4, f0 = 50, f1 = 38})
		task.wait(0.5)
		Dragao.acordar()
		sam:expressao("gritando"); mae:expressao("susto")
		tremida = 0.35; task.wait(0.5); tremida = 0
		task.wait(0.6)
	end

	legenda("Fuga SUPER rapida")
	-- ordem da corrida: Sam na frente, a mae atras dele e o dragao atras dos dois. Todo mundo vai pros plots.
	sam:olhar(nil); mae:olhar(sam)
	sam:expressao("medo"); mae:expressao("gritando")
	poeiraNoPe(sam); poeiraNoPe(mae)
	rastro(sam, true); rastro(mae, true)
	velocidade(true)
	local fugaSam = {V3(8, 0, -530), V3(10, 0, -470), V3(10, 0, -160)}
	task.delay(0.35, function() mae:irPara({V3(13, 0, -540), V3(13, 0, -470), V3(13, 0, -172)}, "turbo") end)
	task.delay(2, function() if Dragao.correr then Dragao.correr({V3(-4, 0, -540), V3(3, 0, -480), V3(5, 0, -190)}, 35) end end)
	-- 1) na frente do Sam olhando pra tras: ele, a mae e o dragao vindo
	corte({alvo = cabSam, rel = sam, de = V3(3, 1.4, -16), para = V3(2.5, 1, -12), dur = 3, f0 = 62, f1 = 78, suave = 0.12})
	tremida = 0.05
	task.delay(3.4, function()
		-- 2) de lado, baixinho: a velocidade passando
		corte({alvo = function() return (sam:cabeca() + mae:cabeca()) / 2 end, rel = sam, de = V3(-16, -1.6, -3), para = V3(-14, -1.4, -6), dur = 3, f0 = 78, f1 = 86, suave = 0.15})
	end)
	task.delay(6.6, function()
		-- 3) atras do dragao, lente aberta: o bicho enorme correndo atras dos dois pelo corredor gigante
		if Dragao.model then
			corte({alvo = function() return Dragao.pos + V3(0, 6, 0) end, rel = Dragao, de = V3(-5, 2.5, 22), dur = 1, f0 = 82, suave = 0.12, mira = V3(0, -2, -60), miraRel = true})
		end
	end)
	sam:irPara(fugaSam, "turbo")
	tremida = 0
	velocidade(false)
	task.wait(0.8)
	rastro(sam, false); rastro(mae, false)
	legenda(MODO == "dragao" and "Fim do teste" or "")
	print("[CENA] fim")
end

-- ================= telas de corte: COMECAR / ACABOU =================
-- Tela preta com texto grande: na edicao, corta tudo antes do COMECAR e depois do ACABOU.
local telaGui, telaTxt
local function tela(texto)
	if not telaGui then
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") or Players.LocalPlayer:WaitForChild("PlayerGui", 2)
		telaGui = Instance.new("ScreenGui"); telaGui.Name = "TelaCorte"; telaGui.IgnoreGuiInset = true; telaGui.DisplayOrder = 90; telaGui.ResetOnSpawn = false
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.new(0, 0, 0); f.BorderSizePixel = 0; f.Parent = telaGui
		telaTxt = Instance.new("TextLabel"); telaTxt.Size = UDim2.fromScale(0.8, 0.3); telaTxt.Position = UDim2.fromScale(0.1, 0.35)
		telaTxt.BackgroundTransparency = 1; telaTxt.TextScaled = true; telaTxt.Font = Enum.Font.FredokaOne
		telaTxt.TextColor3 = Color3.new(1, 1, 1); telaTxt.Parent = f
		telaGui.Parent = pg or cam
	end
	telaGui.Enabled = texto ~= nil
	if texto then telaTxt.Text = texto end
end

-- teleporta no meio de um corte de camera (mantem a velocidade e a rota)
local function teleporta(a, p) a.pos = V3(p.X, 0, p.Z) end
local function ator(nome) return atores[nome] end
local function esperaAtor(nome, max)
	local t0 = os.clock()
	while not atores[nome] and os.clock() - t0 < (max or 10) do task.wait(0.2) end
	return atores[nome]
end
-- camera parada num ponto olhando pra outro (plano fixo)
local function fixo(pos, olha, fov)
	corte({alvo = function() return olha end, de = pos - olha, dur = 0.01, f0 = fov or 50})
end
-- poeira forte (puf) num ponto do chao
local function puf(p, cor, qtd)
	local pe = Instance.new("Part"); pe.Anchored = true; pe.CanCollide = false; pe.Transparency = 1; pe.Size = V3(1, 1, 1)
	pe.CFrame = CFrame.new(p); pe.Parent = workspace
	local e = Instance.new("ParticleEmitter"); e.Texture = "rbxasset://textures/particles/smoke_main.dds"; e.Rate = 0
	e.Lifetime = NumberRange.new(0.6, 1.1); e.Speed = NumberRange.new(6, 14); e.SpreadAngle = Vector2.new(180, 30)
	e.Size = NumberSequence.new(2, 5); e.Transparency = NumberSequence.new(0.3, 1); e.Color = ColorSequence.new(cor or Color3.fromRGB(240, 240, 240))
	e.Parent = pe; e:Emit(qtd or 40)
	task.delay(2, function() pe:Destroy() end)
end

local function roteiroVideo()
	-- ROTEIRO (cada plano tem motivo; quem foge corre na frente; algo acontece a cada 1,5-2 s; nada de texto na tela)
	-- 1 esteira (gancho, a regra entra na edicao) / 2 todo mundo correndo + TOP runners cruzando / 3 o Zeca para e e
	-- lancado pro ceu / 4 Sam pula da esteira / 5 corredor: as TOP passam voando / 6 Neve: pega o ovo dourado SEM parar /
	-- 7 guardiao acorda / 8 fuga + corredora TOP passa os dois, guardiao nao sai do corredor / 9 plot: solta o ovo e
	-- o ovo do like cai do ceu / 10 volta pra esteira (mesmo plano do comeco = loop) / ACABOU
	if not sam then warn("[DIRETOR] Sam nao carregou"); return end
	tela("CARREGANDO...")
	local zeca = esperaAtor("Zeca_Noob", 15)
	local agnes = esperaAtor("Agnes_Turbo", 8)
	local uma = esperaAtor("Uma_Relampago", 4)
	local pista = esperaAtor("Pista_Dourada", 4)
	task.wait(1.5)
	-- limites do mapa: ninguem atravessa as paredes do corredor nem do retangulo
	Anim.limite = function(p)
		if p.Z < 0 then return V3(math.clamp(p.X, -38.5, 38.5), 0, p.Z) end
		return V3(math.clamp(p.X, -102, 102), 0, math.min(p.Z, 86))
	end
	sam.marcar = true

	-- ---------- posicoes iniciais ----------
	local EST = V3(-24, 0, 37) -- esteira 2 (a do Sam)
	local PAINEL = V3(-24, 4.2, 30.7)
	local est2 = workspace.Mapa.Esteiras:FindFirstChild("Esteira_2")
	local tela2 = est2 and est2:FindFirstChild("Painel") and est2.Painel:FindFirstChild("Tela") and est2.Painel.Tela:FindFirstChild("Vel")
	local mais2 = est2 and est2:FindFirstChild("Mais") and est2.Mais:FindFirstChildOfClass("TextLabel")
	sam:colocar(EST, 0)
	local samNaEsteira = true
	local info = {vel = 26, pop = 0}; velEsteira[2] = info
	sam:naEsteira(26, 0.8)
	sam:expressao("raiva")
	task.spawn(function() -- velocidade subindo sem parar no painel
		local speed = 980
		while true do
			if samNaEsteira then
				speed = speed + 1
				if tela2 then tela2.Text = "SPEED " .. speed end
				if mais2 then mais2.Text = "+1 SPEED" end
				info.pop = os.clock(); info.vel = 26
			else info.vel = 0 end
			task.wait(0.18)
		end
	end)
	local NINHO = workspace.Mapa:GetAttribute("Ninho") or V3(-14, 0, -556)
	local OVO = V3(NINHO.X + 14, 0, NINHO.Z)
	local CAB_G = V3(NINHO.X + 5, 6.5, NINHO.Z)
	for i, a in ipairs({agnes, uma}) do if a then a.livre = false; teleporta(a, V3(-58, 0, 21.5 + i * 2.5)) end end
	if pista then pista.livre = false; teleporta(pista, V3(30, 0, -300)) end
	if mae then mae:colocar(V3(0, 0, -1040), 0); task.spawn(function() while true do mae:irPara({V3(-15, 0, -1040)}, "correr"); mae:irPara({V3(15, 0, -1040)}, "correr") end end) end
	local cabSam = function() return sam:cabeca() end
	task.wait(1)

	-- ---------- COMECAR + flash branco (ponto zero) ----------
	tela("COMEÇAR")
	print("[MARCA] COMECAR (tela preta: corte tudo antes daqui)")
	task.wait(1.5)
	-- plano 1 ja montado atras da tela: Sam correndo na esteira, de frente
	local P1 = {alvo = cabSam, rel = sam, de = V3(4.6, 0.3, -5), para = V3(3.8, 0.1, -4.2), dur = 3, f0 = 48, f1 = 42}
	corte(P1)
	RunS.RenderStepped:Wait()
	tela(nil)
	claquete()
	Anim.marca("Cena", "REGRA na tela (edicao): NESSE SERVIDOR E PROIBIDO PARAR DE CORRER")

	-- 1) gancho: correndo na esteira, a velocidade nao para de subir
	tremida = 0.06
	task.wait(2.2)
	-- 1b) por cima do ombro: o painel subindo
	corte({alvo = function() return PAINEL end, de = V3(3.2, 2.2, 8.5), para = V3(2.4, 1.6, 6.8), dur = 1.3, f0 = 46, f1 = 40})
	task.wait(1.3)
	tremida = 0

	-- 2) todo mundo correndo + as TOP runners cruzando o retangulo (mais rapidas que todo mundo)
	Anim.marca("Cena", "plano geral: todo mundo correndo")
	corte({alvo = function() return V3(0, 2, 30) end, de = V3(-6, 20, -34), para = V3(6, 16, -30), dur = 2.6, f0 = 62, f1 = 58})
	for i, a in ipairs({agnes, uma}) do
		if a then task.delay((i - 1) * 0.35, function() a:irPara({V3(58, 0, 21.5 + i * 2.5)}, "top") end) end
	end
	task.wait(2.6)
	for _, a in ipairs({agnes, uma}) do if a then a.livre = false end end

	-- 3) o Zeca PARA pra descansar... e e lancado pro ceu (a regra e serio)
	if zeca then
		zeca.livre = false
		teleporta(zeca, V3(-36, 0, 27))
		zeca:irPara({V3(-8, 0, 27)}, "correr", true)
		corte({alvo = function() return zeca:cabeca() end, de = V3(5, 0.2, -7.5), para = V3(4, 0, -6), dur = 2, f0 = 48, f1 = 44})
		local tz = os.clock()
		while zeca.rota and os.clock() - tz < 3 do task.wait() end
		zeca:expressao("normal")
		Anim.marca("Zeca_Noob", "PAROU (interrogacao.png)")
		zeca:acao("olharLados", {async = true})
		task.wait(1.1)
		Anim.marca("Zeca_Noob", "LANCADO pro ceu (exclamacao.png + som)")
		zeca:expressao("susto")
		local base = zeca.pos
		fixo(V3(-1.5, 3.2, 20), V3(-8, 7, 27), 60)
		tremida = 0.3
		puf(base + V3(0, 0.5, 0))
		zeca.semColisao = true
		local t0 = os.clock()
		while os.clock() - t0 < 1.4 do
			local t = os.clock() - t0
			zeca.chao = 70 * t * t + 18 * t
			zeca.yawAlvo = zeca.yawAlvo + 0.5
			RunS.RenderStepped:Wait()
		end
		tremida = 0
		zeca.model.Parent = nil
	end

	-- 4) o Sam pula da esteira e corre pro corredor
	sam:expressao("malandro")
	samNaEsteira = false
	sam:naEsteira(nil)
	sam:irPara({V3(-19.5, 0, 39.5), V3(-10, 0, 28), V3(2, 0, 8), V3(4, 0, -12), V3(4, 0, -440)}, "turbo", true)
	task.spawn(function() -- desce da lona quando sai dela
		while sam.pos.X < -21 do task.wait() end
		sam.chao = 0
	end)
	velocidade(true); rastro(sam, true)
	corte({alvo = cabSam, de = V3(9, 0.6, -9), para = V3(7, 0.4, -10), dur = 2.4, f0 = 52, f1 = 60, suave = 0.2})
	task.wait(2.4)

	-- 5) corredor: as TOP runners vem de tras e passam o Sam voando
	teleporta(sam, V3(4, 0, -60))
	sam:irPara({V3(4, 0, -440)}, "turbo", true)
	for i, a in ipairs({agnes, uma}) do
		if a then
			teleporta(a, V3(8 + i * 4, 0, -24 - i * 3))
			a:irPara({V3(8 + i * 4, 0, -400), V3(30, 0, -380), V3(30, 0, -10)}, "top", true)
		end
	end
	Anim.marca("Cena", "TOP runners passando o Sam")
	corte({alvo = cabSam, rel = sam, de = V3(3, 1.4, -15), para = V3(2.5, 1, -12), dur = 3.2, f0 = 62, f1 = 76, suave = 0.12})
	task.wait(3.2)
	for _, a in ipairs({agnes, uma}) do if a then task.delay(6, function() a.livre = true end) end end

	-- 6) Neve: pega o ovo dourado SEM PARAR, bem na cara do guardiao dormindo
	teleporta(sam, V3(8, 0, -486))
	sam:irPara({V3(6, 0, -530), V3(2.2, 0, -553.2), V3(6, 0, -564), V3(13, 0, -557), V3(12, 0, -520), V3(6, 0, -440), V3(6, 0, -250)}, "turbo", true)
	sam:expressao("medo")
	fixo(V3(-12.5, 4.2, -545), V3(2, 3, -553), 54)
	Anim.marca("Cena", "guardiao dormindo (zzz.png)")
	local tp = os.clock()
	while (sam.pos - OVO).Magnitude > 3.8 and os.clock() - tp < 4 do task.wait() end
	-- pega correndo: o ovo voa do chao pra barriga em 0,18 s
	do
		local off, torso = offsetOvo(sam, ovoM)
		local c0 = ovoM:GetPivot()
		local t0 = os.clock()
		while os.clock() - t0 < 0.18 do
			local e = (os.clock() - t0) / 0.18
			if torso then ovoM:PivotTo(c0:Lerp(torso.CFrame * off, e)) end
			RunS.RenderStepped:Wait()
		end
		carregarOvo(sam, ovoM)
	end
	-- com o ovo ele ainda nao sabe do perigo: faz a curva correndo normal (o turbo vem quando o guardiao acorda)
	sam:irPara({V3(6, 0, -564), V3(13, 0, -557), V3(12, 0, -520), V3(8, 0, -480)}, "correr", true)
	sam:expressao("malandro")
	corte({alvo = cabSam, rel = sam, de = V3(-3, 0.2, -5.5), para = V3(-2.6, 0.1, -4.6), dur = 0.9, f0 = 48, f1 = 44})
	task.wait(0.9)

	-- 7) o guardiao acorda
	corte({alvo = function() return Dragao.cabeca() end, de = V3(8, 1, 5), para = V3(6, 0.6, 3.6), dur = 1.4, f0 = 50, f1 = 40})
	task.wait(0.3)
	if Dragao.acordar then Dragao.acordar() end
	tremida = 0.35
	task.delay(0.3, function()
		-- levanta e ja sai correndo atras (mais rapido que o Sam pra encostar nele)
		if Dragao.correr then Dragao.correr({V3(0, 0, -540), V3(4, 0, -510), V3(4, 0, -260)}, 41) end
		-- nunca encosta no Sam: perto dele (menos de 15 studs) corre na mesma velocidade que ele
		task.spawn(function()
			while Dragao.rota do
				Dragao.velMax = ((sam.pos - Dragao.pos).Magnitude < 15) and 33 or 41
				task.wait()
			end
		end)
	end)
	task.wait(0.7)
	tremida = 0
	sam:expressao("gritando")
	sam:olhar(function() return Dragao.cabeca() end)
	sam:irPara({V3(8, 0, -480), V3(6, 0, -440), V3(6, 0, -250)}, "turbo", true)
	corte({alvo = cabSam, rel = sam, de = V3(1.6, 0.4, -5.2), para = V3(1.3, 0.3, -4.4), dur = 1.1, f0 = 46, f1 = 42})
	task.wait(1.1)

	-- 8) fuga: Sam na frente, guardiao atras; a corredora TOP passa os dois
	sam:olhar(nil); sam:expressao("medo")
	corte({alvo = cabSam, rel = sam, de = V3(2.5, 1.6, -17), para = V3(2.2, 1.2, -13), dur = 2.4, f0 = 64, f1 = 78, suave = 0.12})
	tremida = 0.05
	task.wait(2.4)
	-- corte: os dois ja perto da saida do corredor (mesma distancia entre eles)
	local gap = math.clamp((sam.pos - Dragao.pos).Magnitude, 16, 30)
	teleporta(sam, V3(6, 0, -150))
	-- uma rota so ate a esteira: ele nunca para (corredor -> plot dele -> solta o ovo -> volta pra esteira)
	sam:irPara({V3(4, 0, -20), V3(-10, 0, 4), V3(-40, 0, 18), V3(-58, 0, 22), V3(-68, 0, 22), V3(-76, 0, 15), V3(-84, 0, 19),
		V3(-82, 0, 27), V3(-72, 0, 26), V3(-60, 0, 22), V3(-45, 0, 40), V3(-36, 0, 49), V3(-24, 0, 50), V3(-24, 0, 44), V3(-24, 0, 37.2)}, "turbo", true)
	local rotaFinal = sam.rota
	task.spawn(function()
		-- sobe na lona por tras e, quando a rota acaba, ja volta a correr na esteira (sem parar nem 1 quadro)
		while sam.rota == rotaFinal do
			if sam.pos.Z < 45.6 and math.abs(sam.pos.X + 24) < 2.8 then sam.chao = 0.8 end
			task.wait()
		end
		sam:colocar(EST, 0); sam.chao = 0.8
		sam:naEsteira(26, 0.8); samNaEsteira = true
		rastro(sam, false); sam:expressao("raiva")
	end)
	Dragao.pos = V3(4, 0, -150 - gap)
	if Dragao.correr then Dragao.correr({V3(4, 0, -28)}, 33) end
	if pista then
		teleporta(pista, V3(14, 0, -150 - gap - 30))
		pista:irPara({V3(14, 0, -20), V3(40, 0, 14), V3(50, 0, 30)}, "top", true)
		task.delay(5, function() pista.livre = true end)
	end
	Anim.marca("Cena", "corredora TOP passa o Sam e o guardiao")
	corte({alvo = cabSam, rel = sam, de = V3(-14, -1.4, -3), para = V3(-13, -1.3, -6), dur = 2.6, f0 = 76, f1 = 84, suave = 0.15})
	task.wait(2.6)
	-- o guardiao nao sai do corredor: para na saida e fica bravo
	fixo(V3(-14, 6, 24), V3(0, 3, -16), 62)
	tremida = 0
	while Dragao.rota do task.wait() end
	Anim.marca("Guardiao", "PAROU na saida do corredor (irritado.png)")
	tremida = 0.3; task.wait(0.5); tremida = 0
	task.wait(0.4)

	-- 9) no plot do Sam: solta o ovo correndo... e o ovo do LIKE cai do ceu
	velocidade(false)
	local te = os.clock()
	while sam.pos.X > -54 and os.clock() - te < 4 do task.wait() end
	sam:expressao("feliz")
	fixo(V3(-92, 7, 25), V3(-70, 2, 20), 56)
	Anim.marca("Cena", "Sam entra no plot dele")
	te = os.clock()
	while (sam.pos - V3(-80, 0, 17)).Magnitude > 2.5 and os.clock() - te < 4 do task.wait() end
	soltarOvo(sam)
	ovoNoChao(ovoM, V3(-80, 0, 13.5))
	Anim.marca("Sam", "SOLTOU o ovo no plot (coracoes.png)")
	te = os.clock()
	while (sam.pos - V3(-72, 0, 26)).Magnitude > 3 and os.clock() - te < 4 do task.wait() end
	-- ovo do like: cai do ceu no plot (na edicao: o botao de like vira esse ovo)
	local LIKE = V3(-85, 0, 24)
	fixo(V3(-73, 2.6, 15), V3(-85, 6, 24), 62)
	local ovoLike = Instance.new("Model"); ovoLike.Name = "OvoDoLike"
	local casca = Instance.new("Part"); casca.Name = "Casca"; casca.Anchored = true; casca.CanCollide = false
	casca.Size = V3(3, 3.9, 3); casca.Color = Color3.fromRGB(240, 50, 60); casca.Material = Enum.Material.SmoothPlastic; casca.Parent = ovoLike
	local malha = Instance.new("SpecialMesh"); malha.MeshType = Enum.MeshType.Sphere; malha.Parent = casca
	for _, q in ipairs({{0.9, 0.6, -1.2}, {-1, 0.2, -1}, {0.2, 1.3, -1.1}, {-0.4, -0.7, -1.3}}) do
		local pinta = Instance.new("Part"); pinta.Anchored = true; pinta.CanCollide = false; pinta.Size = V3(0.7, 0.7, 0.3)
		pinta.Color = Color3.new(1, 1, 1); pinta.Material = Enum.Material.SmoothPlastic
		local mp = Instance.new("SpecialMesh"); mp.MeshType = Enum.MeshType.Sphere; mp.Parent = pinta
		pinta.CFrame = CFrame.new(q[1], q[2], q[3]); pinta.Parent = ovoLike
	end
	local luz = Instance.new("PointLight"); luz.Color = Color3.fromRGB(255, 120, 130); luz.Range = 14; luz.Brightness = 1.2; luz.Parent = casca
	ovoLike.PrimaryPart = casca
	ovoLike:PivotTo(CFrame.new(LIKE + V3(0, 70, 0)))
	ovoLike.Parent = workspace
	task.wait(0.4)
	Anim.marca("Cena", "LIKE VIRA OVO (edicao: botao de like caindo e virando esse ovo)")
	local t0 = os.clock()
	while true do
		local t = math.min(1, (os.clock() - t0) / 1.1)
		ovoLike:PivotTo(CFrame.new(LIKE + V3(0, 1.95 + 68 * (1 - t * t), 0)) * CFrame.Angles(0, t * 6, 0))
		if t >= 1 then break end
		RunS.RenderStepped:Wait()
	end
	tremida = 0.25; puf(LIKE + V3(0, 0.5, 0), Color3.fromRGB(255, 200, 210), 50)
	for i = 1, 12 do -- quica (amassa e volta)
		local k = math.sin(i / 12 * math.pi) * (1 - i / 12)
		malha.Scale = V3(1 + 0.25 * k, 1 - 0.3 * k, 1 + 0.25 * k)
		RunS.RenderStepped:Wait()
	end
	malha.Scale = V3(1, 1, 1); tremida = 0
	task.wait(1)

	-- 10) loop: o Sam ja esta de volta na esteira, mesmo plano do comeco
	te = os.clock()
	while not samNaEsteira and os.clock() - te < 6 do task.wait() end
	corte(P1)
	tremida = 0.06
	task.wait(2.2)
	tremida = 0
	Anim.marca("Cena", "fim (mesmo plano do comeco = loop)")
	tela("ACABOU")
	print("[MARCA] ACABOU (tela preta: corte tudo depois daqui)")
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
elseif MODO == "dragao" then
	roteiro()
else
	roteiroVideo()
end
