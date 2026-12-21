-- Cena (servidor): monta o mapa estilo Steal an Egg e cria os atores (avatares R15 com a raiz ancorada).
-- Quem anima e o LocalScript "Diretor" com o modulo "Anim" (animacoes feitas por codigo).
-- MODO: "teste" (teste de animacoes com legenda), "cena" (mesma cena sem legenda) ou "tour" (passeio pelo mapa).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
Players.CharacterAutoLoads = false
local MODO = "__MODO__"
math.randomseed(42) -- mapa igual toda vez

local SAM_ID = 43339727

-- ===== mapa no estilo Steal an Egg: retangulo dos plots + corredor reto de biomas =====
local mapa = Instance.new("Folder"); mapa.Name = "Mapa"; mapa.Parent = workspace
local STUD = Enum.SurfaceType.Studs
local function part(nome, tam, pos, cor, mat, forma, pai)
	local p = Instance.new("Part"); p.Name = nome; p.Anchored = true; p.Size = tam; p.CFrame = pos
	p.Color = cor; p.Material = mat or Enum.Material.Plastic
	if forma then p.Shape = forma end
	for _, f in ipairs({"TopSurface","BottomSurface","LeftSurface","RightSurface","FrontSurface","BackSurface"}) do p[f] = STUD end
	p.Parent = pai or mapa; return p
end
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
-- ===== ovo de verdade: corpo oval + pintas (basico), secreto e divino =====
local function ovo(pos, cor, tipo, pai, tam)
	tipo = tipo or "basico"; tam = tam or 1
	local m = Instance.new("Model"); m.Name = "Ovo_" .. tipo; m.Parent = pai or mapa
	local a, b = 1.25 * tam, 1.65 * tam
	local corpo = Instance.new("Part"); corpo.Name = "Corpo"; corpo.Anchored = true; corpo.CanCollide = false
	corpo.Size = Vector3.new(2 * a, 2 * b, 2 * a); corpo.CFrame = CFrame.new(pos + Vector3.new(0, b, 0))
	corpo.Material = Enum.Material.SmoothPlastic; corpo.Color = cor; corpo.TopSurface = Enum.SurfaceType.Smooth; corpo.BottomSurface = Enum.SurfaceType.Smooth
	local mesh = Instance.new("SpecialMesh"); mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = corpo
	corpo.Parent = m; m.PrimaryPart = corpo
	local corPinta, matPinta = Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic
	if tipo == "secreto" then corpo.Color = Color3.fromRGB(20, 15, 30); corPinta = cor; matPinta = Enum.Material.Neon
	elseif tipo == "divino" then corpo.Material = Enum.Material.Neon; corPinta = Color3.fromRGB(255, 255, 255); matPinta = Enum.Material.Neon end
	local pintas = { {0.4, 0.6}, {1.2, 2.2}, {1.5, 4.0}, {2.1, 1.0}, {2.0, 3.2}, {0.9, 5.2}, {2.5, 5.0}, {1.7, 0.1} }
	for _, pp in ipairs(pintas) do
		local phi, th = pp[1], pp[2]
		local n = Vector3.new(math.sin(phi) * math.cos(th), math.cos(phi), math.sin(phi) * math.sin(th))
		local p = corpo.Position + Vector3.new(n.X * a, n.Y * b, n.Z * a) * 0.97
		local sp = Instance.new("Part"); sp.Name = "Pinta"; sp.Anchored = true; sp.CanCollide = false
		sp.Size = Vector3.new(0.75 * tam, 0.75 * tam, 0.2); sp.CFrame = CFrame.lookAt(p, p + Vector3.new(n.X / a, n.Y / b, n.Z / a))
		sp.Color = corPinta; sp.Material = matPinta
		local sm = Instance.new("SpecialMesh"); sm.MeshType = Enum.MeshType.Sphere; sm.Parent = sp
		sp.Parent = m
		local w = Instance.new("WeldConstraint"); w.Part0 = corpo; w.Part1 = sp; w.Parent = sp
	end
	if tipo == "secreto" then
		local l = Instance.new("PointLight"); l.Color = cor; l.Range = 10; l.Brightness = 2; l.Parent = corpo
	elseif tipo == "divino" then
		local l = Instance.new("PointLight"); l.Color = cor; l.Range = 14; l.Brightness = 3; l.Parent = corpo
		local sk = Instance.new("Sparkles"); sk.SparkleColor = Color3.fromRGB(255, 240, 170); sk.Parent = corpo
		-- aureola
		local h = Instance.new("Part"); h.Name = "Aureola"; h.Anchored = true; h.CanCollide = false; h.Material = Enum.Material.Neon
		h.Color = Color3.fromRGB(255, 230, 120); h.Size = Vector3.new(0.3, 2.4 * tam, 2.4 * tam)
		h.Shape = Enum.PartType.Cylinder; h.CFrame = CFrame.new(corpo.Position + Vector3.new(0, b + 0.8 * tam, 0)) * CFrame.Angles(0, 0, math.rad(90))
		h.Transparency = 0.2; h.Parent = m
		local w = Instance.new("WeldConstraint"); w.Part0 = corpo; w.Part1 = h; w.Parent = h
	end
	return m, corpo
