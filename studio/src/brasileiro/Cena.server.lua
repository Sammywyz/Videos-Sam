-- Cena (servidor) do video "Nessa cidade, todo mundo era gringo. Menos ele!" (26/12)
-- Monta a cidade (cafe, restaurante, praca com palco, praia com mar), o cenario da praia do Brasil (a mae)
-- e cria os atores. Quem anima e o LocalScript "Diretor" com o modulo "Anim".
-- Personagens principais: roupas, cabelos e acessorios REAIS do catalogo (HumanoidDescription), cabeca classica.
-- Expressoes: a folha de rostos nossa (ServerStorage > KitGitHub > ImagemExpressoes = id da imagem).

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local MODO = "__MODO__"

local V = Vector3.new
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local mapa = Instance.new("Folder"); mapa.Name = "Mapa"; mapa.Parent = workspace

local function part(nome, tam, pos, cor, mat, pai, forma)
	local p = Instance.new("Part")
	p.Name = nome; p.Size = tam; p.Anchored = true; p.CanCollide = false
	p.Color = cor; p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	if forma then p.Shape = forma end
	if typeof(pos) == "CFrame" then p.CFrame = pos else p.Position = pos end
	p.Parent = pai or mapa
	return p
end
local function texto(p, face, txt, cor, fundo, fonte)
	local sg = Instance.new("SurfaceGui"); sg.Face = face or Enum.NormalId.Front; sg.LightInfluence = 0.3
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.Parent = p
	local tl = Instance.new("TextLabel"); tl.Size = UDim2.fromScale(1, 1); tl.TextScaled = true; tl.Font = fonte or Enum.Font.FredokaOne
	tl.Text = txt; tl.TextColor3 = cor or rgb(30, 30, 30)
	tl.BackgroundTransparency = fundo and 0 or 1; if fundo then tl.BackgroundColor3 = fundo end
	tl.Parent = sg
	return tl
end
local function luz(p, cor, alcance, brilho)
	local l = Instance.new("PointLight"); l.Color = cor or rgb(255, 220, 170); l.Range = alcance or 18; l.Brightness = brilho or 1.2; l.Shadows = true; l.Parent = p
	return l
end

-- ===== CHAO E RUAS =====
part("Grama", V(900, 1, 900), V(0, -0.5, -120), rgb(96, 160, 74), Enum.Material.Grass).CanCollide = true
part("Rua", V(360, 0.2, 26), V(0, 0, 0), rgb(58, 58, 64), Enum.Material.Asphalt)
for x = -170, 170, 14 do part("Faixa", V(6, 0.22, 0.6), V(x, 0.02, 0), rgb(240, 210, 60), Enum.Material.SmoothPlastic) end
part("CalcadaNorte", V(360, 0.21, 9), V(0, 0, 17.5), rgb(196, 192, 184), Enum.Material.Concrete)
part("CalcadaSul", V(360, 0.21, 9), V(0, 0, -17.5), rgb(196, 192, 184), Enum.Material.Concrete)
part("MeioFioN", V(360, 0.4, 0.5), V(0, 0.1, 13), rgb(150, 150, 150), Enum.Material.Concrete)
part("MeioFioS", V(360, 0.4, 0.5), V(0, 0.1, -13), rgb(150, 150, 150), Enum.Material.Concrete)
-- rua que desce da praca ate a praia
part("RuaPraia", V(20, 0.2, 60), V(0, 0, -142), rgb(196, 192, 184), Enum.Material.Concrete)

-- ===== PREDIOS (janelas acendem a noite: o Diretor liga o Neon) =====
local janelas = Instance.new("Folder"); janelas.Name = "Janelas"; janelas.Parent = mapa
local function predio(nome, x0, x1, z0, z1, alt, cor, frente)
	-- frente: +1 = fachada pra -Z (rua no sul), -1 = fachada pra +Z
	local m = Instance.new("Model"); m.Name = nome; m.Parent = mapa
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	part("Bloco", V(x1 - x0, alt, z1 - z0), V(cx, alt / 2, cz), cor, Enum.Material.Brick, m)
	part("Telhado", V(x1 - x0 + 1, 1, z1 - z0 + 1), V(cx, alt + 0.5, cz), rgb(90, 70, 60), Enum.Material.Slate, m)
	local zf = (frente > 0) and (z0 - 0.15) or (z1 + 0.15)
	for andar = 1, math.floor(alt / 8) do
		for x = x0 + 4, x1 - 4, 6 do
			local j = part("Janela", V(3, 3.6, 0.3), V(x, andar * 8 - 2.5, zf), rgb(70, 90, 110), Enum.Material.Glass, janelas)
			j.Transparency = 0.15
		end
	end
	return m
end

