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
	elseif tipo == "divino" then corpo.Material = Enum.Material.SmoothPlastic; corpo.Reflectance = 0.2; corPinta = Color3.fromRGB(255, 250, 225); matPinta = Enum.Material.SmoothPlastic end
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
		local l = Instance.new("PointLight"); l.Color = cor; l.Range = 9; l.Brightness = 1; l.Shadows = false; l.Parent = corpo
		local sk = Instance.new("Sparkles"); sk.SparkleColor = Color3.fromRGB(255, 240, 170); sk.Parent = corpo
		-- aureola
		local h = Instance.new("Part"); h.Name = "Aureola"; h.Anchored = true; h.CanCollide = false; h.Material = Enum.Material.Neon
		h.Color = Color3.fromRGB(255, 230, 120); h.Size = Vector3.new(0.3, 2.4 * tam, 2.4 * tam)
		h.Shape = Enum.PartType.Cylinder; h.CFrame = CFrame.new(corpo.Position + Vector3.new(0, b + 0.8 * tam, 0)) * CFrame.Angles(0, 0, math.rad(90))
		h.Transparency = 0.45; h.Parent = m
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
local CORR = 40 -- meia largura do corredor (x -40..40)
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
-- filhote acordado (de bloco, pequeno) com quanto ele rende por segundo em cima
local function filhote(pos, cor, rot, renda, pai)
	local m = Instance.new("Model"); m.Name = "Filhote"; m.Parent = pai
	local cf = CFrame.new(pos) * CFrame.Angles(0, rot, 0)
	part("Corpo", Vector3.new(2, 1.6, 2.6), cf * CFrame.new(0, 1.1, 0), cor, nil, nil, m)
	local cab = part("Cabeca", Vector3.new(1.8, 1.7, 1.6), cf * CFrame.new(0, 2.1, -1.6), cor, nil, nil, m)
	for _, sx in ipairs({-0.45, 0.45}) do
		part("Olho", Vector3.new(0.42, 0.5, 0.1), cf * CFrame.new(sx, 2.3, -2.42), rgb(255, 255, 255), Enum.Material.SmoothPlastic, nil, m)
		part("Pupila", Vector3.new(0.22, 0.3, 0.1), cf * CFrame.new(sx, 2.25, -2.48), rgb(20, 20, 20), Enum.Material.SmoothPlastic, nil, m)
		part("Orelha", Vector3.new(0.4, 0.6, 0.4), cf * CFrame.new(sx * 1.4, 3.1, -1.4), cor, nil, nil, m)
	end
	for _, q in ipairs({{-0.6, -0.8}, {0.6, -0.8}, {-0.6, 0.8}, {0.6, 0.8}}) do part("Pata", Vector3.new(0.6, 0.4, 0.7), cf * CFrame.new(q[1], 0.2, q[2]), cor, nil, nil, m) end
	local bb = Instance.new("BillboardGui"); bb.Size = UDim2.fromScale(4, 1.2); bb.StudsOffset = Vector3.new(0, 2.2, 0); bb.Adornee = cab; bb.Parent = m
	local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.Text = "+$" .. renda .. "/s"; tl.TextScaled = true
	tl.Font = Enum.Font.FredokaOne; tl.TextColor3 = rgb(90, 255, 90); tl.TextStrokeTransparency = 0; tl.Parent = bb
	return m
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
	for k = 1, 2 + (idx % 2) do
		ovo(Vector3.new(cx + math.random(-w/2 + 4, w/2 - 4), 0, cz + math.random(-d/2 + 4, d/2 - 4)), coresOvo[(idx + k) % #coresOvo + 1], "basico", m)
	end
	-- ovos que ja chocaram: filhotes gerando dinheiro ate virar adulto
	for k = 1, 2 do
		filhote(Vector3.new(cx + math.random(-w/2 + 5, w/2 - 5), 0, cz + math.random(-d/2 + 5, d/2 - 5)),
			coresOvo[(idx + k + 2) % #coresOvo + 1]:Lerp(rgb(255, 255, 255), 0.25), math.rad(math.random(0, 359)), 5 * (idx + k), m)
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
local BX, BZ = -54, 7
part("Balcao", Vector3.new(14, 4, 5), CFrame.new(BX, 2, BZ), rgb(200, 60, 60), nil, nil, barraca)
part("Toldo", Vector3.new(16, 1, 8), CFrame.new(BX, 9, BZ), rgb(255, 255, 255), nil, nil, barraca)
for _, sx in ipairs({-7, 7}) do part("Pilar", Vector3.new(0.8, 9, 0.8), CFrame.new(BX + sx, 4.5, BZ - 2), MADEIRA, nil, nil, barraca) end
local pl = placa(Vector3.new(BX, 13, BZ), 0, "SELL EGGS", barraca, true); pl.Size = Vector3.new(14, 4, 0.5)
-- ---------- CORREDOR DOS BIOMAS: x -40..40, z 0 ate -1080 (bem comprido) ----------
local corredor = Instance.new("Folder", mapa); corredor.Name = "CorredorBiomas"
local biomas = { -- nome, chao1, chao2, parede1, parede2, cor do ovo, material do ovo
	{"Floresta", rgb(40,140,40), rgb(30,120,30), TERRA1, TERRA2, rgb(120,220,120)},
	{"Praia", rgb(240,220,150), rgb(225,205,135), rgb(230,210,150), rgb(210,190,130), rgb(90,200,220)},
	{"Deserto", rgb(225,190,110), rgb(210,175,95), rgb(200,150,80), rgb(180,130,65), rgb(255,160,60)},
	{"Savana", rgb(190,170,70), rgb(170,150,60), TERRA1, TERRA2, rgb(255,210,90)},
	{"Neve", rgb(222,230,244), rgb(204,215,234), rgb(190,205,228), rgb(172,190,218), rgb(140,200,255)},
	{"Pantano", rgb(70,90,50), rgb(55,75,40), rgb(80,70,45), rgb(65,55,35), rgb(150,200,80)},
	{"Vulcao", rgb(60,45,40), rgb(45,35,30), rgb(70,40,30), rgb(50,30,25), rgb(255,80,30)},
	{"Cristal", rgb(150,220,240), rgb(120,200,230), rgb(110,160,220), rgb(90,140,200), rgb(120,255,255)},
	{"Cosmico", rgb(40,20,70), rgb(25,10,50), rgb(50,25,90), rgb(30,15,60), rgb(210,120,255)},
}
local SEG = 120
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
	-- no bioma da cena (Neve) o meio fica livre pro dragao e pra correria; ovos e bichos vao pras beiradas
	-- e ninguem fica na faixa x 16..28, por onde os figurantes passam correndo com ovo
	local function xLivre(m)
		if b[1] == "Neve" then return math.random(29, CORR - 4) end
		local x = math.random(-CORR + m, CORR - m)
		if x > 16 and x < 28 then x = -x end
		return x
	end
	for k = 1, 8 do
		local tipo = (k == 8 and bi >= 6) and "secreto" or "basico"
		ovo(Vector3.new(xLivre(6), 0, math.random(z0 + 6, z1 - 6)), b[6], tipo, f)
	end
	for k = 1, 3 do bicho(Vector3.new(xLivre(8), 0, math.random(z0 + 10, z1 - 10)), b[6]:Lerp(rgb(255,255,255), 0.3), math.rad(math.random(0, 359))) end
end
parede(-CORR - T/2, -#biomas * SEG - T/2, CORR + T/2, -#biomas * SEG - T/2, corredor, biomas[#biomas][4], biomas[#biomas][5]) -- fim do corredor

-- ===== dragao de gelo dormindo no bioma Neve, com o ovo dourado no ninho (o "bicho de verdade" da cena) =====
local function dragao(base)
	local m = Instance.new("Model"); m.Name = "Dragao"; m.Parent = mapa
	local CORPO, BARRIGA, CHIFRE = rgb(150, 205, 245), rgb(235, 246, 255), rgb(250, 250, 255)
	local ESPINHO, ESCURO, BOCHECHA = rgb(100, 165, 230), rgb(30, 40, 70), rgb(255, 150, 190)
	local function bola(nome, tam, rel, cor, mat, extra)
		local p = Instance.new("Part"); p.Name = nome; p.Anchored = true; p.CanCollide = false
		p.Size = tam; p.CFrame = base * rel; p.Color = cor; p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		local me = Instance.new("SpecialMesh"); me.MeshType = Enum.MeshType.Sphere; me.Parent = p
		if extra then for k, x in pairs(extra) do p:SetAttribute(k, x) end end
		p.Parent = m; return p
	end
	local function bloco(nome, tam, rel, cor, classe, mat)
		local p = Instance.new(classe or "Part"); p.Name = nome; p.Anchored = true; p.CanCollide = false
		p.Size = tam; p.CFrame = base * rel; p.Color = cor; p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m; return p
	end
	local R = CFrame.Angles; local C = CFrame.new
	-- corpo deitado (frente = -Z), barriga, peito
	local corpoD = bola("Corpo", Vector3.new(7.5, 5.4, 11), C(0, 2.9, 0), CORPO, nil, {Respira = 1})
	m.PrimaryPart = corpoD
	bola("Peito", Vector3.new(5, 3.8, 3.4), C(0, 2.5, -4.6), BARRIGA, nil, {Respira = 1})
	-- cabeca apoiada nas patas
	local cab = bola("Cabeca", Vector3.new(5.6, 4.8, 5.2), C(0, 2.7, -8), CORPO)
	bola("Focinho", Vector3.new(3.8, 2.5, 3.4), C(0, 2, -10.4), CORPO)
	bola("FocinhoClaro", Vector3.new(3.2, 1.3, 2.6), C(0, 1.35, -10.7), BARRIGA)
	for _, sx in ipairs({-1, 1}) do
		bola("Narina", Vector3.new(0.4, 0.3, 0.3), C(sx * 0.7, 2.75, -11.95), ESCURO)
		-- olhos fechados (risquinho curvo) e bochecha rosada
		bloco("OlhoFechado", Vector3.new(1.1, 0.16, 0.12), C(sx * 1.35, 3.55, -10.18) * R(0, sx * 0.25, sx * -0.28), ESCURO)
		-- olhos abertos (escondidos ate ele acordar)
		local oa = bola("OlhoAberto", Vector3.new(1.2, 1.3, 0.5), C(sx * 1.35, 3.6, -10.05) * R(0, sx * 0.25, 0), rgb(255, 255, 255)); oa.Transparency = 1
		local pu = bola("Pupila", Vector3.new(0.55, 0.8, 0.3), C(sx * 1.3, 3.55, -10.3) * R(0, sx * 0.25, 0), ESCURO); pu.Transparency = 1
		bola("Bochecha", Vector3.new(1, 0.55, 0.2), C(sx * 1.95, 2.85, -9.85) * R(0, sx * 0.45, 0), BOCHECHA, Enum.Material.SmoothPlastic)
		-- chifres pra tras
		bola("Chifre", Vector3.new(0.75, 0.75, 2.8), C(sx * 1.4, 5.1, -6.9) * R(math.rad(30), sx * math.rad(-12), 0), CHIFRE)
		bola("ChifrePonta", Vector3.new(0.45, 0.45, 1.4), C(sx * 1.55, 5.75, -5.45) * R(math.rad(50), sx * math.rad(-14), 0), CHIFRE)
		-- orelha/barbatana
		bloco("Orelha", Vector3.new(0.3, 1.6, 1.8), C(sx * 2.7, 3.9, -7.2) * R(0, 0, sx * math.rad(-40)), ESPINHO, "WedgePart")
		-- patas da frente (a cabeca deita nelas) com garrinhas
		bola("PataFrente", Vector3.new(1.9, 1.4, 3.6), C(sx * 1.9, 0.75, -9.4), CORPO)
		for g = -1, 1 do bola("Garra", Vector3.new(0.4, 0.4, 0.5), C(sx * 1.9 + g * 0.55, 0.45, -11.15), CHIFRE) end
		-- coxas e pes de tras
		bola("Coxa", Vector3.new(2.8, 3.4, 4.4), C(sx * 3.4, 2.1, 2.4), CORPO)
		bola("PeTras", Vector3.new(2, 1, 3.2), C(sx * 3.6, 0.5, 0.2), CORPO)
		for g = -1, 1 do bola("Garra", Vector3.new(0.4, 0.4, 0.5), C(sx * 3.6 + g * 0.55, 0.35, -1.45), CHIFRE) end
		-- asinhas dobradas nas costas
		bloco("AsaOsso", Vector3.new(0.45, 0.45, 4.4), C(sx * 2.7, 5.6, 0.4) * R(math.rad(-10), 0, sx * math.rad(-35)), ESPINHO)
		bloco("AsaPele", Vector3.new(0.2, 2.4, 4), C(sx * 3.3, 4.7, 0.6) * R(math.rad(-10), 0, sx * math.rad(-35)), ESPINHO:Lerp(CORPO, 0.4))
	end
	-- espinhos de gelo nas costas (diminuindo)
	for i = 0, 5 do
		local e = bloco("Espinho", Vector3.new(0.5, 1.7 - i * 0.18, 1.7 - i * 0.15), C(0, 5.55 - i * 0.25, -4 + i * 1.9), ESPINHO, "WedgePart", Enum.Material.Glass)
		e.Transparency = 0.15
	end
	-- rabo enrolado do lado, terminando em cristal
	local rabo = {{0, 2.4, 5.6, 3.2}, {1.3, 2, 7.6, 2.8}, {3.1, 1.6, 8.8, 2.4}, {5, 1.3, 8.8, 2.1}, {6.4, 1.1, 7.4, 1.8}, {7, 0.9, 5.4, 1.5}, {6.9, 0.75, 3.4, 1.2}}
	for _, r in ipairs(rabo) do bola("Rabo", Vector3.new(r[4], r[4] * 0.85, r[4]), C(r[1], r[2], r[3]), CORPO) end
	local ponta = bloco("RaboCristal", Vector3.new(1.2, 1.2, 1.8), C(6.8, 0.9, 2) * R(0, math.rad(45), math.rad(45)), rgb(170, 240, 255), nil, Enum.Material.Neon)
	ponta.Transparency = 0.2
	local luz = Instance.new("PointLight"); luz.Color = rgb(160, 220, 255); luz.Range = 16; luz.Brightness = 1.2; luz.Parent = cab
	-- "Zzz" (o cliente faz subir e sumir)
	local bb = Instance.new("BillboardGui"); bb.Name = "Zzz"; bb.Size = UDim2.fromScale(4, 2.5); bb.StudsOffset = Vector3.new(1.5, 4.5, 0); bb.Adornee = cab; bb.Parent = cab
	local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.Text = "Zzz"; tl.TextScaled = true
	tl.Font = Enum.Font.FredokaOne; tl.TextColor3 = rgb(255, 255, 255); tl.TextStrokeTransparency = 0; tl.Parent = bb
	-- ninho de neve e cristais em volta
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		-- abertura na frente do focinho (por onde o ovo sai)
		if math.sin(a) > -0.85 then
		local pn = base * C(math.cos(a) * 10, 0.4, -4 + math.sin(a) * 13)
		local n = Instance.new("Part"); n.Name = "NinhoNeve"; n.Anchored = true; n.Size = Vector3.new(4, 1.6 + (i % 3) * 0.4, 4); n.CFrame = pn
		n.Color = rgb(245, 250, 255); n.Material = Enum.Material.Snow
		local me = Instance.new("SpecialMesh"); me.MeshType = Enum.MeshType.Sphere; me.Parent = n; n.Parent = m
		end
	end
	for i, c in ipairs({{-10, 4, 30}, {11, -8, -25}, {-8, -15, 15}, {9, 8, -40}}) do
		local cr = Instance.new("Part"); cr.Name = "Cristal"; cr.Anchored = true; cr.Size = Vector3.new(1.4, 5 + i, 1.4)
		cr.CFrame = base * C(c[1], 2.2 + i * 0.4, c[2]) * R(0, math.rad(i * 37), math.rad(c[3])); cr.Material = Enum.Material.Neon
		cr.Color = rgb(150, 225, 255); cr.Transparency = 0.25; cr.Parent = m
	end
	return m
end
-- dragao deitado olhando pro meio do corredor (cabeca pra +X), no bioma Neve (z -480..-600)
local NINHO = Vector3.new(-14, 0, -556)
local dragaoM = dragao(CFrame.new(NINHO) * CFrame.Angles(0, math.rad(-90), 0))
-- o ninho e os cristais ficam; o resto do dragao o cliente move quando ele acorda
for _, p in ipairs(dragaoM:GetChildren()) do if p.Name == "NinhoNeve" or p.Name == "Cristal" then p:SetAttribute("Fixo", true) end end
-- ovo dourado bem na frente do focinho (menor, pra caber na mao)
local ovoDouradoM = ovo(Vector3.new(0, 0, -556), rgb(255, 200, 40), "divino", mapa, 0.75)
ovoDouradoM.Name = "OvoDourado"
mapa:SetAttribute("Ninho", NINHO)
-- ovos que os figurantes carregam correndo (o cliente poe na mao deles)
for _, n in ipairs({"Ryan_Flash", "Cosplay_Frisk"}) do
	local om = ovo(Vector3.new(0, -20, 0), coresOvo[#n % #coresOvo + 1], "basico", mapa, 0.65); om.Name = "OvoDe_" .. n
end

-- ===== ILUMINACAO E AMBIENTE =====
-- (o cliente muda a cor e a neblina conforme o bioma onde a camera esta: veja o Diretor)
local Lighting = game:GetService("Lighting")
local function efeito(classe, nome)
	local e = Lighting:FindFirstChild(nome) or Instance.new(classe)
	e.Name = nome; e.Parent = Lighting; return e
end
Lighting.ClockTime = 14.5; Lighting.GeographicLatitude = 35
Lighting.Brightness = 2; Lighting.ExposureCompensation = -0.25
Lighting.Ambient = rgb(70, 70, 80); Lighting.OutdoorAmbient = rgb(140, 140, 150)
Lighting.ShadowSoftness = 0.25
pcall(function() Lighting.EnvironmentDiffuseScale = 0.8; Lighting.EnvironmentSpecularScale = 0.4 end)
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atm.Density = 0.32; atm.Offset = 0.15; atm.Color = rgb(200, 220, 255); atm.Decay = rgb(120, 140, 180); atm.Glare = 0; atm.Haze = 1.2
atm.Parent = Lighting
local bloom = efeito("BloomEffect", "Bloom"); bloom.Intensity = 0.3; bloom.Size = 18; bloom.Threshold = 2.2 -- so o que e muito claro brilha (sem estourar)
local cc = efeito("ColorCorrectionEffect", "CorBioma"); cc.Saturation = 0.15; cc.Contrast = 0.08; cc.Brightness = 0; cc.TintColor = rgb(255, 250, 240)
local raios = efeito("SunRaysEffect", "RaiosDeSol"); raios.Intensity = 0.035; raios.Spread = 0.6
-- nuvens de verdade do Roblox (sem asset)
pcall(function()
	local nuv = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	nuv.Cover = 0.55; nuv.Density = 0.7; nuv.Color = rgb(255, 255, 255); nuv.Parent = workspace.Terrain
end)

-- particulas leves por bioma (texturas que ja vem com o Roblox, sem asset)
local TX_BRILHO = "rbxasset://textures/particles/sparkles_main.dds"
local TX_FUMACA = "rbxasset://textures/particles/smoke_main.dds"
local TX_FOGO = "rbxasset://textures/particles/fire_main.dds"
local function emissor(nome, centro, tam, cfg, pai)
	local p = Instance.new("Part"); p.Name = "Emissor_" .. nome; p.Anchored = true; p.CanCollide = false; p.CanQuery = false
	p.Transparency = 1; p.Size = tam; p.CFrame = CFrame.new(centro); p.Parent = pai
	local e = Instance.new("ParticleEmitter"); e.Name = nome
	e.Texture = cfg.tx; e.Rate = cfg.rate; e.Lifetime = NumberRange.new(cfg.vida[1], cfg.vida[2])
	e.Speed = NumberRange.new(cfg.vel[1], cfg.vel[2]); e.SpreadAngle = Vector2.new(cfg.abre or 20, cfg.abre or 20)
	e.Acceleration = cfg.acel or Vector3.new(0, 0, 0); e.Drag = cfg.drag or 0
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, cfg.tam[1]), NumberSequenceKeypoint.new(1, cfg.tam[2])})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, cfg.alfa or 0.2), NumberSequenceKeypoint.new(0.8, cfg.alfa or 0.2), NumberSequenceKeypoint.new(1, 1)})
	e.Color = ColorSequence.new(cfg.cor)
	e.LightEmission = cfg.luz or 0; e.Rotation = NumberRange.new(0, 360); e.RotSpeed = NumberRange.new(-40, 40)
	e.EmissionDirection = cfg.dir or Enum.NormalId.Bottom
	pcall(function() e.Shape = Enum.ParticleEmitterShape.Box; e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume end)
	e.Parent = p
	return e
end
local PARTICULAS = {
	Floresta = {tx = TX_BRILHO, rate = 25, vida = {6, 9}, vel = {1, 2}, tam = {0.35, 0.25}, cor = rgb(200, 255, 140), luz = 0.6, acel = Vector3.new(0, -0.3, 0), dir = Enum.NormalId.Top}, -- polen e vaga-lumes
	Praia = {tx = TX_BRILHO, rate = 12, vida = {4, 6}, vel = {2, 3}, tam = {0.3, 0.1}, cor = rgb(255, 255, 230), luz = 0.8, acel = Vector3.new(1.5, 0, 0), dir = Enum.NormalId.Top},
	Deserto = {tx = TX_FUMACA, rate = 8, vida = {6, 9}, vel = {3, 5}, tam = {4, 8}, cor = rgb(235, 200, 140), alfa = 0.8, acel = Vector3.new(2, 0, 0), dir = Enum.NormalId.Right}, -- poeira
	Savana = {tx = TX_FUMACA, rate = 6, vida = {6, 9}, vel = {2, 4}, tam = {4, 7}, cor = rgb(220, 200, 130), alfa = 0.85, acel = Vector3.new(1.5, 0, 0), dir = Enum.NormalId.Right},
	Neve = {tx = TX_BRILHO, rate = 70, vida = {8, 11}, vel = {2.5, 4}, tam = {0.45, 0.35}, cor = rgb(255, 255, 255), luz = 0.3, acel = Vector3.new(0.6, -0.4, 0)}, -- neve caindo
	Pantano = {tx = TX_FUMACA, rate = 10, vida = {8, 12}, vel = {0.5, 1.5}, tam = {6, 12}, cor = rgb(150, 190, 120), alfa = 0.75, dir = Enum.NormalId.Top}, -- bruma
	Vulcao = {tx = TX_FOGO, rate = 40, vida = {3, 5}, vel = {4, 8}, tam = {0.5, 0.1}, cor = rgb(255, 140, 40), luz = 1, acel = Vector3.new(0, 2, 0), dir = Enum.NormalId.Top}, -- brasas subindo
	Cristal = {tx = TX_BRILHO, rate = 30, vida = {3, 5}, vel = {0.5, 1}, tam = {0.5, 0}, cor = rgb(150, 240, 255), luz = 1, dir = Enum.NormalId.Top},
	Cosmico = {tx = TX_BRILHO, rate = 45, vida = {3, 6}, vel = {0, 0.4}, tam = {0.6, 0}, cor = rgb(230, 200, 255), luz = 1, dir = Enum.NormalId.Top}, -- estrelas piscando
}
-- enfeites por bioma, encostados nas paredes (fora da faixa de corrida e do meio da cena)
local function decor(f, nome, z0, z1, cor)
	local function ladoX(i) local lado = (i % 2 == 0) and -1 or 1; return lado * math.random(CORR - 7, CORR - 3) end
	local function zR() return math.random(z0 + 8, z1 - 8) end
	local function luzP(pp, c, alc, br) local l = Instance.new("PointLight"); l.Color = c; l.Range = alc; l.Brightness = br; l.Shadows = false; l.Parent = pp end
	for i = 1, 6 do
		local x, z = ladoX(i), zR()
		if nome == "Floresta" or nome == "Savana" then
			local h = nome == "Savana" and 9 or 12
			part("Tronco", Vector3.new(2, h, 2), CFrame.new(x, h / 2, z), rgb(110, 70, 40), Enum.Material.Wood, nil, f)
			if nome == "Savana" then
				part("Copa", Vector3.new(12, 2, 10), CFrame.new(x, h + 1, z), rgb(110, 150, 50), Enum.Material.Grass, nil, f)
			else
				part("Copa", Vector3.new(8, 6, 8), CFrame.new(x, h + 2, z), rgb(50, 150, 50), Enum.Material.Grass, nil, f)
				part("Copa", Vector3.new(5, 4, 5), CFrame.new(x, h + 6, z), rgb(70, 175, 60), Enum.Material.Grass, nil, f)
			end
		elseif nome == "Deserto" then
			part("Cacto", Vector3.new(1.6, 7, 1.6), CFrame.new(x, 3.5, z), rgb(70, 150, 60), nil, nil, f)
			part("Braco", Vector3.new(3, 1.2, 1.2), CFrame.new(x + 1.4, 4, z), rgb(70, 150, 60), nil, nil, f)
			part("Braco", Vector3.new(1.2, 2.5, 1.2), CFrame.new(x + 2.4, 5.4, z), rgb(70, 150, 60), nil, nil, f)
		elseif nome == "Praia" then
			part("Coqueiro", Vector3.new(1.4, 10, 1.4), CFrame.new(x, 5, z) * CFrame.Angles(0, 0, math.rad(8)), rgb(150, 110, 60), Enum.Material.Wood, nil, f)
			for a = 0, 3 do part("Folha", Vector3.new(7, 0.4, 1.6), CFrame.new(x + 0.7, 10.2, z) * CFrame.Angles(0, a * math.pi / 2, math.rad(-18)) * CFrame.new(3, 0, 0), rgb(60, 170, 70), Enum.Material.Grass, nil, f) end
		elseif nome == "Neve" then
			if x > 0 or z > -540 or z < -575 then -- pinheiros longe do ninho
				part("Tronco", Vector3.new(1.4, 4, 1.4), CFrame.new(x, 2, z), rgb(100, 70, 45), Enum.Material.Wood, nil, f)
				for n = 0, 2 do part("Pinheiro", Vector3.new(7 - n * 2, 3, 7 - n * 2), CFrame.new(x, 5 + n * 2.6, z), rgb(60, 120, 90), nil, nil, f) end
				part("NeveTopo", Vector3.new(2.6, 0.8, 2.6), CFrame.new(x, 11.4, z), rgb(250, 252, 255), Enum.Material.Snow, nil, f)
			end
		elseif nome == "Pantano" then
			local poca = part("Poca", Vector3.new(9, 0.2, 7), CFrame.new(x * 0.8, 0.05, z), rgb(60, 90, 60), Enum.Material.Glass, nil, f); poca.Transparency = 0.2
			local cog = part("Cogumelo", Vector3.new(2.4, 0.8, 2.4), CFrame.new(x, 2, z + 4), rgb(170, 90, 200), Enum.Material.Neon, nil, f)
			part("Pe", Vector3.new(0.6, 1.8, 0.6), CFrame.new(x, 0.9, z + 4), rgb(230, 230, 210), nil, nil, f)
			luzP(cog, rgb(190, 110, 255), 12, 1.5)
		elseif nome == "Vulcao" then
			local lava = part("Lava", Vector3.new(6, 0.3, 10), CFrame.new(x, 0.1, z), rgb(255, 110, 20), Enum.Material.Neon, nil, f)
			luzP(lava, rgb(255, 120, 40), 20, 2.5)
			part("Rocha", Vector3.new(4, 3, 4), CFrame.new(x - math.sign(x) * 4, 1.5, z + 4) * CFrame.Angles(0, math.rad(30), 0), rgb(40, 30, 28), Enum.Material.Basalt, nil, f)
		elseif nome == "Cristal" then
			local c = part("Cristal", Vector3.new(2, 9, 2), CFrame.new(x, 4, z) * CFrame.Angles(0, math.rad(20 * i), math.rad(12)), rgb(130, 230, 255), Enum.Material.Neon, nil, f)
			c.Transparency = 0.2; luzP(c, rgb(130, 230, 255), 16, 1.8)
		elseif nome == "Cosmico" then
			local e = part("Estrela", Vector3.new(1.6, 1.6, 1.6), CFrame.new(x, math.random(8, 22), z) * CFrame.Angles(math.rad(45), math.rad(45), 0), rgb(255, 230, 255), Enum.Material.Neon, nil, f)
			luzP(e, rgb(210, 150, 255), 18, 2)
		end
	end
	local pc = PARTICULAS[nome]
	if pc then
		local alto = (nome == "Neve" or nome == "Floresta") and 26 or 6
		emissor(nome, Vector3.new(0, alto, (z0 + z1) / 2), Vector3.new(CORR * 2, 2, z1 - z0), pc, f)
	end
end
for bi, b in ipairs(biomas) do
	local z1 = -(bi - 1) * SEG; local z0 = z1 - SEG
	decor(corredor:FindFirstChild(b[1]), b[1], z0, z1, b[6])
end

-- ===== ESTEIRAS (onde os jogadores sobem a velocidade) =====
-- 4 esteiras no retangulo, perto da entrada do corredor, viradas pro corredor. O cliente mexe a lona e o numero.
local esteiras = Instance.new("Folder", mapa); esteiras.Name = "Esteiras"
local ESTEIRAS_X = {-34, -24, 24, 34}
for i, ex in ipairs(ESTEIRAS_X) do
	local m = Instance.new("Model"); m.Name = "Esteira_" .. i; m.Parent = esteiras
	local cz = 38
	part("Base", Vector3.new(5.6, 0.6, 15), CFrame.new(ex, 0.3, cz), rgb(60, 60, 70), Enum.Material.Metal, nil, m)
	local lona = part("Lona", Vector3.new(4.4, 0.2, 14), CFrame.new(ex, 0.7, cz), rgb(25, 25, 30), Enum.Material.Rubber, nil, m)
	lona.TopSurface = Enum.SurfaceType.Smooth
	for _, sx in ipairs({-2.6, 2.6}) do
		part("Corrimao", Vector3.new(0.3, 0.3, 6), CFrame.new(ex + sx, 3.6, cz - 4), rgb(200, 200, 210), Enum.Material.Metal, nil, m)
		part("Haste", Vector3.new(0.3, 3.2, 0.3), CFrame.new(ex + sx, 2, cz - 7), rgb(200, 200, 210), Enum.Material.Metal, nil, m)
	end
	-- painel na frente com a velocidade
	local painel = part("Painel", Vector3.new(4, 2, 0.4), CFrame.new(ex, 4.2, cz - 7.3) * CFrame.Angles(math.rad(-20), 0, 0), rgb(40, 40, 50), Enum.Material.SmoothPlastic, nil, m)
	local sg = Instance.new("SurfaceGui"); sg.Name = "Tela"; sg.Face = Enum.NormalId.Back; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 50; sg.Parent = painel
	local tl = Instance.new("TextLabel"); tl.Name = "Vel"; tl.Size = UDim2.fromScale(1, 1); tl.BackgroundColor3 = rgb(10, 30, 20); tl.Text = "SPEED 16"
	tl.TextScaled = true; tl.Font = Enum.Font.FredokaOne; tl.TextColor3 = rgb(80, 255, 120); tl.Parent = sg
	-- listras da lona (o cliente faz correr)
	for k = 0, 6 do
		local li = part("Listra", Vector3.new(4.2, 0.05, 0.35), CFrame.new(ex, 0.83, cz - 7 + k * 2), rgb(90, 90, 100), Enum.Material.SmoothPlastic, nil, m)
		li.TopSurface = Enum.SurfaceType.Smooth
	end
	-- placa em cima: velocidade que sobe
	local bb = Instance.new("BillboardGui"); bb.Name = "Mais"; bb.Size = UDim2.fromScale(5, 1.6); bb.StudsOffset = Vector3.new(0, 9, 0); bb.Adornee = lona; bb.AlwaysOnTop = false; bb.Parent = m
	local t2 = Instance.new("TextLabel"); t2.Size = UDim2.fromScale(1, 1); t2.BackgroundTransparency = 1; t2.Text = ""; t2.TextScaled = true
	t2.Font = Enum.Font.FredokaOne; t2.TextColor3 = rgb(255, 230, 60); t2.TextStrokeTransparency = 0; t2.Parent = bb
	m:SetAttribute("Centro", Vector3.new(ex, 0, cz)); m:SetAttribute("AlturaLona", 0.8)
end
local placaEst = placa(Vector3.new(-29, 9, 47), 0, "ESTEIRAS: +SPEED", area); placaEst.Size = Vector3.new(14, 3, 0.5)
local placaEst2 = placa(Vector3.new(29, 9, 47), 0, "ESTEIRAS: +SPEED", area); placaEst2.Size = Vector3.new(14, 3, 0.5)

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
-- visual congelado (ServerStorage > KitGitHub > Visuais, salvo pelo plugin). Se nao tiver, puxa o avatar de hoje.
local SS = game:GetService("ServerStorage")
local naoCongelados = {}
local function visualDe(nome, id)
	local kg = SS:FindFirstChild("KitGitHub")
	local vis = kg and kg:FindFirstChild("Visuais")
	local salvo = vis and vis:FindFirstChild(nome)
	if salvo and salvo:IsA("HumanoidDescription") then return salvo:Clone() end
	table.insert(naoCongelados, nome)
	local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
	if ok then return d end
	warn("Nao achei o avatar de " .. nome .. " (" .. id .. "): " .. tostring(d))
	return nil
end
local V = Vector3.new
local tarefas = 0
local function emParalelo(f) tarefas = tarefas + 1; task.spawn(function() local ok, e = pcall(f); if not ok then warn("[CENA] " .. tostring(e)) end; tarefas = tarefas - 1 end) end

-- personagens de avatar real (lista em ServerStorage > Personagens)
local okP, PERSONAGENS = pcall(function() return require(SS:WaitForChild("Personagens", 5)) end)
if not okP or type(PERSONAGENS) ~= "table" then
	warn("[CENA] lista de personagens nao carregou: " .. tostring(PERSONAGENS))
	PERSONAGENS = {{nome = "Sam", userId = SAM_ID, papel = "principal"}}
end
for _, p in ipairs(PERSONAGENS) do
	emParalelo(function()
		local d = visualDe(p.nome, p.userId)
		if not d then return end
		if p.nome == "Sam" then
			criaAtor(d, "Sam", 14, -500, 0, {Papel = "principal"})
		else
			local a = {Papel = p.papel or "figurante", Comportamento = p.comp or "parado"}
			for k, val in pairs(p.extra or {}) do a[k] = val end
			criaAtor(d, p.nome, p.x or 0, p.z or 0, p.giro or 0, a)
		end
	end)
end
emParalelo(function()
	local d = Instance.new("HumanoidDescription")
	d.HairAccessory = "2956239660"; d.Shirt = 144076436; d.Pants = 398634487
	pele(d, Color3.fromRGB(234, 184, 146))
	criaAtor(d, "Mae", 24, -720, 180, {Papel = "principal"})
end)

-- cosplays (itens reais do catalogo), so de fundo
local COSPLAYS = {
	{nome = "Cosplay_Chara", cabelo = "136479588410875", camisa = 320205064, calca = 344084366, pele = Color3.fromRGB(250, 225, 200),
		x = 55, z = 30, giro = 30, comp = "conversa", extra = {Par = "Cosplay_Sans"}},
	{nome = "Cosplay_Sans", cabelo = "", camisa = 4608275365, calca = 315964942, pele = Color3.fromRGB(245, 245, 245),
		x = 60, z = 33, giro = 0, comp = "conversa", extra = {Par = "Cosplay_Chara"}},
	{nome = "Cosplay_Frisk", cabelo = "13850464674", camisa = 388525770, calca = 398634487, pele = Color3.fromRGB(240, 200, 160),
		x = -30, z = -170, giro = 0, comp = "carrega", extra = {Rota = "entrada"}},
}
-- figurantes classicos (roupas do catalogo)
local CLASSICOS = {
	{nome = "Emo_Dark", cabelo = "7259123616", camisa = 607785314, calca = 398633812, pele = Color3.fromRGB(245, 230, 215), x = 24, z = 38, giro = 0, comp = "esteira", extra = {Esteira = 3}},
	{nome = "Bia_Kawaii", cabelo = "6413290259", camisa = 398634295, calca = 144076512, pele = Color3.fromRGB(245, 230, 215), x = 34, z = 38, giro = 0, comp = "esteira", extra = {Esteira = 4}},
	{nome = "Gu_Gamer", cabelo = "6823338112", camisa = 382537702, calca = 398634487, pele = Color3.fromRGB(245, 205, 60), x = -30, z = -182, giro = 0, comp = "persegue", extra = {Alvo = "Cosplay_Frisk"}},
	{nome = "Duda_Tranca", cabelo = "4684968628", camisa = 855778084, calca = 144076760, pele = Color3.fromRGB(175, 120, 80), x = 22, z = -945, giro = 0, comp = "persegue", extra = {Alvo = "Ryan_Flash"}},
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
if #naoCongelados > 0 then
	warn("[CENA] visual ainda NAO congelado (pode mudar se o jogador trocar de skin): " .. table.concat(naoCongelados, ", ") .. ". Aperte Atualizar kit e salve a place.")
end