end
local T = 8
local ALT = 40
local TERRA1, TERRA2 = rgb(150, 95, 45), rgb(125, 78, 36)

-- chao xadrez numa area (x0..x1, z0..z1)
local function chao(x0, x1, z0, z1, c1, c2, pai)
	for x = x0, x1 - T, T do
		for z = z0, z1 - T, T do
			local par = ((x - x0) / T + (z - z0) / T) % 2 == 0
			part("Chao", Vector3.new(T, 1, T), CFrame.new(x + T/2, -0.5, z + T/2), par and c1 or c2, nil, nil, pai)
		end
	end
end
-- parede de terra quadriculada com grama em cima, de (x0,z0) ate (x1,z1) em linha reta
local function parede(x0, z0, x1, z1, pai, c1, c2)
	c1 = c1 or TERRA1; c2 = c2 or TERRA2
	local dx, dz = x1 - x0, z1 - z0
	local n = math.max(math.abs(dx), math.abs(dz)) / T
	for i = 0, n - 1 do
		local x = x0 + (dx / n) * (i + 0.5); local z = z0 + (dz / n) * (i + 0.5)
		for iy = 0, ALT / T - 1 do
			part("Terra", Vector3.new(T, T, T), CFrame.new(x, T/2 + iy*T, z), ((i + iy) % 2 == 0) and c1 or c2, nil, nil, pai)
		end
		part("GramaTopo", Vector3.new(T, 2, T), CFrame.new(x, ALT + 1, z), rgb(60, 200, 50), nil, nil, pai)
	end
end

-- ---------- RETANGULO DOS PLOTS: x -104..104, z 0..88 ----------
local area = Instance.new("Folder", mapa); area.Name = "AreaPlots"
local RX, RZ = 104, 88
local CORR = 32 -- meia largura do corredor (x -32..32)
chao(-RX, RX, 0, RZ, rgb(40, 170, 40), rgb(30, 150, 30), area)
parede(-RX - T/2, RZ + T/2, RX + T/2, RZ + T/2, area)          -- fundo
parede(-RX - T/2, -T/2, -RX - T/2, RZ + T/2, area)             -- esquerda
parede(RX + T/2, -T/2, RX + T/2, RZ + T/2, area)               -- direita
parede(-RX - T/2, -T/2, -CORR - T/2, -T/2, area)               -- frente esquerda (abre pro corredor)
parede(CORR + T/2, -T/2, RX + T/2, -T/2, area)                 -- frente direita