-- ===== CAFE (x -64..-24, z 22..52), porta em x -44 virada pra rua =====
local CAFE = Instance.new("Model"); CAFE.Name = "Cafe"; CAFE.Parent = mapa
local CX0, CX1, CZ0, CZ1, CH = -64, -24, 22, 52, 15
local corCafe = rgb(214, 170, 120)
part("PisoCafe", V(40, 0.3, 30), V(-44, 0.05, 37), rgb(150, 105, 70), Enum.Material.WoodPlanks, CAFE)
part("TetoCafe", V(41, 1, 31), V(-44, CH + 0.5, 37), rgb(240, 235, 225), Enum.Material.SmoothPlastic, CAFE)
part("FundoCafe", V(40, CH, 1), V(-44, CH / 2, CZ1 + 0.5), corCafe, Enum.Material.Brick, CAFE)
part("LadoECafe", V(1, CH, 31), V(CX0 - 0.5, CH / 2, 37), corCafe, Enum.Material.Brick, CAFE)
part("LadoDCafe", V(1, CH, 31), V(CX1 + 0.5, CH / 2, 37), corCafe, Enum.Material.Brick, CAFE)
-- fachada: porta de 7 (x -47.5..-40.5) e vitrines grandes dos lados
part("FachadaE", V(16.5, 4, 1), V(-55.75, 2, CZ0 - 0.5), corCafe, Enum.Material.Brick, CAFE)
part("FachadaD", V(16.5, 4, 1), V(-32.25, 2, CZ0 - 0.5), corCafe, Enum.Material.Brick, CAFE)
local vE = part("VitrineE", V(16.5, 7, 0.4), V(-55.75, 7.5, CZ0 - 0.5), rgb(190, 220, 235), Enum.Material.Glass, CAFE); vE.Transparency = 0.6
local vD = part("VitrineD", V(16.5, 7, 0.4), V(-32.25, 7.5, CZ0 - 0.5), rgb(190, 220, 235), Enum.Material.Glass, CAFE); vD.Transparency = 0.6
part("FachadaCima", V(40, 4, 1), V(-44, CH - 2, CZ0 - 0.5), corCafe, Enum.Material.Brick, CAFE)
part("FachadaPortaCima", V(7, 3.5, 1), V(-44, 9.25, CZ0 - 0.5), corCafe, Enum.Material.Brick, CAFE)
local letreiro = part("Letreiro", V(18, 3, 0.4), V(-44, CH - 2, CZ0 - 1.2), rgb(60, 40, 30), Enum.Material.Wood, CAFE)
texto(letreiro, Enum.NormalId.Front, "EMMA'S CAFE", rgb(255, 230, 180))
-- toldo listrado
for i = 0, 7 do
	part("Toldo", V(5, 0.3, 4), CFrame.new(-61.5 + i * 5, 11.2, CZ0 - 2.6) * CFrame.Angles(math.rad(-18), 0, 0), (i % 2 == 0) and rgb(200, 50, 50) or rgb(245, 240, 230), Enum.Material.Fabric, CAFE)
