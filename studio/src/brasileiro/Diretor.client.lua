-- Diretor do video "Nessa cidade, todo mundo era gringo. Menos ele!" (26/12)
-- Anima todo mundo por codigo (modulo Anim) e controla a camera. Grave com o OBS a partir do Play.
-- O som NAO sai do jogo: vozes, narrador, legendas e sons entram na edicao. As marcas do Output
-- ([MARCA] 12.4s FALA t01 ...) dizem em que segundo entra cada fala (contando do flash branco).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local Anim = require(RS:WaitForChild("Anim"))
local V3 = Vector3.new
local rgb = Color3.fromRGB

local cam = workspace.CurrentCamera
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(V3(-44, 30, -20), V3(-44, 0, 30))

print("[DIRETOR] esperando os personagens carregarem...")
while not RS:GetAttribute("Pronto") do task.wait(0.1) end
local MODO = RS:GetAttribute("Modo") or "cena"
local pasta = workspace:WaitForChild("Atores")
local mapa = workspace:WaitForChild("Mapa")
local atores = {}
local function liga(m)
	if atores[m.Name] then return atores[m.Name] end
	m:WaitForChild("HumanoidRootPart", 5)
	local a = Anim.novo(m)
	if a then atores[m.Name] = a; a.nome = m.Name else warn("[DIRETOR] nao deu pra animar " .. m.Name) end
	return a
end
for _, m in ipairs(pasta:GetChildren()) do liga(m) end
pasta.ChildAdded:Connect(function(m) task.wait(0.2); liga(m) end)
Anim.ligar()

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
	local cf = CFrame.lookAt(alvo + off, alvo + mira)
	if tremida > 0 then cf = cf * CFrame.new((math.random() - 0.5) * tremida, (math.random() - 0.5) * tremida, 0) end
	if s.suave and s.inicio then cam.CFrame = cam.CFrame:Lerp(cf, s.suave) else cam.CFrame = cf; s.inicio = true end
	local f0 = s.f0 or 50
	cam.FieldOfView = f0 + ((s.f1 or f0) - f0) * e
end)
-- plano fixo: camera parada em pos olhando pra olha (com um empurraozinho lento pra nada ficar parado)
local function fixo(pos, olha, fov, empurra)
	local de = pos - olha
	corte({alvo = function() return olha end, de = de, para = de * (empurra or 0.94), dur = 2.5, f0 = fov or 50, f1 = (fov or 50) - 2})
end
-- camera presa num ator (offset no espaco dele: -Z e a frente dele)
local function segue(a, de, para, dur, fov0, fov1, altura)
	corte({alvo = function() return a.pos + V3(0, altura or 4.6, 0) end, rel = a, de = de, para = para or de, dur = dur or 2, f0 = fov0 or 50, f1 = fov1 or fov0 or 50, suave = 0.25})
end
-- close no rosto (de frente pra ele)
local function close(a, dist, lado, fov)
	corte({alvo = function() return a:cabeca() end, rel = a, de = V3(lado or 0.8, 0.25, -(dist or 4.2)), para = V3((lado or 0.8) * 0.8, 0.2, -(dist or 4.2) * 0.85), dur = 2, f0 = fov or 45, f1 = (fov or 45) - 3})
end

-- ================= telas de corte e claquete =================
local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui") or Players.LocalPlayer:WaitForChild("PlayerGui", 2)
local telaGui, telaTxt
local function tela(texto)
	if not telaGui then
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
local function claquete()
	local g = Instance.new("ScreenGui"); g.Name = "Claquete"; g.IgnoreGuiInset = true; g.DisplayOrder = 100
	local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.new(1, 1, 1); f.BorderSizePixel = 0; f.Parent = g
	g.Parent = pg
	Anim.claquete()
	RunS.RenderStepped:Wait(); RunS.RenderStepped:Wait(); RunS.RenderStepped:Wait()
	g:Destroy()
end

-- ================= ajudantes =================
local function ator(nome) return atores[nome] end
local function esperaAtor(nome, max)
	local t0 = os.clock()
	while not atores[nome] and os.clock() - t0 < (max or 10) do task.wait(0.2) end
	return atores[nome]
end
local function plano(nome) Anim.marca("PLANO", nome) end
-- fala: marca o segundo da fala no Output e espera o tempo dela (a voz entra na edicao)
local function fala(id, dur, quem)
	Anim.marca("FALA", id .. (quem and (" (" .. quem .. ")") or ""))
	task.wait(dur or 1)
end
local function narra(id, texto) Anim.marca("NARRADOR", id .. " " .. texto) end
local function hora(h) Lighting.ClockTime = h end
local function puf(p, cor, qtd)
	local pe = Instance.new("Part"); pe.Anchored = true; pe.CanCollide = false; pe.Transparency = 1; pe.Size = V3(1, 1, 1)
	pe.CFrame = CFrame.new(p); pe.Parent = workspace
	local e = Instance.new("ParticleEmitter"); e.Texture = "rbxasset://textures/particles/smoke_main.dds"; e.Rate = 0
	e.Lifetime = NumberRange.new(0.4, 0.8); e.Speed = NumberRange.new(4, 9); e.SpreadAngle = Vector2.new(180, 40)
	e.Size = NumberSequence.new(1, 2.6); e.Transparency = NumberSequence.new(0.3, 1); e.Color = ColorSequence.new(cor or rgb(250, 250, 250))
	e.Parent = pe; e:Emit(qtd or 20)
	task.delay(2, function() pe:Destroy() end)
end
local function aparece(modelo)
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") and p:GetAttribute("TranspFinal") then p.Transparency = p:GetAttribute("TranspFinal") end
	end
end
local function objeto(tam, cor, mat, forma)
	local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.Size = tam; p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic; if forma then p.Shape = forma end
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
-- monta um Model com PrimaryPart a partir de pecas {part, offset}
local function modelo(nome, pecas)
	local m = Instance.new("Model"); m.Name = nome
	local base = pecas[1][1]; base.Parent = m; m.PrimaryPart = base
	for i = 2, #pecas do
		local p, off = pecas[i][1], pecas[i][2]
		p.CFrame = base.CFrame * off; p.Parent = m
		local w = Instance.new("WeldConstraint"); w.Part0 = base; w.Part1 = p; w.Parent = p
		p.Anchored = false
	end
	m.Parent = workspace
	return m
end
local function grupo(nomes) local r = {} for _, n in ipairs(nomes) do local a = atores[n]; if a then table.insert(r, a) end end return r end