local MADEIRA, MADEIRA2 = rgb(115, 45, 20), rgb(140, 60, 28)
local coresOvo = {rgb(160,110,230), rgb(90,200,220), rgb(240,90,90), rgb(120,220,120), rgb(255,170,210), rgb(255,140,40)}
local function cerca(pa, pb, m)
	local len = (pb - pa).Magnitude; local meio = (pa + pb) / 2
	local cf = CFrame.lookAt(meio, pb)
	for _, y in ipairs({1.6, 3.2}) do part("Tabua", Vector3.new(0.6, 0.6, len), cf + Vector3.new(0, y, 0), MADEIRA2, nil, nil, m) end
	local n = math.max(1, math.floor(len / 6))
	for i = 0, n do part("Poste", Vector3.new(1, 4.4, 1), CFrame.new(pa:Lerp(pb, i / n) + Vector3.new(0, 2.2, 0)), MADEIRA, nil, nil, m) end
end
local function placa(pos, rot, texto, m, semPoste)
	local p = part("Placa", Vector3.new(10, 3, 0.5), CFrame.new(pos) * CFrame.Angles(0, rot, 0), rgb(240, 240, 240), Enum.Material.SmoothPlastic, nil, m)
	if not semPoste then part("PostePlaca", Vector3.new(0.8, pos.Y, 0.8), CFrame.new(pos.X, pos.Y / 2, pos.Z) * CFrame.Angles(0, rot, 0) * CFrame.new(-4, 0, 0), MADEIRA, nil, nil, m) end
	for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
		local sg = Instance.new("SurfaceGui"); sg.Face = face; sg.Parent = p
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40
		local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1
		tl.Text = texto; tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne; tl.TextColor3 = rgb(30, 30, 30); tl.Parent = sg
	end
	return p