end
-- balcao no fundo (z 44..47), Emma atras dele
part("Balcao", V(26, 3.6, 3), V(-44, 1.8, 45.5), rgb(110, 70, 45), Enum.Material.Wood, CAFE)
part("TampoBalcao", V(26.4, 0.3, 3.4), V(-44, 3.75, 45.5), rgb(235, 230, 220), Enum.Material.Marble, CAFE)
local maq = part("MaquinaCafe", V(3, 2.6, 2), V(-52, 5.2, 45.5), rgb(170, 170, 175), Enum.Material.Metal, CAFE)
part("Prateleira", V(24, 0.4, 1.4), V(-44, 8, 51.3), rgb(110, 70, 45), Enum.Material.Wood, CAFE)
for i = 0, 7 do part("Pote", V(1.2, 1.6, 1.2), V(-54 + i * 2.8, 9, 51.3), ({rgb(200, 120, 60), rgb(90, 140, 90), rgb(230, 200, 120)})[i % 3 + 1], Enum.Material.Glass, CAFE) end
local menu = part("Cardapio", V(10, 5, 0.3), V(-36, 10.5, 51.8), rgb(30, 30, 30), Enum.Material.Slate, CAFE)
texto(menu, Enum.NormalId.Front, "COFFEE  TEA  CAKE", rgb(255, 255, 255))
-- mesas altas (bistro) nos lados; corredor do meio (x -48..-40) livre ate o balcao
local MESAS = {V(-57, 0, 30), V(-57, 0, 38), V(-31, 0, 30), V(-31, 0, 38)}
for i, m in ipairs(MESAS) do
	part("PeMesa", V(0.6, 3.8, 0.6), m + V(0, 1.9, 0), rgb(40, 40, 40), Enum.Material.Metal, CAFE)
	part("Mesa", V(0.3, 3.4, 3.4), CFrame.new(m + V(0, 3.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(235, 225, 210), Enum.Material.Wood, CAFE, Enum.PartType.Cylinder)
	part("Xicara", V(0.5, 0.5, 0.5), CFrame.new(m + V(0.6, 4.3, 0.4)) * CFrame.Angles(0, 0, math.rad(90)), rgb(250, 250, 250), Enum.Material.SmoothPlastic, CAFE, Enum.PartType.Cylinder)
end
for _, p in ipairs({V(-56, CH - 1, 34), V(-32, CH - 1, 34), V(-44, CH - 1, 42), V(-44, CH - 1, 28)}) do
	local l = part("Lustre", V(1.6, 1.6, 1.6), p, rgb(255, 220, 160), Enum.Material.Neon, CAFE, Enum.PartType.Ball)
	luz(l, rgb(255, 210, 160), 26, 1.4)
end
-- bandeirinhas verde e amarelo (so aparecem no final, quando a cidade virou brasileira)
local bandeirinhasCafe = Instance.new("Model"); bandeirinhasCafe.Name = "BandeirinhasCafe"; bandeirinhasCafe.Parent = CAFE
for fila = 0, 2 do
	for i = 0, 18 do
		local b = part("Bandeirinha", V(1.4, 1.4, 0.1), CFrame.new(-62 + i * 2.1, CH - 2.2 - math.sin(i / 18 * math.pi) * 1.2, 28 + fila * 8) * CFrame.Angles(0, 0, math.rad(45)),
			(i % 2 == 0) and rgb(30, 150, 60) or rgb(250, 210, 30), Enum.Material.Fabric, bandeirinhasCafe)
		b.Transparency = 1
	end
end
mapa:SetAttribute("CafePorta", V(-44, 0, 22))

-- ===== RESTAURANTE (x 24..64), porta em x 44, FECHADO =====
local REST = Instance.new("Model"); REST.Name = "Restaurante"; REST.Parent = mapa
local corRest = rgb(160, 70, 60)
part("FundoRest", V(40, 16, 30), V(44, 8, 38), corRest, Enum.Material.Brick, REST)
part("TelhadoRest", V(41, 1, 31), V(44, 16.5, 38), rgb(60, 40, 35), Enum.Material.Slate, REST)
local portaR = part("PortaRest", V(6, 8.5, 0.4), V(44, 4.25, 22.8), rgb(80, 45, 30), Enum.Material.Wood, REST)
local vitR1 = part("VitrineRest1", V(12, 6, 0.3), V(31, 6, 22.85), rgb(25, 25, 35), Enum.Material.Glass, REST)
local vitR2 = part("VitrineRest2", V(12, 6, 0.3), V(57, 6, 22.85), rgb(25, 25, 35), Enum.Material.Glass, REST)
local placaR = part("PlacaFechado", V(4.4, 2.2, 0.15), V(44, 5.6, 22.5), rgb(250, 250, 245), Enum.Material.SmoothPlastic, REST)
texto(placaR, Enum.NormalId.Front, "CLOSED", rgb(200, 30, 30))
local horario = part("Horario", V(5, 1.6, 0.15), V(44, 3.4, 22.5), rgb(250, 250, 245), Enum.Material.SmoothPlastic, REST)
texto(horario, Enum.NormalId.Front, "FECHADO DESDE 17H", rgb(30, 30, 30))
local letR = part("LetreiroRest", V(16, 2.6, 0.4), V(44, 12, 22.4), rgb(30, 30, 30), Enum.Material.Wood, REST)
texto(letR, Enum.NormalId.Front, "DINNER HOUSE", rgb(255, 255, 255))

-- predios da rua (so fachada com janelas)
predio("PredioA", -130, -90, 22, 52, 32, rgb(170, 150, 130), 1)
predio("PredioB", -86, -68, 22, 46, 24, rgb(120, 140, 170), 1)
predio("PredioC", 68, 96, 22, 50, 28, rgb(200, 190, 150), 1)
predio("PredioD", 100, 140, 22, 52, 36, rgb(150, 160, 140), 1)
predio("PredioE", -140, -70, -60, -22, 26, rgb(180, 160, 140), -1)
predio("PredioF", 70, 140, -60, -22, 30, rgb(160, 150, 170), -1)

-- relogio de rua (o Diretor gira os ponteiros: "vou ali e ja volto")
local RELOGIO = Instance.new("Model"); RELOGIO.Name = "Relogio"; RELOGIO.Parent = mapa
part("PosteRelogio", V(0.8, 12, 0.8), V(-8, 6, 17), rgb(30, 40, 35), Enum.Material.Metal, RELOGIO)
local mostrador = part("Mostrador", V(0.6, 4.4, 4.4), CFrame.new(-8, 12.5, 17) * CFrame.Angles(0, math.rad(90), 0), rgb(250, 248, 235), Enum.Material.SmoothPlastic, RELOGIO, Enum.PartType.Cylinder)
part("Aro", V(0.5, 4.9, 4.9), CFrame.new(-8, 12.5, 17.05) * CFrame.Angles(0, math.rad(90), 0), rgb(30, 40, 35), Enum.Material.Metal, RELOGIO, Enum.PartType.Cylinder)
local ph = part("PonteiroHora", V(0.25, 1.2, 0.1), V(-8, 13.05, 16.6), rgb(20, 20, 20), Enum.Material.SmoothPlastic, RELOGIO)
local pm = part("PonteiroMinuto", V(0.18, 1.8, 0.1), V(-8, 13.35, 16.58), rgb(20, 20, 20), Enum.Material.SmoothPlastic, RELOGIO)
RELOGIO:SetAttribute("Centro", V(-8, 12.5, 16.55))

-- ===== PRACA (x -50..50, z -30..-110) com palco =====
local PRACA = Instance.new("Model"); PRACA.Name = "Praca"; PRACA.Parent = mapa
part("PisoPraca", V(100, 0.25, 82), V(0, 0.02, -71), rgb(205, 190, 165), Enum.Material.Cobblestone, PRACA)
for _, c in ipairs({V(-34, 0, -50), V(34, 0, -50), V(-34, 0, -88), V(34, 0, -88)}) do
	part("Canteiro", V(18, 0.6, 14), c + V(0, 0.3, 0), rgb(80, 150, 60), Enum.Material.Grass, PRACA)
	part("Tronco", V(1.4, 8, 1.4), c + V(0, 4, 0), rgb(100, 70, 45), Enum.Material.Wood, PRACA)
	part("Copa", V(9, 9, 9), c + V(0, 10, 0), rgb(60, 130, 50), Enum.Material.Grass, PRACA, Enum.PartType.Ball)
	part("Copa2", V(6, 6, 6), c + V(2.5, 12.5, 1), rgb(70, 145, 55), Enum.Material.Grass, PRACA, Enum.PartType.Ball)
end
local postes = {}
for _, p in ipairs({V(-20, 0, -34), V(20, 0, -34), V(-46, 0, -70), V(46, 0, -70), V(-24, 0, -108), V(20, 0, -108), V(-30, 0, -62)}) do
	part("Poste", V(0.6, 12, 0.6), p + V(0, 6, 0), rgb(30, 35, 35), Enum.Material.Metal, PRACA)
	local l = part("Lampada", V(1.6, 1.6, 1.6), p + V(0, 12.4, 0), rgb(255, 230, 170), Enum.Material.Neon, PRACA, Enum.PartType.Ball)
	luz(l, rgb(255, 215, 150), 30, 1.6)
	table.insert(postes, l)
end
postes[#postes].Name = "LampadaTavinho" -- o poste onde o Tavinho fica sozinho (pisca)
-- palco no fundo da praca, virado pra rua (+Z)
part("Palco", V(30, 3, 12), V(0, 1.5, -100), rgb(120, 85, 55), Enum.Material.WoodPlanks, PRACA)
part("FundoPalco", V(30, 14, 1), V(0, 7, -106.5), rgb(40, 40, 60), Enum.Material.Fabric, PRACA)
local faixa = part("Faixa", V(28, 3.4, 0.3), V(0, 12, -105.8), rgb(250, 250, 245), Enum.Material.Fabric, PRACA)
texto(faixa, Enum.NormalId.Front, "NEW YEAR PARTY  9:00 PM - 9:30 PM", rgb(40, 40, 60))
local proib = part("FaixaProibido", V(16, 2, 0.3), V(0, 8.8, -105.8), rgb(220, 40, 40), Enum.Material.Fabric, PRACA)
texto(proib, Enum.NormalId.Front, "PROIBIDO BARULHO", rgb(255, 255, 255))
local telao = part("Telao", V(8, 5, 0.4), V(10, 5.8, -105.6), rgb(15, 15, 20), Enum.Material.SmoothPlastic, PRACA)
local txtTelao = texto(telao, Enum.NormalId.Front, "", rgb(255, 255, 255)); txtTelao.Name = "Contagem"
local pedMic = part("PedestalMic", V(0.2, 4.4, 0.2), V(0, 5.2, -97), rgb(30, 30, 30), Enum.Material.Metal, PRACA)
part("Microfone", V(0.5, 0.8, 0.5), V(0, 7.6, -97), rgb(40, 40, 40), Enum.Material.Metal, PRACA)
-- placa "PROIBIDO BARULHO" na entrada da praca (cai quando a caixa de som passa)
local placaP = Instance.new("Model"); placaP.Name = "PlacaProibido"; placaP.Parent = PRACA
local postePlaca = part("PostePlaca", V(0.4, 6, 0.4), V(-13.5, 3, -84), rgb(90, 90, 95), Enum.Material.Metal, placaP)
local chapa = part("Chapa", V(4.6, 3.2, 0.2), V(-13.5, 6.8, -84), rgb(250, 250, 250), Enum.Material.SmoothPlastic, placaP)
texto(chapa, Enum.NormalId.Front, "PROIBIDO BARULHO", rgb(200, 30, 30), rgb(250, 250, 250))
texto(chapa, Enum.NormalId.Back, "PROIBIDO BARULHO", rgb(200, 30, 30), rgb(250, 250, 250))
placaP.PrimaryPart = postePlaca
-- canto da festa do Tavinho (perto do poste dele): os objetos nascem escondidos, o Diretor mostra um por um
local FESTA = Instance.new("Model"); FESTA.Name = "FestaTavinho"; FESTA.Parent = mapa
local function escondido(p) p.Transparency = 1; p:SetAttribute("TranspFinal", 0); return p end
local mesaF = escondido(part("MesaFesta", V(5, 0.4, 3), V(-36, 3, -58), rgb(250, 250, 250), Enum.Material.Fabric, FESTA))
escondido(part("PeMesaFesta", V(4.6, 2.8, 2.6), V(-36, 1.4, -58), rgb(240, 240, 240), Enum.Material.Fabric, FESTA))
escondido(part("Panela", V(1.8, 1.6, 1.8), V(-37.5, 4, -58), rgb(150, 150, 160), Enum.Material.Metal, FESTA, Enum.PartType.Cylinder)).CFrame = CFrame.new(-37.5, 4, -58) * CFrame.Angles(0, 0, math.rad(90))
escondido(part("Arroz", V(0.5, 1.6, 1.6), V(-37.5, 4.85, -58), rgb(250, 250, 245), Enum.Material.Sand, FESTA, Enum.PartType.Cylinder)).CFrame = CFrame.new(-37.5, 4.85, -58) * CFrame.Angles(0, 0, math.rad(90))
escondido(part("Bandeja", V(2.2, 0.2, 1.6), V(-34.5, 3.3, -58), rgb(200, 170, 60), Enum.Material.Metal, FESTA))
for i = 0, 5 do
	escondido(part("Brigadeiro", V(0.45, 0.45, 0.45), V(-35.2 + (i % 3) * 0.6, 3.6, -58.4 + math.floor(i / 3) * 0.7), rgb(70, 40, 25), Enum.Material.Sand, FESTA, Enum.PartType.Ball))
end
-- caixa de som (o Diretor pulsa ela com a batida e ela vai pro ombro do Tavinho)
local caixa = Instance.new("Model"); caixa.Name = "CaixaSom"; caixa.Parent = mapa
local corpoCx = part("Corpo", V(2.6, 1.6, 1.4), V(-33, 0.8, -60.5), rgb(25, 25, 30), Enum.Material.SmoothPlastic, caixa)
part("Alto1", V(0.2, 1.1, 1.1), CFrame.new(-33.7, 0.8, -61.21) * CFrame.Angles(0, math.rad(90), 0), rgb(60, 60, 70), Enum.Material.Metal, caixa, Enum.PartType.Cylinder)
part("Alto2", V(0.2, 1.1, 1.1), CFrame.new(-32.3, 0.8, -61.21) * CFrame.Angles(0, math.rad(90), 0), rgb(60, 60, 70), Enum.Material.Metal, caixa, Enum.PartType.Cylinder)
local ledCx = part("Led", V(2.4, 0.15, 0.1), V(-33, 1.45, -61.22), rgb(30, 220, 80), Enum.Material.Neon, caixa)
local alca = part("Alca", V(2, 0.2, 0.3), V(-33, 1.75, -60.5), rgb(40, 40, 40), Enum.Material.Metal, caixa)
for _, p in ipairs(caixa:GetChildren()) do p.Transparency = 1; p:SetAttribute("TranspFinal", 0) end
caixa.PrimaryPart = corpoCx
-- bandeirinhas da festa do Tavinho (entre o poste dele e a arvore)
local bandFesta = Instance.new("Model"); bandFesta.Name = "BandeirinhasFesta"; bandFesta.Parent = FESTA
for i = 0, 12 do
	local b = part("Bandeirinha", V(1.2, 1.2, 0.1), CFrame.new(-30 - i * 0.35, 10.5 - math.sin(i / 12 * math.pi) * 1.5, -62 + i * 1.0) * CFrame.Angles(0, math.rad(70), math.rad(45)),
		(i % 2 == 0) and rgb(30, 150, 60) or rgb(250, 210, 30), Enum.Material.Fabric, bandFesta)
	escondido(b)
end
-- placa do like (o Tavinho ergue)
local placaLike = Instance.new("Model"); placaLike.Name = "PlacaLike"; placaLike.Parent = mapa
local tabua = part("Tabua", V(5.5, 3.2, 0.25), V(-38, 0, -64), rgb(250, 245, 230), Enum.Material.Wood, placaLike)
texto(tabua, Enum.NormalId.Front, "CADA LIKE = 1 FOGUETE!", rgb(30, 120, 50))
texto(tabua, Enum.NormalId.Back, "CADA LIKE = 1 FOGUETE!", rgb(30, 120, 50))
local cabo = part("Cabo", V(0.25, 2.4, 0.25), V(-38, -2.6, -64), rgb(110, 75, 45), Enum.Material.Wood, placaLike)
placaLike.PrimaryPart = cabo
for _, p in ipairs(placaLike:GetChildren()) do p.Transparency = 1; p:SetAttribute("TranspFinal", 0) end

-- ===== PRAIA (areia z -120..-200) e MAR (terreno de agua de z -198 pra la) =====
part("Areia", V(420, 1, 86), V(0, -0.5, -157), rgb(236, 214, 160), Enum.Material.Sand).CanCollide = true
part("AreiaMolhada", V(420, 0.05, 6), V(0, 0.01, -197), rgb(196, 172, 120), Enum.Material.Sand)
local okT = pcall(function()
	workspace.Terrain:FillBlock(CFrame.new(0, -5, -330), V(600, 10, 260), Enum.Material.Water)
	workspace.Terrain:FillBlock(CFrame.new(0, -10.5, -330), V(600, 1, 260), Enum.Material.Sand)
	workspace.Terrain.WaterWaveSize = 0.35; workspace.Terrain.WaterWaveSpeed = 8
	workspace.Terrain.WaterColor = rgb(30, 110, 140); workspace.Terrain.WaterTransparency = 0.35; workspace.Terrain.WaterReflectance = 0.6
end)
if not okT then
	local mar = part("Mar", V(600, 1, 260), V(0, -0.6, -330), rgb(30, 110, 150), Enum.Material.Glass); mar.Transparency = 0.2
end
mapa:SetAttribute("Beira", V(0, 0, -194)) -- onde o pessoal pula as ondas (de frente pro mar, -Z)
-- quiosque e coqueiros na praia
for _, c in ipairs({V(-40, 0, -150), V(44, 0, -146), V(-80, 0, -170), V(90, 0, -165)}) do
	part("TroncoCoq", V(1.2, 14, 1.2), CFrame.new(c + V(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(8)), rgb(130, 95, 55), Enum.Material.Wood)
	for k = 0, 5 do
		part("Folha", V(7, 0.3, 1.6), CFrame.new(c + V(1, 14, 0)) * CFrame.Angles(0, math.rad(k * 60), math.rad(-20)) * CFrame.new(3.2, 0, 0), rgb(50, 140, 50), Enum.Material.Grass)
	end
end

-- ===== PRAIA DO BRASIL (a mae, longe da cidade: x 600) =====
local BR = Instance.new("Model"); BR.Name = "PraiaBrasil"; BR.Parent = mapa
part("AreiaBR", V(160, 1, 60), V(600, -0.5, 30), rgb(240, 220, 170), Enum.Material.Sand, BR).CanCollide = true
pcall(function() workspace.Terrain:FillBlock(CFrame.new(600, -5, -40), V(200, 10, 90), Enum.Material.Water) end)
for _, c in ipairs({V(570, 0, 40), V(632, 0, 44), V(586, 0, 52)}) do
	part("TroncoCoqBR", V(1.2, 14, 1.2), CFrame.new(c + V(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(-6)), rgb(130, 95, 55), Enum.Material.Wood, BR)
	for k = 0, 5 do
		part("FolhaBR", V(7, 0.3, 1.6), CFrame.new(c + V(-0.7, 14, 0)) * CFrame.Angles(0, math.rad(k * 60), math.rad(-20)) * CFrame.new(3.2, 0, 0), rgb(50, 150, 50), Enum.Material.Grass, BR)
	end
end
mapa:SetAttribute("PraiaBR", V(600, 0, 10))

-- ===== LUZ =====
Lighting.ClockTime = 9.5
Lighting.Brightness = 2
local function efeito(classe, nome)
	local e = Lighting:FindFirstChild(nome) or Instance.new(classe)
	e.Name = nome; e.Parent = Lighting
	return e
end
local atm = efeito("Atmosphere", "Atmosfera"); atm.Density = 0.28; atm.Haze = 1.2; atm.Color = rgb(200, 215, 235); atm.Decay = rgb(110, 130, 160)
local bloom = efeito("BloomEffect", "Bloom"); bloom.Intensity = 0.35; bloom.Size = 22; bloom.Threshold = 2.1
local cc = efeito("ColorCorrectionEffect", "Cor"); cc.Saturation = 0.12; cc.Contrast = 0.06
efeito("SunRaysEffect", "Raios").Intensity = 0.04
local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky"); sky.Parent = Lighting; sky.StarCount = 3000
pcall(function() local cl = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds"); cl.Cover = 0.45; cl.Density = 0.6; cl.Parent = workspace.Terrain end)

-- ===== ATORES =====
local pastaAtores = Instance.new("Folder"); pastaAtores.Name = "Atores"; pastaAtores.Parent = workspace
local ANIMS = {"ClimbAnimation", "FallAnimation", "IdleAnimation", "JumpAnimation", "MoodAnimation", "RunAnimation", "SwimAnimation", "WalkAnimation"}
local function limpa(d)
	for _, k in ipairs(ANIMS) do pcall(function() d[k] = 0 end) end
	pcall(function() d:SetEmotes({}) end)
	pcall(function() d:SetEquippedEmotes({}) end)
end
local function pele(d, c) d.HeadColor = c; d.TorsoColor = c; d.LeftArmColor = c; d.RightArmColor = c; d.LeftLegColor = c; d.RightLegColor = c end
local JUNTA_DA_PECA = {LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck",
	LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", LeftHand = "LeftWrist",
	RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow", RightHand = "RightWrist",
	LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee", LeftFoot = "LeftAnkle",
	RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee", RightFoot = "RightAnkle"}
local function paraMotor6D(m)
	for _, c in ipairs(m:GetDescendants()) do
		if c:IsA("AnimationConstraint") and c.Attachment0 and c.Attachment1 then
			local a0, a1 = c.Attachment0, c.Attachment1
			local mo = Instance.new("Motor6D")
			mo.Name = JUNTA_DA_PECA[a1.Parent.Name] or c.Name
			mo.Part0 = a0.Parent; mo.Part1 = a1.Parent
			mo.C0 = a0.CFrame; mo.C1 = a1.CFrame
			mo.Parent = a1.Parent
			c:Destroy()
		end
	end
	for _, c in ipairs(m:GetDescendants()) do if c:IsA("BallSocketConstraint") then c:Destroy() end end
end
local criados = 0
local function criaAtor(d, nome, x, z, giro, attrs)
	limpa(d)
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) end)
	if not ok or not m then warn("[CENA] nao carregou " .. nome .. ": " .. tostring(m)); return nil end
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
	m.DescendantAdded:Connect(function(dd) if dd:IsA("AnimationConstraint") then task.defer(paraMotor6D, m) end end)
	task.delay(0.3, paraMotor6D, m)
	criados = criados + 1
	return m
end
local naoCongelados = {}
local function visualDe(nome, id)
	local kg = SS:FindFirstChild("KitGitHub")
	local vis = kg and kg:FindFirstChild("Visuais")
	local salvo = vis and vis:FindFirstChild(nome)
	if salvo and salvo:IsA("HumanoidDescription") then return salvo:Clone() end
	table.insert(naoCongelados, nome)
	local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
	if ok then return d end
	warn("[CENA] nao achei o avatar de " .. nome .. " (" .. id .. "): " .. tostring(d))
	return nil
end
local tarefas = 0
local function emParalelo(f) tarefas = tarefas + 1; task.spawn(function() local ok, e = pcall(f); if not ok then warn("[CENA] " .. tostring(e)) end; tarefas = tarefas - 1 end) end

-- folha de expressoes: id da imagem que o Sam subiu (ele manda o id e eu ponho aqui), ou um StringValue
-- ServerStorage > KitGitHub > ImagemExpressoes na place (tem prioridade)
local FOLHA_ID = ""
do
	local kg = SS:FindFirstChild("KitGitHub")
	local v = kg and kg:FindFirstChild("ImagemExpressoes")
	local id = (v and v.Value ~= "" and v.Value) or FOLHA_ID
	RS:SetAttribute("FolhaExpressoes", tostring(id))
	if tostring(id) == "" then print("[CENA] sem ImagemExpressoes: os rostos vao ser desenhados por codigo (reserva)") end
end

-- PRINCIPAIS: itens reais do catalogo (ids conferidos na API publica do catalogo em 26/12).
-- Campos de acessorio pelo tipo do item: Hat, Hair, Face, Neck. Cabeca classica (Head = 0) pra expressao encaixar.
local PELE_MORENA, PELE_CLARA, PELE_MEDIA = rgb(196, 140, 98), rgb(245, 214, 186), rgb(224, 172, 130)
local PRINCIPAIS = {
	{nome = "Tavinho", camisa = 104665239372285, calca = 382537806, face = "14610802451", pele = PELE_MORENA, x = -44, z = 10, giro = 0},
	{nome = "Tavinho_Branco", camisa = 13431622406, calca = 131607367775668, face = "14610802451", pele = PELE_MORENA, x = 300, z = 300, giro = 0},
	{nome = "Oliver", camisa = 5939026615, calca = 5939027125, chapeu = "4376938259", pele = PELE_CLARA, x = 300, z = 310, giro = 0},
	{nome = "Emma", camisa = 7772808833, calca = 398633812, face = "16035727009", pele = PELE_CLARA, x = -44, z = 49, giro = 180},
	{nome = "Walter", camisa = 6554200369, calca = 6555797786, chapeu = "5029259191", face = "12014310349", pele = PELE_CLARA, x = 300, z = 320, giro = 0},
	{nome = "Jack", camisa = 398633584, calca = 398633812, chapeu = "8741696706", pele = PELE_MEDIA, x = 300, z = 330, giro = 0},
	{nome = "Cida", camisa = 13431622406, calca = 6986689009, face = "15238215144", pele = PELE_MORENA, x = 600, z = 10, giro = 180},
}
-- figurantes de casaco (roupas do catalogo)
local CASACOS = {
	{nome = "Gringo_Casaco1", camisa = 607785314, calca = 398633812, pescoco = "99860652", cabelo = "", pele = PELE_CLARA},
	{nome = "Gringo_Casaco2", camisa = 14758728581, calca = 398635338, pescoco = "323420663", pele = rgb(250, 225, 205)},
	{nome = "Gringo_Casaco3", camisa = 6124931327, calca = 382537950, chapeu = "5506005860", pele = rgb(230, 190, 160)},
	{nome = "Gringo_Casaco4", camisa = 144076436, calca = 398633812, pescoco = "99860652", pele = rgb(175, 120, 85)},
}
local function veste(f, attrs, x, z, giro)
	emParalelo(function()
		local d = Instance.new("HumanoidDescription")
		d.Head = 0
		if f.camisa then d.Shirt = f.camisa end
		if f.calca then d.Pants = f.calca end
		if f.cabelo then d.HairAccessory = f.cabelo end
		if f.chapeu then d.HatAccessory = f.chapeu end
		if f.face then d.FaceAccessory = f.face end
		if f.pescoco then d.NeckAccessory = f.pescoco end
		pele(d, f.pele or PELE_CLARA)
		local m = criaAtor(d, f.nome, x or f.x or 300, z or f.z or 300, giro or f.giro or 0, attrs)
		if not m then
			-- se algum item sumiu do catalogo, tenta de novo so com a roupa
			local d2 = Instance.new("HumanoidDescription"); d2.Head = 0
			if f.camisa then d2.Shirt = f.camisa end
			if f.calca then d2.Pants = f.calca end
			pele(d2, f.pele or PELE_CLARA)
			criaAtor(d2, f.nome, x or f.x or 300, z or f.z or 300, giro or f.giro or 0, attrs)
		end
	end)
end
for _, f in ipairs(PRINCIPAIS) do veste(f, {Papel = "principal"}) end
for i, f in ipairs(CASACOS) do veste(f, {Papel = "figurante"}, 320 + i * 5, 300) end

-- figurantes de avatar real (lista em ServerStorage > Personagens; o plugin congela o visual)
local okP, PERSONAGENS = pcall(function() return require(SS:WaitForChild("Personagens", 5)) end)
if okP and type(PERSONAGENS) == "table" then
	for i, p in ipairs(PERSONAGENS) do
		emParalelo(function()
			local d = visualDe(p.nome, p.userId)
			if d then criaAtor(d, p.nome, 300 + (i % 8) * 5, 360 + math.floor(i / 8) * 5, 0, {Papel = "figurante"}) end
		end)
	end
else
	warn("[CENA] lista de personagens nao carregou: " .. tostring(PERSONAGENS))
end

-- libera o Diretor quando os principais existirem (figurantes continuam chegando)
local t0 = os.clock()
local function prontos()
	for _, f in ipairs(PRINCIPAIS) do if not pastaAtores:FindFirstChild(f.nome) then return false end end
	return true
end
while not prontos() and os.clock() - t0 < 20 do task.wait(0.1) end
RS:SetAttribute("Modo", MODO)
RS:SetAttribute("Pronto", true)
print("[CENA] principais prontos em " .. string.format("%.1f", os.clock() - t0) .. " s, modo " .. MODO)
while tarefas > 0 and os.clock() - t0 < 40 do task.wait(0.2) end
print("[CENA] " .. criados .. " atores carregados no total")
if #naoCongelados > 0 then
	warn("[CENA] visual ainda NAO congelado: " .. table.concat(naoCongelados, ", ") .. ". Aperte Atualizar kit e salve a place.")
end