-- celular na mao
local function celular()
	local c = objeto(V3(0.5, 0.95, 0.12), rgb(20, 20, 24), Enum.Material.SmoothPlastic)
	local tela = objeto(V3(0.42, 0.82, 0.02), rgb(120, 200, 255), Enum.Material.Neon)
	return modelo("Celular", {{c}, {tela, CFrame.new(0, 0, -0.07)}})
end
-- prato de arroz e feijao (cresce)
local function prato()
	local p = objeto(V3(0.15, 2.6, 2.6), rgb(250, 250, 250), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	p.CFrame = CFrame.Angles(0, 0, math.rad(90))
	local arroz = objeto(V3(1.6, 0.6, 1.4), rgb(250, 250, 242), Enum.Material.Sand, Enum.PartType.Ball)
	local feijao = objeto(V3(1.3, 0.5, 1.2), rgb(80, 45, 30), Enum.Material.Sand, Enum.PartType.Ball)
	local m = modelo("Prato", {{p}, {arroz, CFrame.new(0.25, -0.4, 0.3)}, {feijao, CFrame.new(0.25, 0.45, -0.35)}})
	return m, arroz, feijao
end
-- tigela pra Emma na praia
local function tigela()
	local t = objeto(V3(1.6, 0.8, 1.6), rgb(240, 240, 240), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	t.CFrame = CFrame.Angles(0, 0, math.rad(90))
	local c = objeto(V3(1.4, 0.6, 1.4), rgb(80, 45, 30), Enum.Material.Sand, Enum.PartType.Ball)
	local a = objeto(V3(1.0, 0.5, 0.9), rgb(250, 250, 242), Enum.Material.Sand, Enum.PartType.Ball)
	return modelo("Tigela", {{t}, {c, CFrame.new(0.3, 0.2, 0)}, {a, CFrame.new(0.45, -0.3, 0.1)}})
end
-- mala do Jack
local function mala()
	local b = objeto(V3(1.6, 2.4, 0.8), rgb(60, 90, 140), Enum.Material.Fabric)
	local alca = objeto(V3(0.2, 1.4, 0.2), rgb(40, 40, 40), Enum.Material.Metal)
	return modelo("Mala", {{b}, {alca, CFrame.new(0, 1.8, 0)}})
end

-- ================= mar: ondas e respingos =================
local BEIRA = mapa:GetAttribute("Beira") or V3(0, 0, -194)
local function respingo(pos, qtd, grande)
	local pe = Instance.new("Part"); pe.Anchored = true; pe.CanCollide = false; pe.Transparency = 1; pe.Size = V3(grande and 40 or 70, 1, 2)
	pe.CFrame = CFrame.new(pos); pe.Parent = workspace
	local e = Instance.new("ParticleEmitter"); e.Texture = "rbxasset://textures/particles/smoke_main.dds"; e.Rate = 0
	e.Lifetime = NumberRange.new(0.5, 1.1); e.Speed = NumberRange.new(grande and 12 or 6, grande and 22 or 12); e.SpreadAngle = Vector2.new(40, 40)
	e.EmissionDirection = Enum.NormalId.Top; e.Acceleration = V3(0, -40, 0)
	e.Size = NumberSequence.new(grande and 2 or 1.2, 0.3); e.Transparency = NumberSequence.new(0.1, 1); e.Color = ColorSequence.new(rgb(235, 250, 255))
	e.Parent = pe; e:Emit(qtd or 60)
	task.delay(2.5, function() pe:Destroy() end)
end
-- uma onda chega na beira em `dur` segundos; grande = vai mais longe (molha quem esta perto)
local function onda(grande, dur)
	dur = dur or 1.5
	local alcance = grande and (BEIRA.Z + 9) or (BEIRA.Z - 1)
	local crista = objeto(V3(90, grande and 3.2 or 1.2, 3), rgb(245, 252, 255), Enum.Material.SmoothPlastic)
	crista.Transparency = 0.15; crista.Parent = workspace
	local corpo = objeto(V3(90, grande and 2.6 or 0.8, 6), rgb(60, 150, 180), Enum.Material.Glass)
	corpo.Transparency = 0.35; corpo.Parent = workspace
	local z0 = BEIRA.Z - 42
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local t = math.clamp((os.clock() - t0) / dur, 0, 1)
			local z = z0 + (alcance - z0) * t
			local alt = math.sin(t * math.pi) * (grande and 2.2 or 0.7) + (grande and 0.6 or 0.1)
			crista.CFrame = CFrame.new(BEIRA.X, alt, z)
			corpo.CFrame = CFrame.new(BEIRA.X, alt - 1, z - 3)
			if t >= 1 then break end
			RunS.RenderStepped:Wait()
		end
		respingo(V3(BEIRA.X, 0.6, alcance), grande and 160 or 50, grande)
		for i = 1, 12 do crista.Transparency = 0.15 + i / 12; corpo.Transparency = 0.35 + i / 18; RunS.RenderStepped:Wait() end
		crista:Destroy(); corpo:Destroy()
	end)
end
-- gotas pingando de quem tomou a onda
local function molhado(a, segundos)
	local cab = a.cab or a.hrp
	local e = Instance.new("ParticleEmitter"); e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = 35; e.Lifetime = NumberRange.new(0.4, 0.7); e.Speed = NumberRange.new(0, 1); e.Acceleration = V3(0, -30, 0)
	e.Size = NumberSequence.new(0.25, 0.1); e.Color = ColorSequence.new(rgb(170, 220, 255)); e.LightEmission = 0.3; e.Parent = cab
	task.delay(segundos or 6, function() e.Enabled = false; task.wait(1); e:Destroy() end)
end

-- ================= fogos =================
local CORES_FOGO = {rgb(255, 60, 60), rgb(255, 210, 40), rgb(60, 200, 90), rgb(80, 160, 255), rgb(255, 120, 220), rgb(255, 255, 255)}
local function foguete(centro)
	local cor = CORES_FOGO[math.random(#CORES_FOGO)]
	local p = objeto(V3(0.5, 0.5, 0.5), cor, Enum.Material.Neon, Enum.PartType.Ball); p.Parent = workspace
	local a0 = Instance.new("Attachment"); a0.Position = V3(0, 0.3, 0); a0.Parent = p
	local a1 = Instance.new("Attachment"); a1.Position = V3(0, -0.3, 0); a1.Parent = p
	local tr = Instance.new("Trail"); tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.5; tr.Color = ColorSequence.new(cor); tr.LightEmission = 1; tr.Parent = p
	local de = centro + V3(math.random(-40, 40), 0, math.random(-20, 20))
	local ate = de + V3(math.random(-6, 6), math.random(55, 85), math.random(-6, 6))
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local t = math.clamp((os.clock() - t0) / 1.1, 0, 1)
			p.Position = de:Lerp(ate, 1 - (1 - t) ^ 2)
			if t >= 1 then break end
			RunS.RenderStepped:Wait()
		end
		p.Transparency = 1
		local e = Instance.new("ParticleEmitter"); e.Texture = "rbxasset://textures/particles/sparkles_main.dds"; e.Rate = 0
		e.Lifetime = NumberRange.new(1.2, 1.8); e.Speed = NumberRange.new(20, 30); e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = V3(0, -8, 0); e.Drag = 1.5; e.Size = NumberSequence.new(1.4, 0.2); e.LightEmission = 1
		e.Color = ColorSequence.new(cor); e.Parent = p; e:Emit(140)
		local l = Instance.new("PointLight"); l.Color = cor; l.Range = 60; l.Brightness = 4; l.Parent = p
		for i = 1, 20 do l.Brightness = 4 * (1 - i / 20); RunS.RenderStepped:Wait() end
		task.wait(2); p:Destroy()
	end)
end
local fogosLigados = {}
local function fogos(id, centro, intervalo)
	fogosLigados[id] = true
	task.spawn(function() while fogosLigados[id] do foguete(centro); task.wait(intervalo or 0.35) end end)
end
local function paraFogos(id) fogosLigados[id] = nil end

-- ================= cenario: janelas, poste, relogio, telao =================
local function janelasAcesas(sim)
	for _, j in ipairs(mapa.Janelas:GetChildren()) do
		if sim then j.Material = Enum.Material.Neon; j.Color = rgb(255, 205, 120); j.Transparency = 0
		else j.Material = Enum.Material.Glass; j.Color = rgb(70, 90, 110); j.Transparency = 0.15 end
	end
end
local function janelasAcendendo()
	local lista = mapa.Janelas:GetChildren()
	for i = #lista, 2, -1 do local k = math.random(i); lista[i], lista[k] = lista[k], lista[i] end
	task.spawn(function()
		for i, j in ipairs(lista) do
			j.Material = Enum.Material.Neon; j.Color = rgb(255, 205, 120); j.Transparency = 0
			if i % 3 == 0 then task.wait(0.05) end
		end
	end)
end
local lampada = mapa.Praca:FindFirstChild("LampadaTavinho")
local piscando = false
local function piscaPoste(sim)
	piscando = sim
	if sim then
		task.spawn(function()
			while piscando do
				local on = math.random() > 0.35
				lampada.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
				local l = lampada:FindFirstChildOfClass("PointLight"); if l then l.Enabled = on end
				task.wait(math.random() * 0.25 + 0.05)
			end
			lampada.Material = Enum.Material.Neon
			local l = lampada:FindFirstChildOfClass("PointLight"); if l then l.Enabled = true end
		end)
	end
end
local REL = mapa.Relogio
local centroRel = REL:GetAttribute("Centro")
local function ponteiros(horas)
	local aH = (horas % 12) / 12 * math.pi * 2
	local aM = (horas % 1) * math.pi * 2
	REL.PonteiroHora.CFrame = CFrame.new(centroRel) * CFrame.Angles(0, 0, -aH) * CFrame.new(0, 0.55, -0.05)
	REL.PonteiroMinuto.CFrame = CFrame.new(centroRel) * CFrame.Angles(0, 0, -aM) * CFrame.new(0, 0.85, -0.07)
end
local txtTelao = mapa.Praca.Telao:FindFirstChildOfClass("SurfaceGui").Contagem

-- ================= elenco =================
local tav = esperaAtor("Tavinho", 20)
local tavB = esperaAtor("Tavinho_Branco", 10)
local oliver = esperaAtor("Oliver", 10)
local emma = esperaAtor("Emma", 10)
local walter = esperaAtor("Walter", 10)
local jack = esperaAtor("Jack", 10)
local cida = esperaAtor("Cida", 10)
task.wait(2) -- figurantes
for _, a in ipairs({tav, tavB, oliver, emma, walter, jack, cida}) do if a then a.marcar = true; a:expressao("normal") end end
local FORA = V3(300, 0, 500)
local function sumir(a) if a then a:colocar(FORA + V3(math.random(-30, 30), 0, math.random(-30, 30)), 0) end end

-- gringos: avatares reais + os de casaco (os nomes estao em ServerStorage > Personagens e na Cena)
local CLIENTES = grupo({"Dudu_Veloz", "Mel_Docinho", "Rafa_Gamer2011", "Leo_Sombra", "Juju_Corre", "Pedrinho_XP", "Gringo_Casaco1", "Gringo_Casaco2"})
local PUBLICO = grupo({"Kaka_Pro", "Bruninho_Zz", "Lulu_Estrela", "Caio_Turbinho", "Nina_Comprinhas", "Ryan_Flash", "Manu_Gelada", "Zeca_Noob",
	"Vini_Ninja", "Lara_Arcoiris", "Tito_Bigode", "Yasmin_XD", "Guto_Relampago", "Gringo_Casaco3", "Gringo_Casaco4", "Sam"})
local COSPLAY = grupo({"Agnes_Turbo", "Uma_Relampago", "Pista_Dourada"}) -- cosplay so de fundo
local BRASIL = grupo({"Kaka_Pro", "Lulu_Estrela", "Caio_Turbinho", "Yasmin_XD"}) -- emprestados pra praia do Brasil (a mae)

-- posicoes no cafe (mesas altas em x -57 e -31, z 30 e 38; corredor do meio livre)
local LUGARES_CAFE = {
	{V3(-60.5, 0, 30), V3(-57, 0, 30)}, {V3(-53.5, 0, 30), V3(-57, 0, 30)}, {V3(-60.5, 0, 38), V3(-57, 0, 38)}, {V3(-53.5, 0, 38), V3(-57, 0, 38)},
	{V3(-34.5, 0, 30), V3(-31, 0, 30)}, {V3(-27.5, 0, 30), V3(-31, 0, 30)}, {V3(-34.5, 0, 38), V3(-31, 0, 38)}, {V3(-27.5, 0, 38), V3(-31, 0, 38)},
}
local function arrumaCafe(acao)
	for i, a in ipairs(CLIENTES) do
		local l = LUGARES_CAFE[i]
		if l then
			a:colocar(l[1], a:yawPara(l[2]))
			a:olhar(nil); a:expressao("normal"); a:postura("xicara", true)
			if acao then a:acao(acao, {async = true, segurar = true}) end
		end
	end
	if emma then emma:colocar(V3(-44, 0, 48.6), 0); emma:expressao("normal") end
end
-- publico da festa na praca, em filas de frente pro palco (palco em z -100)
local function arrumaPraca()
	local i = 0
	for _, a in ipairs(PUBLICO) do
		local fila, col = math.floor(i / 6), i % 6
		a:colocar(V3(-12.5 + col * 5 + (fila % 2) * 2.5, 0, -82 + fila * 4.5), 0)
		a:olhar(nil); a:expressao("normal"); a:postura("xicara", false)
		i = i + 1
	end
	for k, a in ipairs(COSPLAY) do a:colocar(V3(-30 + k * 4, 0, -96), math.rad(-40)) end -- no fundo, conversando
	for k, a in ipairs(CLIENTES) do a:colocar(V3(25 + (k % 3) * 4, 0, -76 + math.floor(k / 3) * 4), math.rad(-20)); a:postura("xicara", false) end
end

-- ================= ROTEIRO =================
local function roteiro()
	if not tav then warn("[DIRETOR] Tavinho nao carregou"); return end
	tela("CARREGANDO...")
	task.wait(1.5)
	hora(9.5); janelasAcesas(false); ponteiros(15)
	arrumaCafe()
	for _, a in ipairs(PUBLICO) do sumir(a) end
	for _, a in ipairs(COSPLAY) do sumir(a) end
	sumir(tavB); sumir(oliver); sumir(walter); sumir(jack)
	if cida then cida:colocar(V3(600, 0, 8), math.pi) end
	tav:colocar(V3(-44, 0, 16), math.pi) -- na calcada, de frente pra porta do cafe
	task.wait(1)

	-- ---------- COMECAR + flash branco ----------
	tela("COMEÇAR")
	print("[MARCA] COMECAR (tela preta: corte tudo antes daqui)")
	task.wait(1.5)
	-- 1) GANCHO: o Tavinho ja entrando de bracos abertos, gritando. O cafe inteiro em silencio.
	fixo(V3(-44, 5.2, 42.5), V3(-44, 4.6, 24), 58, 0.9)
	tav:irPara({V3(-44, 0, 26.5)}, "andar", true)
	tav:expressao("sorrisao")
	tav:postura("bracosAbertos", true)
	RunS.RenderStepped:Wait()
	tela(nil)
	claquete()
	plano("1 gancho: Tavinho entra no cafe")
	narra("n01", "(entra depois do SHHH) Nessa cidade, todo mundo era gringo. Menos ele.")
	fala("t01", 2.6, "Tavinho: BOM DIAAA, MEU POVO!")
	-- todo mundo vira junto e faz SHHH
	plano("1b clientes viram e fazem SHHH")
	fixo(V3(-44, 6.8, 23.6), V3(-44, 4.2, 36), 70, 0.92)
	for _, a in ipairs(CLIENTES) do
		a:virarPara(tav.pos); a:expressao("raiva"); a:acao("shh", {async = true})
	end
	if emma then emma:expressao("raiva"); emma:acao("shh", {async = true}) end
	Anim.marca("SOM", "SHHH (varios, sintetizado na edicao)")
	task.wait(1.4)
	plano("1c close Tavinho sem graca")
	tav:postura("bracosAbertos", false)
	tav:expressao("sem_graca")
	close(tav, 4, 0.6, 42)
	task.wait(1.6)

	-- 2) MONTAGEM: ele nao consegue parar de ser brasileiro
	-- 2a) abraco no Walter (que so queria um aperto de mao)
	plano("2a abraco de urso no Walter")
	narra("n02", "E o Tavinho não conseguia parar de ser brasileiro.")
	for _, a in ipairs(CLIENTES) do a:olhar(nil); a:expressao("normal") end
	walter:colocar(V3(-16, 0, 17), walter:yawPara(V3(-30, 0, 17)))
	walter:postura("maoEstendida", true); walter:expressao("normal")
	tav:colocar(V3(-27, 0, 17), tav:yawPara(V3(-16, 0, 17)))
	tav:expressao("sorrisao")
	fixo(V3(-20, 4.8, 5), V3(-19.5, 4.2, 17), 52, 0.9)
	tav.semColisao = true
	tav:irPara({V3(-18.3, 0, 17)}, "correr", true)
	task.wait(0.55)
	tav:acao("abracar", {async = true})
	walter:postura("maoEstendida", false)
	walter:acao("tabua", {async = true}); walter:expressao("duro")
	task.wait(1.6)
	tav.semColisao = false
	-- 2b) prato de arroz e feijao ate o teto. Emma: "Black soup?"
	plano("2b prato de arroz e feijao")
	sumir(walter)
	tav:colocar(V3(-44, 0, 42), math.pi)
	tav:expressao("feliz"); tav:postura("prato", true)
	local mPrato, arroz, feijao = prato()
	tav:segurar(mPrato, CFrame.new(-0.9, 0.4, -0.9) * CFrame.Angles(0, 0, math.rad(90)))
	if emma then emma:colocar(V3(-44, 0, 48.6), 0); emma:olhar(function() return mPrato.PrimaryPart.Position end) end
	fixo(V3(-37.5, 6.2, 39.5), V3(-44, 5, 45), 50, 0.9)
	task.spawn(function()
		for i = 1, 40 do
			local k = 1 + i / 40 * 1.8
			arroz.Size = V3(1.6, 0.6, 1.4) * k
			feijao.Size = V3(1.3, 0.5, 1.2) * k
			RunS.RenderStepped:Wait(); RunS.RenderStepped:Wait()
		end
	end)
	task.wait(1.3)
	if emma then emma:expressao("susto") end
	fala("e01", 1.6, "Emma: Black soup?")
	tav:segurar(nil); tav:postura("prato", false); mPrato:Destroy()
	if emma then emma:olhar(nil); emma:expressao("normal") end
	-- 2c) restaurante fechado as cinco da tarde (ele chega as nove da noite)
	plano("2c restaurante fechado")
	hora(20.6); janelasAcesas(true)
	tav:colocar(V3(38, 0, 16), tav:yawPara(V3(44, 0, 21)))
	tav:expressao("feliz")
	fixo(V3(44, 5.4, 5), V3(43, 4.6, 20), 50, 0.9)
	tav:irPara({V3(44, 0, 20)}, "andar")
	tav:olhar(V3(44, 4.4, 22.5)); tav:expressao("susto")
	task.wait(0.5)
	tav:olhar(nil)
	tav:virarPara(V3(44, 0, 5), true)
	tav:postura("bracosAbertos", true); tav:expressao("raiva")
	close(tav, 4.6, 0.4, 45)
	fala("t02", 2.5, "Tavinho: Janta as cinco da tarde, gente?!")
	tav:postura("bracosAbertos", false)
	-- 2d) "vou ali e ja volto"... 3 horas depois, o Oliver esperando com teia
	plano("2d vou ali e ja volto")
	hora(15); janelasAcesas(false); ponteiros(15)
	oliver:colocar(V3(-3.5, 0, 17), oliver:yawPara(V3(-12, 0, 17))); oliver:expressao("normal")
	tav:colocar(V3(-11.5, 0, 17), tav:yawPara(V3(-3.5, 0, 17))); tav:expressao("feliz")
	fixo(V3(-7.5, 5, 2), V3(-7.5, 4.6, 17), 50, 0.92)
	tav:acao("acenar", {async = true})
	fala("t03", 2.0, "Tavinho: Vou ali e ja volto!")
	tav:irPara({V3(-45, 0, 17)}, "andar", true)
	task.wait(0.6)
	plano("2d relogio gira 3 horas")
	fixo(V3(-8, 12.5, 9.5), V3(-8, 12.5, 16.6), 38, 0.97)
	local t0 = os.clock()
	while os.clock() - t0 < 1.3 do
		local t = (os.clock() - t0) / 1.3
		ponteiros(15 + 3 * t); hora(15 + 3 * t)
		RunS.RenderStepped:Wait()
	end
	sumir(tav)
	plano("2d Oliver com teia")
	local teia = Instance.new("Model"); teia.Name = "Teia"; teia.Parent = workspace
	local cabO = oliver:cabeca()
	for k = 0, 5 do
		local ang = math.rad(-60 + k * 24)
		local ponta = cabO + V3(math.cos(ang) * 2.2 * 0.7, -math.abs(math.sin(ang)) * 1.6 - 0.4, 0.2)
		local meio = (cabO + V3(0, 0.9, 0) + ponta) / 2
		local fio = objeto(V3(0.05, 0.05, ((cabO + V3(0, 0.9, 0)) - ponta).Magnitude), rgb(245, 245, 245), Enum.Material.SmoothPlastic)
		fio.CFrame = CFrame.lookAt(meio, ponta); fio.Transparency = 0.2; fio.Parent = teia
	end
	oliver:expressao("duro")
	close(oliver, 4.8, -0.5, 46)
	task.wait(0.7); oliver:expressao("dormindo"); task.wait(0.25); oliver:expressao("duro")
	task.wait(0.7)
	teia:Destroy()

	-- 3) A FESTA DE ANO NOVO DA CIDADE: 21h as 21h30, em silencio
	plano("3 festa de ano novo silenciosa")
	hora(21.2); janelasAcesas(true)
	arrumaPraca()
	walter:colocar(V3(0, 0, -98.5), math.pi); walter.chao = 3; walter:expressao("normal")
	oliver:colocar(V3(18, 0, -70), math.rad(-150))
	tavB:colocar(V3(-6, 0, -58), 0); tavB:expressao("feliz")
	txtTelao.Text = "9:29"
	fixo(V3(0, 15, -44), V3(0, 5, -100), 55, 0.92)
	task.wait(1.3)
	plano("3b Walter no microfone")
	fixo(V3(5, 7.6, -87), V3(0, 7.2, -98.5), 42, 0.92)
	walter:acao("conversa", {async = true})
	fala("w01", 2.3, "Walter: Countdown in silence, please.")
	plano("3c contagem silenciosa no telao, palminha")
	fixo(V3(-14, 6, -66), V3(4, 5, -100), 55, 0.94)
	for _, a in ipairs(PUBLICO) do a:acao("palminha", {async = true}) end
	for n = 3, 1, -1 do txtTelao.Text = tostring(n); task.wait(0.7) end
	txtTelao.Text = "HAPPY NEW YEAR (quietly)"
	plano("3d Tavinho de branco sozinho no fundo")
	narra("n03", "Pro Tavinho, Ano Novo sem barulho não era Ano Novo.")
	tavB:expressao("triste"); tavB:postura("tristeOmbros", true)
	corte({alvo = function() return tavB:cabeca() end, rel = tavB, de = V3(1.5, 0.6, -7), para = V3(1, 0.4, -5), dur = 3, f0 = 45, f1 = 40})
	task.wait(2.8)

	-- 4) O CELULAR: a mae na praia do Brasil
	plano("4 Tavinho sozinho no poste com o celular")
	for _, a in ipairs(PUBLICO) do sumir(a) end
	for _, a in ipairs(CLIENTES) do sumir(a) end
	for _, a in ipairs(COSPLAY) do sumir(a) end
	sumir(walter); walter.chao = 0
	tavB:colocar(V3(-28.6, 0, -63.2), tavB:yawPara(V3(-20, 0, -66)))
	tavB:postura("tristeOmbros", false); tavB:postura("celular", true); tavB:expressao("triste")
	local cel = celular()
	tavB:segurar(cel, CFrame.new(0, -0.1, -0.35) * CFrame.Angles(math.rad(-70), 0, 0))
	close(tavB, 4, 1, 44)
	task.wait(1.2)
	plano("4b a mae na praia do Brasil (vai dentro do celular na edicao)")
	hora(23.5)
	local PBR = mapa:GetAttribute("PraiaBR") or V3(600, 0, 10)
	for k, a in ipairs(BRASIL) do
		a:colocar(PBR + V3(-9 + k * 4.5, 0, -10 - (k % 2) * 3), 0)
		a:expressao("sorrisao"); a:acao("dancar", {async = true, segurar = true})
	end
	cida:colocar(PBR + V3(0, 0, -2), math.pi); cida:expressao("sorrisao"); cida:postura("selfie", true)
	local celC = celular()
	cida:segurar(celC, CFrame.new(0, 0, -0.3) * CFrame.Angles(math.rad(-90), 0, 0))
	fogos("brasil", PBR + V3(0, 0, -70), 0.3)
	corte({alvo = function() return cida:cabeca() end, rel = cida, de = V3(0.3, 0.2, -3.6), para = V3(0.2, 0.15, -3.3), dur = 4, f0 = 55, f1 = 52})
	fala("c01", 4.0, "Dona Cida: Filho, cade a festa? Ta todo mundo aqui pulando onda!")
	paraFogos("brasil")
	for _, a in ipairs(BRASIL) do a:pararAcao("dancar") end
	plano("4c Tavinho: ta otima, mae")
	hora(21.4)
	tavB:expressao("sem_graca")
	close(tavB, 3.6, 0.7, 42)
	fala("t04", 1.8, "Tavinho: Ta otima, mae...")
	plano("4d plano alto: ele sozinho, poste piscando")
	tavB:expressao("triste")
	piscaPoste(true)
	corte({alvo = function() return tavB.pos + V3(0, 2, 0) end, de = V3(10, 22, 14), para = V3(8, 26, 12), dur = 2.4, f0 = 50, f1 = 46})
	task.wait(2.2)
	piscaPoste(false)

	-- 5) A IDEIA: "se nao tem festa brasileira... eu faco uma!"
	plano("5 a ideia")
	tavB:segurar(nil); cel:Destroy(); tavB:postura("celular", false)
	tavB:virarPara(V3(-36, 0, -66))
	tavB:expressao("determinado")
	corte({alvo = function() return tavB:cabeca() end, rel = tavB, de = V3(0.6, 0.1, -6), para = V3(0.3, 0.1, -3.2), dur = 3.2, f0 = 45, f1 = 40})
	fala("t05", 3.5, "Tavinho: Se nao tem festa brasileira... eu faco uma!")
	plano("5b montagem: caixa de som, bandeirinhas, arroz, brigadeiro")
	local FESTA = mapa.FestaTavinho
	tavB:expressao("sorrisao")
	fixo(V3(-26, 5, -50), V3(-34, 3, -59), 52, 0.92)
	aparece(mapa.CaixaSom); puf(V3(-33, 1, -60.5))
	tavB:acao("comemorar", {async = true})
	task.wait(0.9)
	fixo(V3(-24, 8, -55), V3(-33, 9.5, -57), 50, 0.94)
	aparece(FESTA.BandeirinhasFesta); puf(V3(-33, 10, -57), rgb(250, 230, 120))
	task.wait(0.9)
	fixo(V3(-36, 6.5, -52.5), V3(-36, 3.4, -58), 44, 0.94)
	for _, p in ipairs(FESTA:GetChildren()) do if p:IsA("BasePart") and p.Name ~= "Bandeirinha" and not p.Name:find("Brigadeiro") and p.Name ~= "Bandeja" then if p:GetAttribute("TranspFinal") then p.Transparency = 0 end end end
	puf(V3(-37.5, 4, -58))
	task.wait(0.9)
	for _, p in ipairs(FESTA:GetChildren()) do if p:IsA("BasePart") and (p.Name:find("Brigadeiro") or p.Name == "Bandeja") then p.Transparency = 0 end end
	puf(V3(-34.5, 3.6, -58), rgb(120, 80, 50))
	task.wait(0.9)
	plano("5c LIKE: placa cada like = 1 foguete")
	local placa = mapa.PlacaLike
	placa:PivotTo(CFrame.new(-31.5, 1.2, -64) * CFrame.Angles(0, math.rad(-30), 0))
	aparece(placa); puf(V3(-31.5, 3, -64), rgb(255, 255, 200))
	tavB:colocar(V3(-35, 0, -63), tavB:yawPara(V3(-26, 0, -52)))
	tavB:expressao("feliz"); tavB:acao("apontar", {async = true})
	fixo(V3(-27, 5.2, -53), V3(-33, 4.2, -63.5), 50, 0.92)
	narra("n04", "Se você é brasileiro, deixa o like pra ajudar o Tavinho!")
	Anim.marca("LIKE", "animacao do like/inscrever na edicao")
	task.wait(3.0)

	-- 6) A PERSEGUICAO: barulho e proibido
	plano("6 a batucada comeca")
	local cx = mapa.CaixaSom
	local tocando = true
	task.spawn(function()
		local i = 0
		while tocando do
			i = i + 1
			cx.Led.Color = CORES_FOGO[(i % #CORES_FOGO) + 1]
			task.wait(0.22)
		end
	end)
	local notas = Instance.new("ParticleEmitter"); notas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	notas.Rate = 18; notas.Lifetime = NumberRange.new(0.8, 1.2); notas.Speed = NumberRange.new(3, 6); notas.SpreadAngle = Vector2.new(30, 30)
	notas.Color = ColorSequence.new(rgb(60, 220, 90), rgb(255, 220, 40)); notas.LightEmission = 0.8; notas.Size = NumberSequence.new(0.6, 0.2); notas.Parent = cx.Corpo
	tavB:expressao("sorrisao"); tavB:acao("dancar", {async = true, segurar = true})
	Anim.marca("SOM", "batucada (som livre de direitos)")
	fixo(V3(-29, 4, -55), V3(-33, 2.5, -61), 48, 0.92)
	task.wait(1.4)
	plano("6b janelas da cidade acendem")
	fixo(V3(-104, 9, 2), V3(-104, 13, -22), 55, 0.95)
	janelasAcendendo()
	task.wait(1.4)
	plano("6c Oliver chega apitando: TOO LOUD")
	oliver:colocar(V3(-22, 0, -48), oliver:yawPara(tavB.pos))
	oliver:expressao("raiva")
	oliver:irPara({V3(-26, 0, -56)}, "correr", true)
	segue(oliver, V3(-2, 0.6, -7), V3(-1.5, 0.4, -5.5), 1.6, 48, 44, 4.8)
	task.wait(0.4)
	oliver:acao("apitar", {async = true})
	Anim.marca("SOM", "apito (som livre)")
	fala("o01", 1.6, "Oliver: TOO LOUD!")
	plano("6d Tavinho pega a caixa e foge")
	tocando = false
	tavB:pararAcao("dancar")
	tavB:expressao("susto")
	task.wait(0.25)
	tavB:postura("caixaOmbro", true)
	tavB:segurar(cx, CFrame.new(1.1, 2.4, 0.1), "peito")
	tavB:expressao("malandro")
	local ROTA_FUGA = {V3(-18, 0, -76), V3(-18, 0, -114), V3(0, 0, -132), V3(0, 0, -193)}
	tavB:irPara(ROTA_FUGA, "correr", true)
	segue(tavB, V3(-2.5, 1.5, -10), V3(-2, 1.2, -8), 2, 55, 58, 4.4)
	task.delay(0.8, function()
		oliver:expressao("raiva")
		oliver:irPara({V3(-18, 0, -70), V3(-18, 0, -114), V3(0, 0, -132), V3(0, 0, -176)}, "correr", true)
	end)
	task.wait(1.0)
	-- a placa de PROIBIDO BARULHO cai com o grave da caixa quando ele passa
	plano("6e placa PROIBIDO BARULHO cai")
	local placaP = mapa.Praca.PlacaProibido
	fixo(V3(-6, 4, -76), V3(-14, 4, -86), 55, 0.95)
	local tp = os.clock()
	while (tavB.pos - V3(-18, 0, -84)).Magnitude > 4 and os.clock() - tp < 3 do task.wait() end
	task.spawn(function()
		local base = placaP:GetPivot()
		local giro = base.Position - V3(0, 3, 0)
		for i = 1, 24 do
			local e = (i / 24) ^ 2
			placaP:PivotTo(CFrame.new(giro) * CFrame.Angles(math.rad(80 * e), 0, 0) * CFrame.new(0, 3, 0) * (base - base.Position))
			RunS.RenderStepped:Wait()
		end
		puf(giro + V3(0, 0.3, 2), rgb(220, 220, 220), 25)
	end)
	task.wait(0.9)
	plano("6f a cidade inteira vai atras, curiosa")
	for i, a in ipairs(PUBLICO) do
		a:colocar(V3(-20 + (i % 4) * 3.3, 0, -40 - math.floor(i / 4) * 3.4), math.pi)
		a:expressao(i % 3 == 0 and "susto" or "normal")
		a:irPara({V3(-20 + (i % 4) * 3.3, 0, -112 - math.floor(i / 4) * 3.4), V3(-6 + (i % 4) * 4, 0, -150 - math.floor(i / 4) * 3.4)}, "correr", true)
	end
	for i, a in ipairs(CLIENTES) do
		a:colocar(V3(-6 + (i % 4) * 3.3, 0, -34 - math.floor(i / 4) * 3.4), math.pi)
		a:irPara({V3(-6 + (i % 4) * 3.3, 0, -116 - math.floor(i / 4) * 3.4), V3(6 + (i % 4) * 4, 0, -152 - math.floor(i / 4) * 3.4)}, "correr", true)
	end
	walter:colocar(V3(-12, 0, -30), math.pi); walter:irPara({V3(-12, 0, -112), V3(-2, 0, -156)}, "correr", true)
	if emma then emma:colocar(V3(-16, 0, -28), math.pi); emma:irPara({V3(-16, 0, -112), V3(-8, 0, -158)}, "correr", true) end
	fixo(V3(-30, 10, -118), V3(-18, 4, -84), 55, 0.95)
	task.wait(1.6)
	plano("6g Tavinho chega na praia: mar na frente, sem saida")
	hora(23.98)
	local tpz = os.clock()
	while tavB.rota and os.clock() - tpz < 6 do task.wait() end
	tavB:virarPara(V3(0, 0, -260))
	segue(tavB, V3(4, 1.5, -8), V3(3, 1.2, -6.5), 2, 50, 46, 4.4)
	tavB:expressao("medo")
	task.wait(0.8)

	-- 7) AS SETE ONDAS
	plano("7 Oliver alcanca: Stop!")
	tavB:virarPara(oliver.pos, true)
	local tpo = os.clock()
	while oliver.rota and os.clock() - tpo < 4 do task.wait() end
	oliver:virarPara(tavB.pos)
	fixo(V3(1.6, 5.2, -200), V3(0, 4.4, -178), 46, 0.92) -- por cima do ombro do Tavinho (cabe no recorte vertical)
	fala("o02", 2.5, "Oliver: Stop! What are you doing?!")
	plano("7b Tavinho: pulando sete ondas")
	tavB:segurar(nil); tavB:postura("caixaOmbro", false)
	cx:PivotTo(CFrame.new(-4, 0.8, -186))
	tavB:expressao("sorrisao")
	close(tavB, 4.2, 0.8, 45)
	fala("t06", 3.6, "Tavinho: Pulando sete ondas! Da sorte o ano inteiro!")
	plano("7c 1, 2, 3 (a 3a molha o Oliver)")
	tavB:virarPara(V3(0, 0, -260), true)
	oliver:irPara({V3(4, 0, -189)}, "andar", true)
	fixo(V3(-14, 6, -176), V3(1, 2.5, -196), 55, 0.94)
	Anim.marca("FALA", "t07 (Tavinho: Um! Dois! Tres!) junto com os pulos")
	for n = 1, 3 do
		onda(n == 3, 1.2)
		task.wait(0.9)
		tavB:acao("pular", {async = true})
		Anim.marca("ONDA", tostring(n))
		task.wait(0.35)
	end
	task.wait(0.1)
	plano("7d o Oliver encharcado... e ri pela primeira vez")
	oliver:expressao("susto"); oliver:acao("susto", {async = true})
	molhado(oliver, 10)
	Anim.marca("SOM", "splash (som livre)")
	close(oliver, 4.6, -0.6, 45)
	task.wait(0.9)
	oliver:expressao("duro")
	task.wait(0.9)
	oliver:expressao("rindo"); oliver:acao("rir", {async = true})
	fala("o03", 2.6, "Oliver: (risada)")
	plano("7e Oliver pula a 4a junto")
	oliver:irPara({V3(4, 0, -194)}, "andar", true)
	oliver:virarPara(V3(4, 0, -260))
	fixo(V3(2, 4, -172), V3(2, 3, -196), 55, 0.94)
	onda(false, 1.2)
	task.wait(0.9)
	tavB:acao("pular", {async = true}); oliver:acao("pular", {async = true})
	Anim.marca("ONDA", "4")
	task.wait(0.6)
	plano("7f a cidade chega e pula junto: 5, 6")
	local LINHA = {}
	local todos = {}
	for _, a in ipairs(PUBLICO) do table.insert(todos, a) end
	for _, a in ipairs(CLIENTES) do table.insert(todos, a) end
	table.insert(todos, walter); if emma then table.insert(todos, emma) end
	for i, a in ipairs(todos) do
		local lado = (i % 2 == 0) and 1 or -1
		local x = lado * (8 + math.floor(i / 2) * 3.4)
		local z = -192.5 + (math.floor(i / 2) % 2) * 3.2
		LINHA[a] = V3(x, 0, z)
		a:irPara({V3(x * 0.6, 0, -172), V3(x, 0, z)}, "correr", true)
		a:expressao("feliz")
	end
	corte({alvo = function() return V3(0, 3, -190) end, de = V3(0, 16, 30), para = V3(0, 14, 24), dur = 2.2, f0 = 60, f1 = 58})
	task.wait(1.6)
	for _, a in ipairs(todos) do a:virarPara(V3(a.pos.X, 0, -260)) end
	for n = 5, 6 do
		onda(false, 1.0)
		task.wait(0.8)
		tavB:acao("pular", {async = true}); oliver:acao("pular", {async = true})
		for _, a in ipairs(todos) do if not a.rota then a:acao("pular", {async = true}) end end
		Anim.marca("ONDA", tostring(n))
		task.wait(0.45)
	end
	plano("7g SETE! meia-noite, fogos")
	onda(false, 0.9)
	task.wait(0.7)
	fixo(V3(6, 3, -182), V3(0, 6, -200), 62, 0.9)
	tavB:acao("pular", {async = true}); oliver:acao("pular", {async = true})
	for _, a in ipairs(todos) do a:acao("pular", {async = true}) end
	Anim.marca("FALA", "s01+s02+t07? SEEETE! (multidao)")
	hora(0)
	task.wait(0.5)
	fogos("cidade", V3(0, 0, -270), 0.18)
	Anim.marca("SOM", "fogos (som livre)")
	task.wait(0.6)
	plano("7h festa: todo mundo dancando de branco")
	narra("n05", "Naquela noite, a cidade inteira virou brasileira.")
	for _, a in ipairs(todos) do a:virarPara(tavB.pos); a:expressao("sorrisao"); a:acao("dancar", {async = true, segurar = true}) end
	tavB:virarPara(V3(0, 0, -170)); tavB:expressao("sorrisao"); tavB:acao("dancar", {async = true, segurar = true})
	oliver:virarPara(tavB.pos); oliver:expressao("rindo"); oliver:acao("dancar", {async = true, segurar = true})
	corte({alvo = function() return V3(0, 8, -200) end, de = V3(-20, 4, 26), para = V3(-14, 8, 22), dur = 3, f0 = 65, f1 = 60})
	task.wait(2.6)
	plano("7i Walter dancando")
	close(walter, 5, 1, 48)
	walter:expressao("sorrisao")
	task.wait(1.5)
	plano("7j Emma: black soup... delicious!")
	if emma then
		emma:pararAcao("dancar")
		local tg = tigela()
		emma:postura("xicara", true)
		emma:segurar(tg, CFrame.new(-0.4, -0.3, -0.6))
		emma:acao("comer", {async = true})
		emma:expressao("apaixonado")
		close(emma, 4.2, 0.6, 45)
		fala("e02", 3.2, "Emma: Black soup... delicious!")
		emma:segurar(nil); tg:Destroy(); emma:postura("xicara", false)
	end
	paraFogos("cidade")

	-- 8) LOOP: de manha, o cafe barulhento. Chega um gringo novo.
	plano("8 manha: cafe brasileiro e barulhento")
	hora(9.2); janelasAcesas(false)
	for _, a in ipairs(todos) do a:pararAcao("dancar"); a.rota = nil end
	tavB:pararAcao("dancar"); oliver:pararAcao("dancar")
	sumir(tavB); sumir(oliver); sumir(walter)
	for _, a in ipairs(PUBLICO) do sumir(a) end
	for _, p in ipairs(mapa.Cafe.BandeirinhasCafe:GetChildren()) do p.Transparency = 0 end
	arrumaCafe("dancar")
	for _, a in ipairs(CLIENTES) do a:expressao("sorrisao") end
	tav:colocar(V3(-44, 0, 40), 0); tav:expressao("sorrisao"); tav:acao("dancar", {async = true, segurar = true})
	cx:PivotTo(CFrame.new(-36, 4.7, 45.5))
	jack:colocar(V3(-44, 0, 15), math.pi); jack:expressao("normal"); jack:postura("mala", true)
	local mMala = mala()
	jack:segurar(mMala, CFrame.new(0, -1.4, 0.3))
	fixo(V3(-30, 7, 26), V3(-46, 4, 40), 60, 0.94)
	task.wait(1.6)
	plano("8b Jack entra: good morning...")
	fixo(V3(-44, 5.2, 42.5), V3(-44, 4.6, 24), 58, 0.9) -- mesmo enquadramento do plano 1 (loop)
	jack:irPara({V3(-44, 0, 26.5)}, "andar", true)
	task.wait(1.4)
	jack:expressao("sem_graca")
	fala("j01", 1.3, "Jack: Good morning...")
	plano("8c todo mundo: BOM DIAAA! e vem abracar")
	for _, a in ipairs(CLIENTES) do a:pararAcao("dancar"); a:postura("xicara", false); a:virarPara(jack.pos); a:expressao("sorrisao") end
	tav:pararAcao("dancar"); tav:virarPara(jack.pos)
	Anim.marca("FALA", "m01+m02+t01 BOM DIAAA! (multidao)")
	task.wait(0.4)
	local roda = {tav}
	for _, a in ipairs(CLIENTES) do table.insert(roda, a) end
	for i, a in ipairs(roda) do
		local ang = math.pi + (i - (#roda + 1) / 2) * 0.42
		local alvo = jack.pos + V3(math.sin(ang) * 3.3, 0, math.cos(ang) * 3.3)
		a:irPara({alvo}, "correr", true)
		task.delay(0.5, function() a:virarPara(jack.pos); a:acao("abracar", {async = true}) end)
	end
	jack:acao("tabua", {async = true}); jack:expressao("duro")
	fixo(V3(-44, 6.5, 37), V3(-44, 4.5, 26.5), 55, 0.9)
	task.wait(1.6)
	plano("8d close do Jack duro (emenda no comeco)")
	narra("n06", "Nessa cidade, todo mundo era brasileiro... menos ele.")
	close(jack, 4, 0.5, 44)
	task.wait(2.8)

	Anim.marca("Cena", "fim")
	tela("ACABOU")
	print("[MARCA] ACABOU (tela preta: corte tudo depois daqui)")
	print("[CENA] fim")
end

-- passeio pela cidade (modo "tour"), pra conferir o mapa
local function tour()
	hora(10)
	local pontos = {
		{V3(-44, 30, -20), V3(-44, 0, 30)}, {V3(-44, 6, 42), V3(-44, 4, 24)}, {V3(44, 8, 2), V3(44, 5, 22)},
		{V3(0, 20, -40), V3(0, 3, -100)}, {V3(0, 12, -130), V3(0, 0, -220)}, {V3(600, 8, 25), V3(600, 3, -20)},
	}
	for _, p in ipairs(pontos) do
		cam.CFrame = CFrame.lookAt(p[1], p[2]); cam.FieldOfView = 60
		task.wait(3)
	end
	print("[CENA] fim do tour")
end

if MODO == "tour" then tour() else roteiro() end