end
-- plot: retangulo cercado com abertura virada pro centro do retangulo
local function plot(cx, cz, w, d, abre, dono, idx)
	local m = Instance.new("Model"); m.Name = "Plot_" .. dono; m.Parent = area
	local x0, x1, z0, z1 = cx - w/2, cx + w/2, cz - d/2, cz + d/2
	local V = Vector3.new
	local lados = {
		norte = {V(x0, 0, z1), V(x1, 0, z1)}, sul = {V(x0, 0, z0), V(x1, 0, z0)},
		oeste = {V(x0, 0, z0), V(x0, 0, z1)}, leste = {V(x1, 0, z0), V(x1, 0, z1)},
	}
	for nome, l in pairs(lados) do
		if nome == abre then
			local a, b = l[1], l[2]; local meio = (a + b) / 2; local dir = (b - a).Unit
			cerca(a, meio - dir * 5, m); cerca(meio + dir * 5, b, m)
			placa(meio + V(0, 7, 0) + (dir * 9), (nome == "norte" or nome == "sul") and 0 or math.rad(90), dono, m)
		else
			cerca(l[1], l[2], m)
		end
	end
	for k = 1, 3 + (idx % 3) do
		ovo(Vector3.new(cx + math.random(-w/2 + 4, w/2 - 4), 0, cz + math.random(-d/2 + 4, d/2 - 4)), coresOvo[(idx + k) % #coresOvo + 1], "basico", m)
	end
	return m
end
local nomes = {"Lipe_Turbo","Kaua_Brabo07","Gu_Gamer","Lia_Fofinha","Enzo_Rapidinho","Theo_Pro","Vitao_XD","Nico_Ovo","Bia_Kawaii"}
-- 5 plots no fundo (abertos pro sul) e 2 em cada lado da frente (abertos pro centro)
for i = 0, 4 do plot(-80 + i * 40, 68, 32, 30, "sul", nomes[i + 1], i + 1) end
plot(-82, 22, 34, 30, "leste", nomes[6], 6)
plot(82, 22, 34, 30, "oeste", nomes[7], 7)
-- barraca "Sell Eggs" no canto: lado esquerdo da entrada do corredor, encostada na parede da frente
local barraca = Instance.new("Model", area); barraca.Name = "SellEggs"
local BX, BZ = -46, 7
part("Balcao", Vector3.new(14, 4, 5), CFrame.new(BX, 2, BZ), rgb(200, 60, 60), nil, nil, barraca)
part("Toldo", Vector3.new(16, 1, 8), CFrame.new(BX, 9, BZ), rgb(255, 255, 255), nil, nil, barraca)
for _, sx in ipairs({-7, 7}) do part("Pilar", Vector3.new(0.8, 9, 0.8), CFrame.new(BX + sx, 4.5, BZ - 2), MADEIRA, nil, nil, barraca) end
local pl = placa(Vector3.new(BX, 13, BZ), 0, "SELL EGGS", barraca, true); pl.Size = Vector3.new(14, 4, 0.5)
-- tira ovos soltos do caminho do Sam dentro do plot da esquerda
for _, m in ipairs(area:GetDescendants()) do
	if m:IsA("Model") and m.Name == "Ovo_basico" and m.Parent and m.Parent.Name == "Plot_" .. nomes[6] then
		local p = m:GetPivot().Position
		if math.abs(p.Z - 22) < 5 then m:PivotTo(m:GetPivot() + Vector3.new(0, 0, (p.Z >= 22) and 9 or -9)) end
	end
end

-- ---------- CORREDOR DOS BIOMAS: x -32..32, z 0 ate -540 ----------
local corredor = Instance.new("Folder", mapa); corredor.Name = "CorredorBiomas"
local biomas = { -- nome, chao1, chao2, parede1, parede2, cor do ovo, material do ovo
	{"Floresta", rgb(40,140,40), rgb(30,120,30), TERRA1, TERRA2, rgb(120,220,120)},
	{"Praia", rgb(240,220,150), rgb(225,205,135), rgb(230,210,150), rgb(210,190,130), rgb(90,200,220)},
	{"Deserto", rgb(225,190,110), rgb(210,175,95), rgb(200,150,80), rgb(180,130,65), rgb(255,160,60)},
	{"Savana", rgb(190,170,70), rgb(170,150,60), TERRA1, TERRA2, rgb(255,210,90)},
	{"Neve", rgb(240,245,255), rgb(220,230,245), rgb(200,215,235), rgb(180,200,225), rgb(140,200,255)},
	{"Pantano", rgb(70,90,50), rgb(55,75,40), rgb(80,70,45), rgb(65,55,35), rgb(150,200,80)},
	{"Vulcao", rgb(60,45,40), rgb(45,35,30), rgb(70,40,30), rgb(50,30,25), rgb(255,80,30)},
	{"Cristal", rgb(150,220,240), rgb(120,200,230), rgb(110,160,220), rgb(90,140,200), rgb(120,255,255)},
	{"Cosmico", rgb(40,20,70), rgb(25,10,50), rgb(50,25,90), rgb(30,15,60), rgb(210,120,255)},
}
local SEG = 64
-- bicho dormindo de bloco (corpo, cabeca, patas, olhos fechados e "Zzz")
local function bicho(pos, cor, rot)
	local m = Instance.new("Model"); m.Name = "BichoDormindo"; m.Parent = corredor
	local cf = CFrame.new(pos) * CFrame.Angles(0, rot, 0)
	part("Corpo", Vector3.new(4, 2.6, 6), cf * CFrame.new(0, 1.6, 0), cor, nil, nil, m)
	part("Cabeca", Vector3.new(3, 2.6, 2.6), cf * CFrame.new(0, 1.5, -4), cor, nil, nil, m)
	for _, sx in ipairs({-0.7, 0.7}) do
		part("OlhoFechado", Vector3.new(0.7, 0.15, 0.1), cf * CFrame.new(sx, 1.9, -5.32), rgb(20,20,20), Enum.Material.SmoothPlastic, nil, m)
		part("Orelha", Vector3.new(0.6, 0.9, 0.6), cf * CFrame.new(sx, 3.2, -3.6), cor, nil, nil, m)
	end
	for _, p in ipairs({{-1.4,-2},{1.4,-2},{-1.4,2},{1.4,2}}) do part("Pata", Vector3.new(1, 0.6, 1.4), cf * CFrame.new(p[1], 0.3, p[2]), cor, nil, nil, m) end
	local bb = Instance.new("BillboardGui"); bb.Size = UDim2.fromScale(3, 2); bb.StudsOffset = Vector3.new(0, 4, 0); bb.Adornee = m:FindFirstChild("Cabeca"); bb.Parent = m
	local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.Text = "Zzz"; tl.TextScaled = true
	tl.Font = Enum.Font.FredokaOne; tl.TextColor3 = rgb(255, 255, 255); tl.TextStrokeTransparency = 0; tl.Parent = bb
end
for bi, b in ipairs(biomas) do
	local z1 = -(bi - 1) * SEG; local z0 = z1 - SEG
	local f = Instance.new("Folder", corredor); f.Name = b[1]
	chao(-CORR, CORR, z0, z1, b[2], b[3], f)
	parede(-CORR - T/2, z1, -CORR - T/2, z0, f, b[4], b[5])
	parede(CORR + T/2, z1, CORR + T/2, z0, f, b[4], b[5])
	placa(Vector3.new(-CORR + 6, 7, z1 - 4), 0, b[1], f)
	for k = 1, 5 do
		local tipo = (k == 5 and bi >= 6) and "secreto" or "basico"
		ovo(Vector3.new(math.random(-26, 26), 0, math.random(z0 + 6, z1 - 6)), b[6], tipo, f)
	end
	for k = 1, 2 do bicho(Vector3.new(math.random(-24, 24), 0, math.random(z0 + 10, z1 - 10)), b[6]:Lerp(rgb(255,255,255), 0.3), math.rad(math.random(0, 359))) end
end
parede(-CORR - T/2, -#biomas * SEG - T/2, CORR + T/2, -#biomas * SEG - T/2, corredor, biomas[#biomas][4], biomas[#biomas][5]) -- fim do corredor

-- ovo dourado no plot da esquerda (dono: Theo_Pro)

-- ovo dourado no plot da esquerda (dono: Theo_Pro). Menor, pra caber na mao
local ovoDouradoM = ovo(Vector3.new(-86, 0, 22), rgb(255, 200, 40), "divino", mapa, 0.75)
ovoDouradoM.Name = "OvoDourado"

-- ===== atores =====
local pastaAtores = Instance.new("Folder"); pastaAtores.Name = "Atores"; pastaAtores.Parent = workspace
local ANIMS = {"ClimbAnimation", "FallAnimation", "IdleAnimation", "JumpAnimation", "MoodAnimation", "RunAnimation", "SwimAnimation", "WalkAnimation"}
local function limpa(d)
	-- animacoes e emotes do avatar nao sao usados (quem anima e o Anim) e evitam erro de asset no Output
	for _, k in ipairs(ANIMS) do pcall(function() d[k] = 0 end) end
	pcall(function() d:SetEmotes({}) end)
	pcall(function() d:SetEquippedEmotes({}) end)
end
local function pele(d, c) d.HeadColor = c; d.TorsoColor = c; d.LeftArmColor = c; d.RightArmColor = c; d.LeftLegColor = c; d.RightLegColor = c end
local criados = 0
-- O Roblox novo monta o R15 com AnimationConstraint (nao Motor6D). Junta assim e fisica e so o servidor mexe,
-- entao o Anim (que roda no cliente) nao consegue dobrar os membros. Aqui cada uma vira Motor6D de novo.
local JUNTA_DA_PECA = {LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck",
	LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", LeftHand = "LeftWrist",
	RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow", RightHand = "RightWrist",
	LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee", LeftFoot = "LeftAnkle",
	RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee", RightFoot = "RightAnkle"}
local avisou = false
local function paraMotor6D(m)
	local trocadas, motores = 0, 0
	for _, c in ipairs(m:GetDescendants()) do
		if c:IsA("AnimationConstraint") and c.Attachment0 and c.Attachment1 then
			local a0, a1 = c.Attachment0, c.Attachment1
			local mo = Instance.new("Motor6D")
			mo.Name = JUNTA_DA_PECA[a1.Parent.Name] or c.Name
			mo.Part0 = a0.Parent; mo.Part1 = a1.Parent
			mo.C0 = a0.CFrame; mo.C1 = a1.CFrame
			mo.Parent = a1.Parent
			c:Destroy()
			trocadas = trocadas + 1
		end
	end
	for _, c in ipairs(m:GetDescendants()) do
		if c:IsA("BallSocketConstraint") then c:Destroy() end
		if c:IsA("Motor6D") then motores = motores + 1 end
	end
	if not avisou or trocadas > 0 then
		avisou = true
		print("[CENA] juntas do " .. m.Name .. ": " .. motores .. " Motor6D (" .. trocadas .. " convertidas de AnimationConstraint)")
	end
end
local function criaAtor(d, nome, x, z, giro, attrs)
	limpa(d)
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) end)
	if not ok or not m then warn("Nao carregou " .. nome .. ": " .. tostring(m)); return nil end
	m.Name = nome
	paraMotor6D(m)
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	pcall(function() hum.EvaluateStateMachine = false end)
	local an = hum:FindFirstChildOfClass("Animator"); if an then an:Destroy() end
	local sc = m:FindFirstChild("Animate"); if sc then sc:Destroy() end
	local hrp = m:FindFirstChild("HumanoidRootPart"); hrp.Anchored = true
	m:PivotTo(CFrame.new(x, hum.HipHeight + hrp.Size.Y / 2, z) * CFrame.Angles(0, math.rad(giro or 0), 0))
	for k, val in pairs(attrs or {}) do m:SetAttribute(k, val) end
	m.Parent = pastaAtores
	-- o Humanoid pode montar/remontar as juntas depois de entrar no mapa: converte de novo e vigia
	m.DescendantAdded:Connect(function(d)
		if d:IsA("AnimationConstraint") then task.defer(paraMotor6D, m) end
	end)
	task.delay(0.3, paraMotor6D, m)
	criados = criados + 1
	return m
end
local function doUsuario(id)
	local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
	if ok then return d end
	warn("Nao achei o avatar do usuario " .. id .. ": " .. tostring(d))
	return nil
end
local V = Vector3.new
local tarefas = 0
local function emParalelo(f) tarefas = tarefas + 1; task.spawn(function() local ok, e = pcall(f); if not ok then warn("[CENA] " .. tostring(e)) end; tarefas = tarefas - 1 end) end

-- principais
emParalelo(function()
	local d = doUsuario(SAM_ID)
	if d then criaAtor(d, "Sam", -34, 38, 0, {Papel = "principal"}) end
end)
emParalelo(function()
	local d = Instance.new("HumanoidDescription")
	d.HairAccessory = "2956239660"; d.Shirt = 144076436; d.Pants = 398634487
	pele(d, Color3.fromRGB(234, 184, 146))
	criaAtor(d, "Mae", -5, 46, 0, {Papel = "principal"})
end)

-- jogadores reais (ids que o Sam mandou) como figurantes
local JOGADORES = {1853451658, 5149568745, 829316947, 5137961187, 8418129931, 7508937557, 7001323522, 198877301, 4298544725, 4206090223, 4780643133, 2053307330}
local LUGARES = { -- x, z, giro, comportamento, extras
	{-40, 62, 180, "parado"},
	{2, 60, 0, "conversa", {Par = "Jogador_3"}},
	{6, 63, 0, "conversa", {Par = "Jogador_2"}},
	{40, 58, 0, "anda", {AndaA = V(40, 0, 58), AndaB = V(40, 0, 74)}},
	{80, 64, 200, "parado"},
	{82, 26, 0, "conversa", {Par = "Jogador_7"}},
	{78, 20, 0, "conversa", {Par = "Jogador_6"}},
	{20, 44, 0, "anda", {AndaA = V(20, 0, 44), AndaB = V(60, 0, 40)}},
	{-14, 30, 0, "conversa", {Par = "Jogador_10"}},
	{-10, 26, 0, "conversa", {Par = "Jogador_9"}},
	{-49, 12.5, 0, "parado"}, -- comprando na barraca
	{-18, -40, 0, "anda", {AndaA = V(-18, 0, -30), AndaB = V(-18, 0, -110)}},
}
for i, id in ipairs(JOGADORES) do
	emParalelo(function()
		local d = doUsuario(id)
		local l = LUGARES[i]
		if d and l then
			local a = {Papel = "figurante", Comportamento = l[4]}
			for k, val in pairs(l[5] or {}) do a[k] = val end
			criaAtor(d, "Jogador_" .. i, l[1], l[2], l[3], a)
		end
	end)
end

-- cosplays (itens reais do catalogo), so de fundo
local COSPLAYS = {
	{nome = "Cosplay_Chara", cabelo = "136479588410875", camisa = 320205064, calca = 344084366, pele = Color3.fromRGB(250, 225, 200),
		x = 55, z = 30, giro = 30, comp = "conversa", extra = {Par = "Cosplay_Sans"}},
	{nome = "Cosplay_Sans", cabelo = "", camisa = 4608275365, calca = 315964942, pele = Color3.fromRGB(245, 245, 245),
		x = 60, z = 33, giro = 0, comp = "conversa", extra = {Par = "Cosplay_Chara"}},
	{nome = "Cosplay_Frisk", cabelo = "13850464674", camisa = 388525770, calca = 398634487, pele = Color3.fromRGB(240, 200, 160),
		x = 18, z = -80, giro = 0, comp = "anda", extra = {AndaA = V(18, 0, -50), AndaB = V(18, 0, -140)}},
}
-- figurantes classicos (roupas do catalogo)
local CLASSICOS = {
	{nome = "Emo_Dark", cabelo = "7259123616", camisa = 607785314, calca = 398633812, pele = Color3.fromRGB(245, 230, 215), x = -80, z = 64, giro = 160, comp = "parado"},
	{nome = "Bia_Kawaii", cabelo = "6413290259", camisa = 398634295, calca = 144076512, pele = Color3.fromRGB(245, 230, 215), x = -60, z = 44, giro = 120, comp = "parado"},
	{nome = "Gu_Gamer", cabelo = "6823338112", camisa = 382537702, calca = 398634487, pele = Color3.fromRGB(245, 205, 60), x = 40, z = 20, giro = 220, comp = "parado"},
	{nome = "Duda_Tranca", cabelo = "4684968628", camisa = 855778084, calca = 144076760, pele = Color3.fromRGB(175, 120, 80), x = -20, z = -140, giro = 10, comp = "parado"},
}
local function veste(f, papel)
	emParalelo(function()
		local d = Instance.new("HumanoidDescription")
		d.HairAccessory = f.cabelo; d.Shirt = f.camisa; d.Pants = f.calca
		pele(d, f.pele)
		local a = {Papel = papel, Comportamento = f.comp}
		for k, val in pairs(f.extra or {}) do a[k] = val end
		criaAtor(d, f.nome, f.x, f.z, f.giro, a)
	end)
end
for _, f in ipairs(COSPLAYS) do veste(f, "figurante") end
for _, f in ipairs(CLASSICOS) do veste(f, "figurante") end

-- libera o Diretor assim que o Sam e a Mae existirem (figurantes continuam chegando)
local t0 = os.clock()
while not (pastaAtores:FindFirstChild("Sam") and pastaAtores:FindFirstChild("Mae")) and os.clock() - t0 < 15 do task.wait(0.1) end
RS:SetAttribute("Modo", MODO)
RS:SetAttribute("Pronto", true)
print("[CENA] Sam e Mae prontos em " .. string.format("%.1f", os.clock() - t0) .. " s, modo " .. MODO)
while tarefas > 0 and os.clock() - t0 < 30 do task.wait(0.2) end
print("[CENA] " .. criados .. " atores carregados no total")
