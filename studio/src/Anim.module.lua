-- Anim: animacao feita por codigo (sem Animation assets, nada pra publicar).
-- Cada ator e um R15 com o HumanoidRootPart ANCORADO; este modulo move a raiz e gira as juntas
-- (Motor6D.C0, so no cliente: o Animator nao consegue sobrescrever) todo quadro, com curvas de easing, molas (follow-through) e camadas:
-- parado (respiracao) -> andar/correr/ponta do pe -> posturas (ex.: segurar ovo) -> acoes -> olhar.
local RunS = game:GetService("RunService")

local Anim = {}
Anim.__index = Anim

local V3 = Vector3.new
local ZERO = Vector3.zero
local TAU = math.pi * 2
local rad = math.rad
local function v(x, y, z) return V3(x or 0, y or 0, z or 0) end
local function angulo(a) return (a + math.pi) % TAU - math.pi end

local JUNTA_DA_PECA = {LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck",
	LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", LeftHand = "LeftWrist",
	RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow", RightHand = "RightWrist",
	LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee", LeftFoot = "LeftAnkle",
	RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee", RightFoot = "RightAnkle"}
local JUNTAS = {"Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist",
	"LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle"}

-- mola de cada junta: {frequencia, amortecimento}. Bracos mais soltos (balancam depois do movimento),
-- pernas quase diretas (pe nao escorrega), tronco mais lento que a cabeca (olhos primeiro).
local MOLA = {
	Root = {14, 0.65}, Waist = {11, 0.6}, Neck = {18, 0.62},
	LeftShoulder = {15, 0.45}, RightShoulder = {15, 0.45}, LeftElbow = {13, 0.42}, RightElbow = {13, 0.42},
	LeftWrist = {12, 0.4}, RightWrist = {12, 0.4},
	LeftHip = {45, 0.95}, RightHip = {45, 0.95}, LeftKnee = {45, 0.95}, RightKnee = {45, 0.95},
	LeftAnkle = {40, 0.95}, RightAnkle = {40, 0.95},
}

local E = {
	linear = function(t) return t end,
	inout = function(t) if t < 0.5 then return 4 * t * t * t end return 1 - ((-2 * t + 2) ^ 3) / 2 end,
	out = function(t) return 1 - (1 - t) ^ 3 end,
	ein = function(t) return t * t * t end,
	backout = function(t) local c1 = 1.70158; local c3 = c1 + 1; return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2 end,
	sine = function(t) return -(math.cos(math.pi * t) - 1) / 2 end,
}

-- ================= poses base =================
local function pose_parado(t, s)
	local b = math.sin(t * TAU * 0.27 + s)            -- respiracao
	local w = math.noise(t * 0.16, s, 0.5) * 1.6       -- troca de peso de perna
	local n1 = math.noise(t * 0.33, s, 3.1)
	local n2 = math.noise(t * 0.22, s, 7.7)
	local p = {}
	p.RootPos = v(0, 0.035 * b - math.abs(w) * 0.06, 0)
	p.Root = v(0, n2 * 6, -w * 4)
	p.Waist = v(1.6 * b, n1 * 4, w * 2.5)
	p.Neck = v(-1.2 * b + n2 * 4, n1 * 9, -w * 2)
	p.LeftShoulder = v(2 + n1 * 3, 0, -6 - 1.4 * b)
	p.RightShoulder = v(2 - n1 * 3, 0, 6 + 1.4 * b)
	p.LeftElbow = v(10 + n2 * 4); p.RightElbow = v(10 - n2 * 4)
	p.LeftWrist = v(4); p.RightWrist = v(4)
	local kL = 3 + math.max(0, w) * 12
	local kR = 3 + math.max(0, -w) * 12
	p.LeftHip = v(kL * 0.5, 0, w * 4); p.RightHip = v(kR * 0.5, 0, w * 4)
	p.LeftKnee = v(-kL); p.RightKnee = v(-kR)
	p.LeftAnkle = v(kL * 0.5); p.RightAnkle = v(kR * 0.5)
	return p
end

-- ================= ciclo de passos (andar / correr / ponta do pe) =================
-- Cada perna tem apoio (pe no chao) e balanco (pe no ar). No apoio o quadril gira de +A ate -A de um jeito que o pe
-- fica parado no chao (sem escorregar); o tamanho do ciclo sai disso (passada = 2 * perna * sen(A) / fracao de apoio).
local function L3(a, b, c, k, ag) return (a + (b - a) * k) * (1 - ag) + c * ag end
local function gait(k, ag)
	-- amplitude do quadril (graus) e fracao do ciclo com o pe no chao: andar 0,62 / correr 0,25 (tem fase no ar)
	return L3(30, 34, 20, k, ag), L3(0.62, 0.25, 0.7, k, ag)
end
local function suave(u) return 0.5 - 0.5 * math.cos(math.pi * math.clamp(u, 0, 1)) end
-- uma perna: devolve angulo do quadril, joelho e tornozelo (extra) e o quanto ela esta no ar (0..1)
local function perna(f, A, sf, k, ag)
	local sA = math.sin(math.rad(A))
	if f < sf then
		local u = f / sf
		local hip = math.deg(math.asin(sA * (1 - 2 * u)))          -- pe parado no chao
		local knee = -(L3(10, 20, 32, k, ag) * math.sin(math.pi * u) + L3(4, 6, 30, k, ag))
		local tor = -L3(22, 34, 10, k, ag) * suave((u - 0.7) / 0.3)  -- empurra com a ponta do pe no fim do apoio
		return hip, knee, tor, 0
	end
	local u = (f - sf) / (1 - sf)
	local hip = -A + 2 * A * suave(u) + L3(4, 10, 2, k, ag) * math.sin(math.pi * u) -- passa um pouco e volta
	local knee = -(L3(62, 112, 70, k, ag) * math.sin(math.pi * (u ^ 0.7)) + L3(4, 6, 30, k, ag))
	local tor = L3(10, 6, 12, k, ag) * math.sin(math.pi * u)            -- ponta do pe pra cima no ar
	return hip, knee, tor, math.sin(math.pi * u)
end

-- altura (vertical) que a perna alcanca do quadril ate o pe, com coxa e canela de tamanho Lc
local function alcance(hip, knee, incl, Lc)
	local th = math.rad(incl + hip); local ts = math.rad(incl + hip + knee)
	return Lc * (math.cos(th) + math.cos(ts))
end

-- f = fase do ciclo (0..1), k = 0 andar / 1 correr, ag = 0..1 agachado (ponta do pe), pl = tamanho da perna
local function pose_locomocao(f, k, ag, pl)
	pl = pl or 2
	local A, sf = gait(k, ag)
	local fR = (f + 0.5) % 1
	local hipL, kneeL, torL, arL = perna(f, A, sf, k, ag)
	local hipR, kneeR, torR, arR = perna(fR, A, sf, k, ag)
	local p = {}
	local incl = -(L3(4, 14, 18, k, ag))                       -- tronco pra frente (mais na corrida)
	local vies = -incl * 0.8                                    -- pernas acompanham a inclinacao
	p.LeftHip = v(hipL + vies); p.RightHip = v(hipR + vies)
	p.LeftKnee = v(kneeL); p.RightKnee = v(kneeR)
	-- pe paralelo ao chao + empurrao/ponta
	p.LeftAnkle = v(-(hipL + vies + kneeL + incl) + torL)
	p.RightAnkle = v(-(hipR + vies + kneeR + incl) + torR)
	-- altura do quadril sai das pernas: o pe que esta no chao fica no chao (sem afundar nem flutuar).
	-- andar sobe no meio do passo (perna reta), correr desce quando o joelho dobra e sobe no ar.
	local Lc = pl * 0.5
	local eL = alcance(hipL + vies, kneeL, incl, Lc)
	local eR = alcance(hipR + vies, kneeR, incl, Lc)
	local bob
	local noChaoL, noChaoR = f < sf, fR < sf
	if noChaoL and noChaoR then bob = math.max(eL, eR) -- o pe de tras sobe na ponta
	elseif noChaoL then bob = eL
	elseif noChaoR then bob = eR
	else
		-- no ar (corrida): sai do pe que levantou e cai no pe que vai pisar, num arco
		local saiu, vai, u
		if f >= sf and f < 0.5 then saiu, vai, u = f, fR, (f - sf) / (0.5 - sf) else saiu, vai, u = fR, f, (fR - sf) / (0.5 - sf) end
		local h1, k1 = perna(sf, A, sf, k, ag)
		local h2, k2 = perna(0, A, sf, k, ag)
		local e1, e2 = alcance(h1 + vies, k1, incl, Lc), alcance(h2 + vies, k2, incl, Lc)
		bob = e1 + (e2 - e1) * u + L3(0, 0.15, 0, k, ag) * math.sin(math.pi * math.clamp(u, 0, 1))
	end
	bob = bob - 2 * Lc
	local s = (hipL - hipR) / (2 * A)                           -- -1..1, perna esquerda na frente = +1
	local tw = L3(6, 10, 4, k, ag)
	p.RootPos = v(0, bob, 0)
	p.Root = v(incl, -tw * s, L3(3.5, 2, 1, k, ag) * (arL - arR))  -- gira com a perna da frente e cai pro lado da perna no ar
	p.Waist = v(-L3(1, 4, 8, k, ag), tw * 1.6 * s, -L3(3.5, 2, 1, k, ag) * (arL - arR) * 0.6) -- ombro contra o quadril
	p.Neck = v(-incl * 0.7, -tw * 0.6 * s, 0)
	-- bracos opostos as pernas, cotovelo mais dobrado na corrida
	local armA = L3(26, 58, 10, k, ag)
	local frente = L3(4, 14, 24, k, ag)
	p.LeftShoulder = v(-armA * s + frente, 0, -L3(5, 12, 10, k, ag))
	p.RightShoulder = v(armA * s + frente, 0, L3(5, 12, 10, k, ag))
	local elb = L3(14, 84, 70, k, ag)
	p.LeftElbow = v(elb + L3(14, 20, 6, k, ag) * math.max(0, -s))
	p.RightElbow = v(elb + L3(14, 20, 6, k, ag) * math.max(0, s))
	p.LeftWrist = v(L3(4, -8, -18, k, ag)); p.RightWrist = v(L3(4, -8, -18, k, ag))
	return p
end
-- distancia (studs) que o corpo anda em um ciclo inteiro (dois passos)
local function tamanhoCiclo(pernaLen, k, ag)
	local A, sf = gait(k, ag)
	return 2 * pernaLen * math.sin(math.rad(A)) / sf
end

-- ================= acoes (keyframes) =================
-- cada clip: entra (tempo do 1o key = mistura de entrada), sai (mistura de saida), keys {t, e, pose}
local CLIPS = {}
local function clip(nome, def)
	-- completa juntas que faltam em algum key (repete o key anterior / seguinte)
	local usadas = {}
	for _, k in ipairs(def.keys) do for j in pairs(k.p) do usadas[j] = true end end
	for i, k in ipairs(def.keys) do
		for j in pairs(usadas) do
			if k.p[j] == nil then
				local achou = nil
				for b = i - 1, 1, -1 do if def.keys[b].p[j] then achou = def.keys[b].p[j]; break end end
				if not achou then for f = i + 1, #def.keys do if def.keys[f].p[j] then achou = def.keys[f].p[j]; break end end end
				k.p[j] = achou
			end
		end
	end
	def.mask = usadas
	def.fim = def.keys[#def.keys].t
	def.eventos = def.eventos or {}
	CLIPS[nome] = def
end
local function pernas(h, k, a) return {LeftHip = v(h), RightHip = v(h), LeftKnee = v(k), RightKnee = v(k), LeftAnkle = v(a), RightAnkle = v(a)} end
local function junta(...) local r = {} for _, t in ipairs({...}) do for k, x in pairs(t) do r[k] = x end end return r end

clip("pegar", {entra = 0.3, sai = 0.35, eventos = {{t = 0.66, nome = "pega"}}, keys = {
	{t = 0.3, e = "out", p = junta(pernas(6, -12, 6), {RootPos = v(0, -0.1), Root = v(-4), Waist = v(-6), Neck = v(-28),
		RightShoulder = v(15, 0, 8), RightElbow = v(20), RightWrist = v(0), LeftShoulder = v(5, 0, -8), LeftElbow = v(15)})},
	{t = 0.62, e = "inout", p = {RootPos = v(0, -0.95), Root = v(-22), Waist = v(-18), Neck = v(-18),
		LeftHip = v(62), RightHip = v(48), LeftKnee = v(-92), RightKnee = v(-80), LeftAnkle = v(30), RightAnkle = v(32),
		RightShoulder = v(78, 0, 6), RightElbow = v(12), RightWrist = v(-10), LeftShoulder = v(25, 0, -25), LeftElbow = v(35)}},
	{t = 0.8, e = "out", p = {RootPos = v(0, -0.88), RightElbow = v(32), Neck = v(-22)}},
	{t = 1.15, e = "backout", p = junta(pernas(4, -8, 4), {RootPos = v(0, 0.05), Root = v(4), Waist = v(4), Neck = v(-12),
		RightShoulder = v(45, 0, 5), RightElbow = v(85), RightWrist = v(5), LeftShoulder = v(10, 0, -8), LeftElbow = v(20)})},
	{t = 1.5, e = "inout", p = {RootPos = v(0, 0), Root = v(0), Waist = v(2), Neck = v(-6)}},
}})

clip("comemorar", {entra = 0.2, sai = 0.4, keys = {
	{t = 0.2, e = "out", p = junta(pernas(14, -28, 14), {RootPos = v(0, -0.3), Root = v(-6), Waist = v(-6), Neck = v(-10),
		RightShoulder = v(35, 0, 5), RightElbow = v(95), RightWrist = v(0), LeftShoulder = v(10, 0, -10), LeftElbow = v(40)})},
	{t = 0.5, e = "backout", p = junta(pernas(0, -3, -12), {RootPos = v(0, 0.25), Root = v(6), Waist = v(8), Neck = v(18),
		RightShoulder = v(170, 0, 12), RightElbow = v(8), RightWrist = v(-10), LeftShoulder = v(30, 0, -55), LeftElbow = v(20)})},
	{t = 0.75, e = "inout", p = {RootPos = v(0, 0.1), RightShoulder = v(160, 0, 16), LeftShoulder = v(26, 0, -62), Neck = v(14)}},
	{t = 1.0, e = "inout", p = {RootPos = v(0, 0.25), RightShoulder = v(172, 0, 10), LeftShoulder = v(32, 0, -50), Neck = v(20)}},
	{t = 1.35, e = "inout", p = {RootPos = v(0, 0.18), RightShoulder = v(168, 0, 12), Neck = v(16)}},
}})

clip("apontar", {entra = 0.18, sai = 0.3, keys = {
	{t = 0.18, e = "out", p = {Waist = v(0, -14), Neck = v(0, 6), RightShoulder = v(25, 0, 12), RightElbow = v(70), RightWrist = v(0),
		LeftShoulder = v(-8, 0, -30), LeftElbow = v(90)}},
	{t = 0.4, e = "backout", p = {Waist = v(-4, 14), Neck = v(-4, -10), RightShoulder = v(90, 0, 4), RightElbow = v(4), RightWrist = v(-6),
		LeftShoulder = v(-12, 0, -38), LeftElbow = v(100)}},
	{t = 0.58, e = "inout", p = {RightShoulder = v(82, 0, 4), RightElbow = v(10), Neck = v(-6, -10, 3)}},
	{t = 0.74, e = "inout", p = {RightShoulder = v(93, 0, 3), RightElbow = v(2), Neck = v(-2, -10, -3)}},
	{t = 0.9, e = "inout", p = {RightShoulder = v(84, 0, 4), RightElbow = v(10), Neck = v(-6, -10, 3)}},
	{t = 1.06, e = "inout", p = {RightShoulder = v(91, 0, 4), RightElbow = v(3), Neck = v(-3, -10, 0)}},
	{t = 1.7, e = "inout", p = {RightShoulder = v(88, 0, 4), RightElbow = v(5)}},
}})

clip("susto", {entra = 0.08, sai = 0.3, keys = {
	{t = 0.08, e = "out", p = junta(pernas(22, -42, 20), {RootPos = v(0, -0.35), Root = v(-6), Waist = v(-10), Neck = v(-12),
		LeftShoulder = v(35, 0, -25), RightShoulder = v(35, 0, 25), LeftElbow = v(95), RightElbow = v(95), LeftWrist = v(0), RightWrist = v(0)})},
	{t = 0.3, e = "out", p = {RootPos = v(0, 2.4), Root = v(12), Waist = v(10), Neck = v(25),
		LeftHip = v(55), RightHip = v(35), LeftKnee = v(-95), RightKnee = v(-60), LeftAnkle = v(20), RightAnkle = v(20),
		LeftShoulder = v(150, 0, -45), RightShoulder = v(155, 0, 40), LeftElbow = v(15), RightElbow = v(15)}},
	{t = 0.5, e = "inout", p = {RootPos = v(0, 2.1), Neck = v(18), LeftHip = v(40), RightHip = v(50), LeftKnee = v(-70), RightKnee = v(-85),
		LeftShoulder = v(138, 0, -58), RightShoulder = v(142, 0, 55)}},
	{t = 0.72, e = "ein", p = junta(pernas(50, -95, 40), {RootPos = v(0, -0.65), Root = v(-12), Waist = v(-10), Neck = v(-5),
		LeftShoulder = v(45, 0, -50), RightShoulder = v(45, 0, 50), LeftElbow = v(40), RightElbow = v(40)})},
	{t = 1.0, e = "backout", p = junta(pernas(4, -8, 4), {RootPos = v(0, 0), Root = v(3), Waist = v(2), Neck = v(4),
		LeftShoulder = v(15, 0, -20), RightShoulder = v(15, 0, 20), LeftElbow = v(50), RightElbow = v(50)})},
}})

clip("olharLados", {entra = 0.35, sai = 0.25, keys = {
	{t = 0.35, e = "out", p = {Neck = v(0, 55), Waist = v(0, 22)}},
	{t = 1.0, e = "inout", p = {Neck = v(-5, 58), Waist = v(0, 24)}},
	{t = 1.4, e = "inout", p = {Neck = v(0, -60), Waist = v(0, -24)}},
	{t = 2.0, e = "inout", p = {Neck = v(-5, -62), Waist = v(0, -25)}},
	{t = 2.4, e = "inout", p = {Neck = v(0, 0), Waist = v(0, 0)}},
}})

clip("acenar", {entra = 0.3, sai = 0.35, keys = {
	{t = 0.3, e = "backout", p = {RightShoulder = v(0, 0, 160), RightElbow = v(30), Neck = v(0, 0, 8), Waist = v(0, 0, -3)}},
	{t = 0.5, e = "inout", p = {RightShoulder = v(0, 0, 140), RightElbow = v(42)}},
	{t = 0.7, e = "inout", p = {RightShoulder = v(0, 0, 162), RightElbow = v(28)}},
	{t = 0.9, e = "inout", p = {RightShoulder = v(0, 0, 140), RightElbow = v(42)}},
	{t = 1.1, e = "inout", p = {RightShoulder = v(0, 0, 162), RightElbow = v(28)}},
	{t = 1.35, e = "inout", p = {RightShoulder = v(0, 0, 155), RightElbow = v(32)}},
}})

clip("conversa", {entra = 0.3, sai = 0.35, keys = {
	{t = 0.3, e = "out", p = {RightShoulder = v(30, 0, 10), RightElbow = v(75), RightWrist = v(-10), LeftShoulder = v(4, 0, -7), LeftElbow = v(14), Neck = v(-4, 8)}},
	{t = 0.7, e = "inout", p = {RightShoulder = v(40, 0, 22), RightElbow = v(55), Neck = v(4, 6, 3)}},
	{t = 1.1, e = "inout", p = {LeftShoulder = v(32, 0, -15), LeftElbow = v(70), RightShoulder = v(20, 0, 8), RightElbow = v(40), Neck = v(-5, -4)}},
	{t = 1.5, e = "inout", p = {LeftShoulder = v(38, 0, -25), LeftElbow = v(55), Neck = v(3, -6, -3)}},
	{t = 1.9, e = "inout", p = {LeftShoulder = v(10, 0, -8), LeftElbow = v(20), RightShoulder = v(8, 0, 7), RightElbow = v(15), Neck = v(0, 0)}},
}})

clip("rir", {entra = 0.2, sai = 0.3, keys = {
	{t = 0.2, e = "out", p = {Neck = v(18), Waist = v(8), LeftShoulder = v(5, 0, -10), RightShoulder = v(5, 0, 10), LeftElbow = v(30), RightElbow = v(30)}},
	{t = 0.35, e = "inout", p = {Neck = v(10), Waist = v(4), LeftShoulder = v(5, 0, -15), RightShoulder = v(5, 0, 15)}},
	{t = 0.5, e = "inout", p = {Neck = v(20), Waist = v(9), LeftShoulder = v(5, 0, -10), RightShoulder = v(5, 0, 10)}},
	{t = 0.65, e = "inout", p = {Neck = v(10), Waist = v(4), LeftShoulder = v(5, 0, -15), RightShoulder = v(5, 0, 15)}},
	{t = 0.8, e = "inout", p = {Neck = v(18), Waist = v(8)}},
	{t = 1.1, e = "inout", p = {Neck = v(-10), Waist = v(-6), LeftElbow = v(70), RightElbow = v(70)}},
	{t = 1.4, e = "inout", p = {Neck = v(0), Waist = v(0), LeftElbow = v(20), RightElbow = v(20)}},
}})

-- agachar (amarrar o tenis / sentar em cima do ovo): use com {segurar = true} e solte com pararAcao("agachar")
clip("agachar", {entra = 0.25, sai = 0.3, keys = {
	{t = 0.25, e = "out", p = junta(pernas(72, -112, 40), {RootPos = v(0, -1.3), Root = v(-8), Waist = v(-14), Neck = v(-24),
		LeftShoulder = v(42, 0, -14), RightShoulder = v(42, 0, 14), LeftElbow = v(62), RightElbow = v(62), LeftWrist = v(0), RightWrist = v(0)})},
	{t = 0.6, e = "inout", p = {RootPos = v(0, -1.25), Neck = v(-18)}},
}})

-- ===== clips do video "unico brasileiro" (26/12) =====
-- abraco de urso: bracos abertos, fecha em volta do outro e balanca
clip("abracar", {entra = 0.2, sai = 0.35, keys = {
	{t = 0.2, e = "out", p = {LeftShoulder = v(70, 0, -55), RightShoulder = v(70, 0, 55), LeftElbow = v(10), RightElbow = v(10), Waist = v(-4), Neck = v(6)}},
	{t = 0.45, e = "backout", p = {LeftShoulder = v(80, 0, -12), RightShoulder = v(80, 0, 12), LeftElbow = v(80), RightElbow = v(80), Waist = v(-8), Neck = v(-4)}},
	{t = 0.75, e = "inout", p = {Waist = v(-8, 0, 6), Root = v(0, 0, 4)}},
	{t = 1.05, e = "inout", p = {Waist = v(-8, 0, -6), Root = v(0, 0, -4)}},
	{t = 1.35, e = "inout", p = {Waist = v(-8, 0, 6), Root = v(0, 0, 4)}},
	{t = 1.6, e = "inout", p = {Waist = v(-6, 0, 0), Root = v(0, 0, 0)}},
}})
-- pulo de onda: agacha, pula com os bracos pra cima e cai
clip("pular", {entra = 0.1, sai = 0.25, keys = {
	{t = 0.12, e = "out", p = junta(pernas(30, -55, 25), {RootPos = v(0, -0.5), Root = v(-6), LeftShoulder = v(-20, 0, -15), RightShoulder = v(-20, 0, 15), LeftElbow = v(20), RightElbow = v(20)})},
	{t = 0.38, e = "out", p = junta(pernas(12, -30, 10), {RootPos = v(0, 2.6), Root = v(4), Neck = v(10), LeftShoulder = v(160, 0, -25), RightShoulder = v(160, 0, 25), LeftElbow = v(10), RightElbow = v(10)})},
	{t = 0.62, e = "ein", p = junta(pernas(28, -50, 22), {RootPos = v(0, -0.35), Root = v(-4), LeftShoulder = v(40, 0, -35), RightShoulder = v(40, 0, 35)})},
	{t = 0.8, e = "out", p = junta(pernas(4, -8, 4), {RootPos = v(0, 0), Root = v(0), Neck = v(0), LeftShoulder = v(10, 0, -12), RightShoulder = v(10, 0, 12), LeftElbow = v(15), RightElbow = v(15)})},
}})
-- danca (samba de Roblox): use com {segurar = true} e solte com pararAcao("dancar")
clip("dancar", {entra = 0.2, sai = 0.3, keys = {
	{t = 0.2, e = "inout", p = junta(pernas(10, -20, 10), {RootPos = v(0, -0.2), Root = v(0, 12, 0), Waist = v(0, -10, 6), LeftShoulder = v(30, 0, -70), RightShoulder = v(120, 0, 30), LeftElbow = v(40), RightElbow = v(30), Neck = v(0, 10, 0)})},
	{t = 0.45, e = "inout", p = junta(pernas(4, -8, 4), {RootPos = v(0, 0.15), Root = v(0, -12, 0), Waist = v(0, 10, -6), LeftShoulder = v(120, 0, -30), RightShoulder = v(30, 0, 70), LeftElbow = v(30), RightElbow = v(40), Neck = v(0, -10, 0)})},
	{t = 0.7, e = "inout", p = junta(pernas(10, -20, 10), {RootPos = v(0, -0.2), Root = v(0, 12, 0), Waist = v(0, -10, 6), LeftShoulder = v(30, 0, -70), RightShoulder = v(120, 0, 30), LeftElbow = v(40), RightElbow = v(30), Neck = v(0, 10, 0)})},
	{t = 0.95, e = "inout", p = junta(pernas(4, -8, 4), {RootPos = v(0, 0.15), Root = v(0, -12, 0), Waist = v(0, 10, -6), LeftShoulder = v(120, 0, -30), RightShoulder = v(30, 0, 70), LeftElbow = v(30), RightElbow = v(40), Neck = v(0, -10, 0)})},
}})
-- palminha de dedo (aplauso educado, sem barulho)
clip("palminha", {entra = 0.2, sai = 0.3, keys = {
	{t = 0.2, e = "out", p = {LeftShoulder = v(40, 0, -20), RightShoulder = v(40, 0, 20), LeftElbow = v(80), RightElbow = v(80), LeftWrist = v(0), RightWrist = v(0)}},
	{t = 0.35, e = "inout", p = {LeftShoulder = v(42, 0, -12), RightShoulder = v(42, 0, 12)}},
	{t = 0.5, e = "inout", p = {LeftShoulder = v(40, 0, -20), RightShoulder = v(40, 0, 20)}},
	{t = 0.65, e = "inout", p = {LeftShoulder = v(42, 0, -12), RightShoulder = v(42, 0, 12)}},
	{t = 0.8, e = "inout", p = {LeftShoulder = v(40, 0, -20), RightShoulder = v(40, 0, 20)}},
	{t = 0.95, e = "inout", p = {LeftShoulder = v(42, 0, -12), RightShoulder = v(42, 0, 12)}},
	{t = 1.2, e = "inout", p = {LeftShoulder = v(40, 0, -20), RightShoulder = v(40, 0, 20)}},
}})
-- shhh: dedo na boca e corpo pra frente
clip("shh", {entra = 0.12, sai = 0.3, keys = {
	{t = 0.12, e = "backout", p = {RightShoulder = v(95, 0, 28), RightElbow = v(135), RightWrist = v(-10), Waist = v(-8), Neck = v(-4)}},
	{t = 0.9, e = "inout", p = {RightShoulder = v(98, 0, 30), RightElbow = v(138), Waist = v(-10), Neck = v(-6)}},
}})
-- apito na boca (guarda)
clip("apitar", {entra = 0.1, sai = 0.3, keys = {
	{t = 0.1, e = "backout", p = {RightShoulder = v(100, 0, 22), RightElbow = v(140), RightWrist = v(0), Neck = v(-12), Waist = v(-6), LeftShoulder = v(10, 0, -40), LeftElbow = v(30)}},
	{t = 0.4, e = "inout", p = {Neck = v(-8), Waist = v(-4)}},
	{t = 0.7, e = "inout", p = {Neck = v(-12), Waist = v(-6)}},
	{t = 1.0, e = "inout", p = {Neck = v(-8), Waist = v(-4)}},
}})
-- comer de colher (mao vai da tigela a boca)
clip("comer", {entra = 0.2, sai = 0.3, keys = {
	{t = 0.2, e = "out", p = {RightShoulder = v(50, 0, 10), RightElbow = v(70), LeftShoulder = v(40, 0, -8), LeftElbow = v(90), Neck = v(-10)}},
	{t = 0.45, e = "inout", p = {RightShoulder = v(70, 0, 25), RightElbow = v(135), Neck = v(2)}},
	{t = 0.7, e = "inout", p = {RightShoulder = v(50, 0, 10), RightElbow = v(70), Neck = v(-10)}},
	{t = 0.95, e = "inout", p = {RightShoulder = v(70, 0, 25), RightElbow = v(135), Neck = v(2)}},
	{t = 1.3, e = "inout", p = {RightShoulder = v(55, 0, 12), RightElbow = v(90), Neck = v(4)}},
}})
-- "duro igual tabua": braco colado no corpo, corpo reto, tremidinha
clip("tabua", {entra = 0.1, sai = 0.4, keys = {
	{t = 0.1, e = "out", p = {LeftShoulder = v(0, 0, -2), RightShoulder = v(0, 0, 2), LeftElbow = v(0), RightElbow = v(0), LeftWrist = v(0), RightWrist = v(0), Waist = v(4), Neck = v(6), Root = v(3)}},
	{t = 0.3, e = "inout", p = {Root = v(3, 0, 2)}},
	{t = 0.5, e = "inout", p = {Root = v(3, 0, -2)}},
	{t = 0.7, e = "inout", p = {Root = v(3, 0, 2)}},
	{t = 0.9, e = "inout", p = {Root = v(3, 0, 0)}},
}})

local POSTURAS = {
	segurarOvo = {RightShoulder = v(42, 0, 6), RightElbow = v(88), RightWrist = v(5)},
	-- ovo grande abracado na frente do peito com os dois bracos (firme na corrida: substitui o balanco dos bracos)
	carregarOvo = {LeftShoulder = v(30, 0, 22), RightShoulder = v(30, 0, -22), LeftElbow = v(50), RightElbow = v(50), LeftWrist = v(-8), RightWrist = v(-8)},
	maoNaCintura = {LeftShoulder = v(-12, 0, -38), LeftElbow = v(100), RightShoulder = v(-12, 0, 38), RightElbow = v(100)},
	-- video "unico brasileiro"
	maoEstendida = {RightShoulder = v(60, 0, 4), RightElbow = v(15), RightWrist = v(0)},          -- quer apertar a mao
	bracosAbertos = {LeftShoulder = v(30, 0, -80), RightShoulder = v(30, 0, 80), LeftElbow = v(20), RightElbow = v(20)},
	xicara = {RightShoulder = v(40, 0, 8), RightElbow = v(100), RightWrist = v(-10)},            -- segura a xicara na frente do peito
	prato = {LeftShoulder = v(45, 0, -10), RightShoulder = v(45, 0, 10), LeftElbow = v(70), RightElbow = v(70)}, -- prato nas duas maos
	celular = {RightShoulder = v(55, 0, 12), RightElbow = v(105), RightWrist = v(-15), Neck = v(-14)}, -- olhando o celular
	selfie = {RightShoulder = v(95, 0, 18), RightElbow = v(25), RightWrist = v(-20), Neck = v(-4)},    -- chamada de video, braco esticado
	caixaOmbro = {RightShoulder = v(165, 0, 10), RightElbow = v(110), RightWrist = v(0), LeftShoulder = v(10, 0, -20), LeftElbow = v(30)}, -- caixa de som no ombro
	placa = {LeftShoulder = v(150, 0, -12), RightShoulder = v(150, 0, 12), LeftElbow = v(15), RightElbow = v(15)},      -- placa erguida acima da cabeca
	mala = {RightShoulder = v(0, 0, 14), RightElbow = v(6), RightWrist = v(0)},                    -- puxando a mala
	tristeOmbros = {Neck = v(-18), Waist = v(-6), LeftShoulder = v(-4, 0, -4), RightShoulder = v(-4, 0, 4)},
}

local MODOS = { -- velocidade (studs/s), aceleracao, freio, marcha (0 andar 1 correr), agachado
	andar = {vel = 4.6, acel = 8, freio = 8, k = 0, ag = 0},
	correr = {vel = 19, acel = 26, freio = 26, k = 1, ag = 0},
	turbo = {vel = 34, acel = 40, freio = 40, k = 1, ag = 0}, -- quem upou velocidade na esteira
	top = {vel = 50, acel = 60, freio = 60, k = 1, ag = 0}, -- TOP runners (cosplay Uma Musume): as mais rapidas do servidor
	fininho = {vel = 2.8, acel = 6, freio = 6, k = 0, ag = 1},
}

-- ================= mistura =================
local function aplica(base, pose, w, mask)
	if w <= 0.0001 then return end
	for _, j in ipairs(JUNTAS) do
		if (not mask or mask[j]) and pose[j] then base[j] = (base[j] or ZERO):Lerp(pose[j], w) end
	end
	if (not mask or mask.RootPos) and pose.RootPos then base.RootPos = (base.RootPos or ZERO):Lerp(pose.RootPos, w) end
end
local function amostra(c, t)
	local ks = c.keys
	if t <= ks[1].t then return ks[1].p end
	for i = 2, #ks do
		if t <= ks[i].t then
			local a, b = ks[i - 1], ks[i]
			local u = (E[b.e or "inout"])((t - a.t) / (b.t - a.t))
			local r = {}
			for j in pairs(c.mask) do r[j] = a.p[j]:Lerp(b.p[j], u) end
			return r
		end
	end
	return ks[#ks].p
end

-- ================= ator =================
local ATORES = {}
local separar

local C0ORIG = setmetatable({}, {__mode = "k"})
function Anim:_achaJuntas(avisar)
	local model = self.model
	self.motores = {}
	local nAC = 0
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then
			local j = (d.Part1 and JUNTA_DA_PECA[d.Part1.Name]) or (MOLA[d.Name] and d.Name)
			if j and not self.motores[j] then self.motores[j] = d end
		elseif d:IsA("AnimationConstraint") then nAC = nAC + 1 end
	end
	self.c0 = {}
	local nJ = 0
	for j, m in pairs(self.motores) do
		if not C0ORIG[m] then C0ORIG[m] = m.C0 end -- C0 de fabrica (antes de eu mexer)
		self.c0[j] = C0ORIG[m]; nJ = nJ + 1
	end
	if avisar or nJ ~= self.nJuntas then
		if nJ < 15 then warn("[ANIM] " .. model.Name .. ": " .. nJ .. " juntas Motor6D de 15, " .. nAC .. " AnimationConstraint (vou procurar de novo)")
		elseif not avisar then print("[ANIM] " .. model.Name .. ": achei as 15 juntas") end
	end
	self.nJuntas = nJ
	self.proxBusca = 0.5
end

function Anim.novo(model, semente)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp then return nil end
	local self = setmetatable({}, Anim)
	self.model, self.hum, self.hrp = model, hum, hrp
	self.cab = model:FindFirstChild("Head")
	self.maoD = model:FindFirstChild("RightHand")
	self:_achaJuntas(true)
	local an = hum:FindFirstChildOfClass("Animator"); if an then an:Destroy() end
	local sc = model:FindFirstChild("Animate"); if sc then sc:Destroy() end
	hrp.Anchored = true
	self.altura = hum.HipHeight + hrp.Size.Y / 2
	self.perna = math.max(hum.HipHeight, 1)
	self.chao = 0
	local cf = hrp.CFrame
	self.pos = V3(cf.Position.X, 0, cf.Position.Z)
	local lv = cf.LookVector
	self.yaw = math.atan2(-lv.X, -lv.Z); self.yawAlvo = self.yaw; self.yawVel = 0
	self.vel, self.acel, self.fase, self.wLoc = 0, 0, math.random(), 0
	self.k, self.ag, self.kAlvo, self.agAlvo = 0, 0, 0, 0
	self.semente = semente or math.random() * 1000
	self.t = math.random() * 10
	self.acoes, self.posturas = {}, {}
	self.mola = {}
	for _, j in ipairs(JUNTAS) do self.mola[j] = {a = ZERO, v = ZERO} end
	self.olN, self.olT, self.olP = {a = 0, v = 0}, {a = 0, v = 0}, {a = 0, v = 0}
	self.rootPos = ZERO
	table.insert(ATORES, self)
	return self
end

function Anim:cabeca()
	if self.cab then return self.cab.Position end
	return self.pos + V3(0, self.altura * 2, 0)
end
function Anim:colocar(pos, yaw)
	self.pos = V3(pos.X, 0, pos.Z); self.vel = 0; self.rota = nil
	if yaw then self.yaw = yaw; self.yawAlvo = yaw; self.yawVel = 0 end
end
function Anim:yawPara(alvo)
	local d = alvo - self.pos
	return math.atan2(-d.X, -d.Z)
end
-- gira o corpo pra um ponto (ou outro ator). espera=true segura o script ate terminar
function Anim:virarPara(alvo, espera)
	if type(alvo) == "table" and alvo.pos then alvo = alvo.pos end
	self.yawAlvo = self:yawPara(alvo)
	if espera then
		local t0 = os.clock()
		while math.abs(angulo(self.yawAlvo - self.yaw)) > 0.08 and os.clock() - t0 < 1.5 do task.wait() end
	end
end
-- anda/corre por uma lista de pontos. modo: "andar", "correr" ou "fininho". Segura o script ate chegar.
function Anim:irPara(pontos, modo, naoEspera)
	local cfg = MODOS[modo or "andar"]
	self.cfg = cfg; self.kAlvo = cfg.k; self.agAlvo = cfg.ag
	self.rota = pontos; self.rotaI = 1
	if naoEspera then return end
	while self.rota == pontos do task.wait() end
end
-- olhar: Vector3, outro ator, funcao que devolve Vector3, ou nil pra parar de olhar
function Anim:olhar(alvo) self.olharAlvo = alvo end
function Anim:postura(nome, ligar)
	local ps = self.posturas[nome]
	if not ps then ps = {pose = POSTURAS[nome], w = 0, alvo = 0}; self.posturas[nome] = ps end
	ps.alvo = ligar and 1 or 0
end
-- toca uma acao. opts: async (nao espera), eventos {nome = funcao}, segurar (fica no ultimo quadro ate pararAcao)
function Anim:acao(nome, opts)
	opts = opts or {}
	local c = CLIPS[nome]
	if not c then warn("acao nao existe: " .. tostring(nome)); return end
	for _, a in ipairs(self.acoes) do if a.clip.mask and a.nome ~= nome then
		-- se outra acao usa as mesmas juntas, ela sai suave
		for j in pairs(c.mask) do if a.clip.mask[j] then a.parando = true; break end end
	end end
	local entrada = {nome = nome, clip = c, t = 0, feitos = {}, cb = opts.eventos, segurar = opts.segurar, wStop = 1}
	table.insert(self.acoes, entrada)
	if not opts.async then while not entrada.pronto do task.wait() end end
	return entrada
end
function Anim:pararAcao(nome)
	for _, a in ipairs(self.acoes) do if a.nome == nome then a.parando = true end end
end
-- ================= expressoes do rosto =================
-- Cabeca dinamica (FaceControls): mexe os musculos do rosto.
-- Cabeca classica: esconde o decal "face" e desenha o rosto por cima com SurfaceGui (sem imagem nenhuma).
local FC = {
	normal = {},
	feliz = {LeftLipCornerPuller = 0.9, RightLipCornerPuller = 0.9, LeftCheekRaiser = 0.6, RightCheekRaiser = 0.6, JawDrop = 0.12},
	susto = {JawDrop = 0.75, LeftEyeUpperLidRaiser = 1, RightEyeUpperLidRaiser = 1, LeftInnerBrowRaiser = 0.9, RightInnerBrowRaiser = 0.9, LeftOuterBrowRaiser = 0.9, RightOuterBrowRaiser = 0.9, Funneler = 0.3},
	raiva = {LeftBrowLowerer = 1, RightBrowLowerer = 1, Corrugator = 0.8, LeftNoseWrinkler = 0.5, RightNoseWrinkler = 0.5, LipPresser = 0.5, LeftLipCornerDown = 0.4, RightLipCornerDown = 0.4},
	medo = {LeftInnerBrowRaiser = 1, RightInnerBrowRaiser = 1, Corrugator = 0.5, LeftLipStretcher = 0.7, RightLipStretcher = 0.7, JawDrop = 0.3, LeftEyeUpperLidRaiser = 0.7, RightEyeUpperLidRaiser = 0.7},
	triste = {LeftInnerBrowRaiser = 0.9, RightInnerBrowRaiser = 0.9, LeftLipCornerDown = 0.8, RightLipCornerDown = 0.8, Corrugator = 0.4, EyesLookDown = 0.4},
	malandro = {LeftLipCornerPuller = 1, RightLipCornerPuller = 0.2, LeftCheekRaiser = 0.4, RightBrowLowerer = 0.5, LeftOuterBrowRaiser = 0.5, RightEyeClosed = 0.3},
	gritando = {JawDrop = 1, LeftUpperLipRaiser = 0.6, RightUpperLipRaiser = 0.6, LeftBrowLowerer = 0.7, RightBrowLowerer = 0.7, LeftLipStretcher = 0.5, RightLipStretcher = 0.5},
	dormindo = {LeftEyeClosed = 1, RightEyeClosed = 1},
}
-- rosto desenhado (cabeca classica): olhos, sobrancelhas e boca por tipo
local DESENHO = {
	normal = nil,
	feliz = {olho = "ponto", sob = nil, boca = "sorriso"},
	susto = {olho = "arregalado", sob = "alta", boca = "aberta"},
	raiva = {olho = "ponto", sob = "brava", boca = "triste"},
	medo = {olho = "arregalado", sob = "preocupada", boca = "tremida"},
	triste = {olho = "ponto", sob = "preocupada", boca = "triste"},
	malandro = {olho = "meio", sob = "uma", boca = "canto"},
	gritando = {olho = "fechado", sob = "brava", boca = "grito"},
	dormindo = {olho = "fechado", sob = nil, boca = "reta"},
}
local PRETO = Color3.fromRGB(20, 20, 20)
local function disco(pai, cx, cy, w, h, cor)
	local f = Instance.new("Frame"); f.AnchorPoint = Vector2.new(0.5, 0.5); f.Position = UDim2.fromScale(cx, cy); f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = cor or PRETO; f.BorderSizePixel = 0
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = f
	f.Parent = pai; return f
end
local function barra(pai, cx, cy, w, h, rot)
	local f = Instance.new("Frame"); f.AnchorPoint = Vector2.new(0.5, 0.5); f.Position = UDim2.fromScale(cx, cy); f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = PRETO; f.BorderSizePixel = 0; f.Rotation = rot or 0
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = f
	f.Parent = pai; return f
end
-- arco: so a metade de baixo (sorriso) ou de cima (triste) de um circulo com contorno
local function arco(pai, cx, cy, w, h, baixo, rot)
	local caixa = Instance.new("Frame"); caixa.AnchorPoint = Vector2.new(0.5, 0.5); caixa.Position = UDim2.fromScale(cx, cy)
	caixa.Size = UDim2.fromScale(w, h); caixa.BackgroundTransparency = 1; caixa.ClipsDescendants = true; caixa.Rotation = rot or 0; caixa.Parent = pai
	local c = Instance.new("Frame"); c.Size = UDim2.fromScale(1, 2); c.Position = UDim2.fromScale(0, baixo and -1 or 0)
	c.BackgroundTransparency = 1
	local uc = Instance.new("UICorner"); uc.CornerRadius = UDim.new(0.5, 0); uc.Parent = c
	local st = Instance.new("UIStroke"); st.Thickness = 9; st.Color = PRETO; st.Parent = c
	c.Parent = caixa
	return caixa
end
local function desenha(raiz, d)
	for _, ch in ipairs(raiz:GetChildren()) do ch:Destroy() end
	-- olhos
	for _, lado in ipairs({-1, 1}) do
		local x = 0.5 + lado * 0.17
		if d.olho == "ponto" then disco(raiz, x, 0.42, 0.11, 0.17)
		elseif d.olho == "arregalado" then
			disco(raiz, x, 0.41, 0.2, 0.26, Color3.fromRGB(255, 255, 255))
			local b = disco(raiz, x, 0.41, 0.2, 0.26, PRETO); b.BackgroundTransparency = 1
			local st = Instance.new("UIStroke"); st.Thickness = 6; st.Color = PRETO; st.Parent = b
			disco(raiz, x, 0.42, 0.07, 0.09)
		elseif d.olho == "meio" then
			if lado < 0 then disco(raiz, x, 0.43, 0.11, 0.12) else barra(raiz, x, 0.44, 0.13, 0.04, 0) end
		elseif d.olho == "fechado" then
			arco(raiz, x, 0.42, 0.14, 0.07, d.boca ~= "grito")
		end
	end
	-- sobrancelhas
	for _, lado in ipairs({-1, 1}) do
		local x = 0.5 + lado * 0.17
		if d.sob == "brava" then barra(raiz, x, 0.25, 0.17, 0.045, lado * 22)
		elseif d.sob == "preocupada" then barra(raiz, x, 0.25, 0.17, 0.045, -lado * 20)
		elseif d.sob == "alta" then barra(raiz, x, 0.2, 0.16, 0.04, -lado * 8)
		elseif d.sob == "uma" and lado > 0 then barra(raiz, x, 0.24, 0.17, 0.045, 14) end
	end
	-- boca
	if d.boca == "sorriso" then arco(raiz, 0.5, 0.7, 0.42, 0.18, true)
	elseif d.boca == "triste" then arco(raiz, 0.5, 0.78, 0.32, 0.12, false)
	elseif d.boca == "aberta" then disco(raiz, 0.5, 0.74, 0.16, 0.2)
	elseif d.boca == "grito" then
		disco(raiz, 0.5, 0.74, 0.32, 0.3)
		disco(raiz, 0.5, 0.82, 0.16, 0.08, Color3.fromRGB(230, 80, 90))
	elseif d.boca == "tremida" then
		for i = 0, 3 do barra(raiz, 0.38 + i * 0.08, 0.75 + ((i % 2 == 0) and -0.015 or 0.015), 0.09, 0.035, (i % 2 == 0) and 25 or -25) end
	elseif d.boca == "canto" then arco(raiz, 0.56, 0.7, 0.3, 0.13, true, -12)
	elseif d.boca == "reta" then barra(raiz, 0.5, 0.74, 0.2, 0.035, 0) end
end
-- ================= simbolos estilo anime (os desenhos do Sam) =================
-- Os simbolos NAO sao desenhados no jogo: ficam feios feitos por codigo. O kit so anota no Output o momento,
-- o personagem e o desenho (arquivo da pasta simbolos/ do projeto), e o desenho entra na edicao do video.
-- Ex.: [MARCA] 12.4s Sam irritado.png
-- Se um dia os desenhos forem enviados pro Roblox, ponha o id em IMAGEM_SIMBOLO (ex.: irritado = 1234567) que ele
-- aparece em cima da cabeca no jogo tambem.
local IMAGEM_SIMBOLO = {}
local SIMBOLO_DA_EXPRESSAO = {raiva = "irritado", susto = "exclamacao", gritando = "susto_tracos", medo = "gotas_suor",
	triste = "linhas_tristeza", feliz = "coracoes", dormindo = "zzz", malandro = nil}
Anim.SIMBOLO_DA_EXPRESSAO = SIMBOLO_DA_EXPRESSAO

-- relogio da cena: o Diretor chama Anim.claquete() no comeco (tela pisca branco). As marcas contam a partir dali.
local inicioCena = nil
function Anim.claquete()
	inicioCena = os.clock()
	print("[MARCA] 0.0s CLAQUETE (tela branca: alinhe o video aqui)")
end
function Anim.marca(quem, texto)
	if not inicioCena then return end
	print(string.format("[MARCA] %.1fs %s %s", os.clock() - inicioCena, quem, texto))
end

-- marca um simbolo pra edicao (so de quem tem .marcar = true, os principais da cena)
function Anim:simbolo(nome, dur)
	if self.guiSimbolo then self.guiSimbolo:Destroy(); self.guiSimbolo = nil end
	if not nome then return end
	if self.marcar then Anim.marca(self.nome or self.model.Name, nome .. ".png") end
	local id = IMAGEM_SIMBOLO[nome]
	local cab = self.cab
	if not (id and cab) then return end
	local bb = Instance.new("BillboardGui"); bb.Name = "Simbolo"; bb.Size = UDim2.fromScale(2.2, 2.2); bb.StudsOffset = Vector3.new(1.1, 2.2, 0)
	bb.Adornee = cab; bb.LightInfluence = 0; bb.Parent = cab
	local img = Instance.new("ImageLabel"); img.Size = UDim2.fromScale(1, 1); img.BackgroundTransparency = 1
	img.Image = "rbxassetid://" .. tostring(id); img.Parent = bb
	self.guiSimbolo = bb
	local t0 = os.clock()
	task.spawn(function()
		while bb.Parent do
			local t = os.clock() - t0
			local e = math.min(1, t / 0.18)
			local pop = e < 1 and (0.4 + 0.8 * e) or (1 + 0.06 * math.sin(t * 9))
			bb.Size = UDim2.fromScale(2.2 * pop, 2.2 * pop)
			if dur and t > dur then bb:Destroy(); break end
			RunS.RenderStepped:Wait()
		end
	end)
end

-- cabeca que nao mostra rosto do Roblox (dinamica, furry, mascara): o atributo SemRosto no modelo tambem forca
function Anim:semRosto()
	if self.model:GetAttribute("SemRosto") then return true end
	local cab = self.cab
	if not cab then return true end
	if cab:FindFirstChildOfClass("FaceControls") then return true end
	local face = cab:FindFirstChild("face")
	return not (face and face:IsA("Decal"))
end

-- Folha de expressoes (16 rostos numa imagem 1024x1024, 4x4 celulas de 256): videos-roblox/shorts/unico-brasileiro/expressoes.
-- O Sam sobe a imagem uma vez e cola o id em ServerStorage > KitGitHub > ImagemExpressoes; a Cena copia pro
-- atributo "FolhaExpressoes" do ReplicatedStorage. Sem id, o rosto e desenhado por codigo (DESENHO).
local ORDEM_FOLHA = {"normal","feliz","sorrisao","rindo","susto","medo","raiva","triste",
	"chorando","gritando","malandro","sem_graca","duro","determinado","dormindo","apaixonado"}
local CELULA = {}
for i, n in ipairs(ORDEM_FOLHA) do CELULA[n] = i - 1 end
local RESERVA = {sorrisao = "feliz", rindo = "feliz", chorando = "triste", sem_graca = "medo", duro = "susto", determinado = "malandro", apaixonado = "feliz"}
local function folhaId()
	local id = game:GetService("ReplicatedStorage"):GetAttribute("FolhaExpressoes")
	if id and tostring(id) ~= "" and tostring(id) ~= "0" then
		id = tostring(id)
		if not id:find("rbxassetid://") then id = "rbxassetid://" .. id:gsub("%D", "") end
		return id
	end
	return nil
end
function Anim:expressao(nome)
	nome = nome or "normal"
	local folha = folhaId()
	if not folha and RESERVA[nome] then nome = RESERVA[nome] end
	self.expr = nome
	local cab = self.cab
	if not cab then return end
	if self:semRosto() then
		-- sem rosto pra desenhar: tenta os musculos (cabeca dinamica) e mostra o simbolo
		local fc = cab:FindFirstChildOfClass("FaceControls")
		if fc then self.fc = fc; self.fcAlvo = FC[nome] or {} end
		local sim = SIMBOLO_DA_EXPRESSAO[nome]
		if sim then self:simbolo(sim, 2.5) elseif nome == "normal" then self:simbolo(nil) end
		return
	end
	-- cabeca classica: o rosto desenhado aparece, e a marca vai pro Output tambem (pra por o simbolo na edicao)
	local sim = SIMBOLO_DA_EXPRESSAO[nome]
	if sim and self.marcar then Anim.marca(self.nome or self.model.Name, sim .. ".png") end
	-- cabeca classica
	local face = cab:FindFirstChild("face")
	if not self.faceOrig and face and face:IsA("Decal") then self.faceOrig = face.Transparency end
	if folha and CELULA[self.expr] and self.cab then
		if face and face:IsA("Decal") then face.Transparency = 1 end
		if not self.guiFolha then
			local sg = Instance.new("SurfaceGui"); sg.Name = "ExpressaoFolha"; sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize; sg.CanvasSize = Vector2.new(256, 256); sg.LightInfluence = 1
			sg.Adornee = cab; sg.Parent = cab
			local img = Instance.new("ImageLabel"); img.Name = "Rosto"; img.Size = UDim2.fromScale(1, 1); img.BackgroundTransparency = 1
			img.ImageRectSize = Vector2.new(256, 256); img.Parent = sg
			self.guiFolha = sg
		end
		local c = CELULA[self.expr]
		self.guiFolha.Rosto.Image = folha
		self.guiFolha.Rosto.ImageRectOffset = Vector2.new((c % 4) * 256, math.floor(c / 4) * 256)
		self.guiFolha.Enabled = true
		if self.guiExpr then self.guiExpr.Enabled = false end
		return
	end
	if self.guiFolha then self.guiFolha.Enabled = false end
	local d = DESENHO[nome]
	if not d then
		if face and face:IsA("Decal") then face.Transparency = self.faceOrig or 0 end
		if self.guiExpr then self.guiExpr.Enabled = false end
		return
	end
	if face and face:IsA("Decal") then face.Transparency = 1 end
	if not self.guiExpr then
		local sg = Instance.new("SurfaceGui"); sg.Name = "Expressao"; sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize; sg.CanvasSize = Vector2.new(200, 200); sg.LightInfluence = 1
		sg.Adornee = cab; sg.Parent = cab
		local raiz = Instance.new("Frame"); raiz.Name = "Rosto"; raiz.Size = UDim2.fromScale(1, 1); raiz.BackgroundTransparency = 1; raiz.Parent = sg
		self.guiExpr = sg
	end
	self.guiExpr.Enabled = true
	desenha(self.guiExpr.Rosto, d)
end

-- correr parado em cima de uma esteira (vel = velocidade da esteira, nil pra sair). alturaChao = altura da lona
function Anim:naEsteira(vel, alturaChao)
	self.esteiraVel = vel
	if alturaChao then self.chao = alturaChao end
	if vel then self.kAlvo = 1; self.agAlvo = 0 end
end
-- objeto (Model ancorado) preso na mao direita. offset em relacao a mao
-- base: nil = mao direita; "peito" = preso no tronco (fica em pe e firme, como quem abraca o ovo)
function Anim:segurar(obj, offset, base) self.segurando = obj and {obj = obj, off = offset or CFrame.new(), base = base} or nil end

local function molaEsc(st, alvo, w, z, dt)
	st.v = st.v + ((alvo - st.a) * w * w - st.v * 2 * z * w) * dt
	st.a = st.a + st.v * dt
end

function Anim:_posOlhar()
	local a = self.olharAlvo
	if a == nil then return nil end
	if typeof(a) == "Vector3" then return a end
	if type(a) == "function" then return a() end
	if type(a) == "table" and a.cabeca then return a:cabeca() end
	return nil
end

function Anim:passo(dt)
	self.t = self.t + dt
	if self.nJuntas < 15 then
		self.proxBusca = self.proxBusca - dt
		if self.proxBusca <= 0 then self:_achaJuntas(false) end
	end
	local velAntes = self.vel
	-- ===== movimento pela rota (acelera, freia antes de chegar, desacelera na curva) =====
	if self.rota then
		local cfg = self.cfg
		local alvo = self.rota[self.rotaI]; alvo = V3(alvo.X, 0, alvo.Z)
		local d = alvo - self.pos
		local dist = d.Magnitude
		if dist < 0.7 and self.rotaI < #self.rota then
			self.rotaI = self.rotaI + 1
			alvo = self.rota[self.rotaI]; alvo = V3(alvo.X, 0, alvo.Z)
			d = alvo - self.pos; dist = d.Magnitude
		end
		local resto = dist
		local ant = alvo
		for i = self.rotaI + 1, #self.rota do local q = V3(self.rota[i].X, 0, self.rota[i].Z); resto = resto + (q - ant).Magnitude; ant = q end
		local vAlvo = math.min(cfg.vel, math.sqrt(2 * cfg.freio * math.max(resto - 0.05, 0)))
		if dist > 0.05 then
			self.yawAlvo = math.atan2(-d.X, -d.Z)
			local dif = math.abs(angulo(self.yawAlvo - self.yaw))
			vAlvo = vAlvo * math.clamp(1 - (dif - 0.5) / 1.6, 0.15, 1)
		end
		if vAlvo > self.vel then self.vel = math.min(vAlvo, self.vel + cfg.acel * dt)
		else self.vel = math.max(vAlvo, self.vel - cfg.freio * 1.6 * dt) end
		if dist > 1e-3 then self.pos = self.pos + d.Unit * math.min(self.vel * dt, dist) end
		if self.rotaI == #self.rota and dist < 0.12 then self.rota = nil end
	else
		self.vel = math.max(0, self.vel - 30 * dt)
	end
	-- ===== giro do corpo =====
	local dif = angulo(self.yawAlvo - self.yaw)
	local wg = self.vel > 0.5 and 9 or 7.5
	self.yawVel = self.yawVel + (wg * wg * dif - 2 * 0.9 * wg * self.yawVel) * dt
	self.yaw = self.yaw + self.yawVel * dt
	-- ===== marcha =====
	local su = 1 - math.exp(-5 * dt)
	-- correr so vira corrida de verdade com velocidade (acelerando sai andando, freando volta a andar)
	local vMarcha = self.esteiraVel or self.vel -- na esteira as pernas andam sem o corpo sair do lugar
	local kVel = math.clamp((vMarcha - 4) / 9, 0, 1)
	self.k = self.k + (math.min(self.kAlvo, kVel) - self.k) * (1 - math.exp(-7 * dt))
	self.ag = self.ag + (self.agAlvo - self.ag) * su
	local ciclo = tamanhoCiclo(self.perna, self.k, self.ag)
	self.fase = (self.fase + vMarcha * dt / ciclo) % 1
	local giroPasso = 0
	if self.vel < 1 then giroPasso = math.clamp(math.abs(self.yawVel) / 4, 0, 0.45) end
	if giroPasso > 0.02 then self.fase = (self.fase + math.abs(self.yawVel) * dt * 0.22) % 1 end
	local wl = math.max(math.clamp(vMarcha / 2.2, 0, 1), giroPasso)
	self.wLoc = self.wLoc + (wl - self.wLoc) * (1 - math.exp(-10 * dt))
	local ac = (self.vel - velAntes) / math.max(dt, 1e-3)
	self.acel = self.acel + (ac - self.acel) * (1 - math.exp(-6 * dt))
	if self.vel < 0.05 and not self.rota and not self.esteiraVel then self.kAlvo = self.kAlvo * (1 - dt); self.agAlvo = self.agAlvo * (1 - 3 * dt) end

	-- ===== camadas =====
	local pose = pose_parado(self.t, self.semente)
	if self.wLoc > 0.001 then aplica(pose, pose_locomocao(self.fase, self.k, self.ag, self.perna), self.wLoc) end
	for _, ps in pairs(self.posturas) do
		ps.w = ps.w + (ps.alvo - ps.w) * (1 - math.exp(-7 * dt))
		aplica(pose, ps.pose, ps.w)
	end
	for i = #self.acoes, 1, -1 do
		local a = self.acoes[i]
		local c = a.clip
		a.t = a.t + dt
		local t = a.t
		local wIn = c.entra > 0 and math.clamp(t / c.entra, 0, 1) or 1
		local wOut = 1
		if not a.segurar then wOut = math.clamp(1 - (t - c.fim) / c.sai, 0, 1) end
		if a.parando then a.wStop = math.max(0, a.wStop - dt / 0.3) end
		local w = E.sine(wIn) * E.sine(wOut) * E.sine(a.wStop)
		aplica(pose, amostra(c, t), w, c.mask)
		for _, ev in ipairs(c.eventos) do
			if not a.feitos[ev.nome] and t >= ev.t then
				a.feitos[ev.nome] = true
				if a.cb and a.cb[ev.nome] then task.spawn(a.cb[ev.nome]) end
			end
		end
		if (not a.segurar and t >= c.fim + c.sai) or a.wStop <= 0 then table.remove(self.acoes, i); a.pronto = true end
		if a.segurar and t >= c.fim then a.pronto = true end
	end
	-- ===== olhar (olhos/cabeca primeiro, tronco depois) =====
	local yawRel, pitch = 0, 0
	local po = self:_posOlhar()
	if po then
		local d = po - self:cabeca()
		yawRel = math.clamp(angulo(math.atan2(-d.X, -d.Z) - self.yaw), -1.75, 1.75)
		pitch = math.clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -0.7, 0.6)
	end
	molaEsc(self.olN, math.deg(yawRel), 15, 0.8, dt)
	molaEsc(self.olT, math.deg(yawRel), 5.5, 0.9, dt)
	molaEsc(self.olP, math.deg(pitch), 13, 0.8, dt)
	local tronco = self.olT.a * 0.35
	pose.Waist = (pose.Waist or ZERO) + v(self.olP.a * 0.2, tronco, 0)
	pose.Neck = (pose.Neck or ZERO) + v(self.olP.a * 0.75, math.clamp(self.olN.a - tronco, -75, 75), 0)
	-- ===== bem rapido (turbo): corpo mais deitado pra frente =====
	if self.vel > 22 then pose.Root = (pose.Root or ZERO) + v(-math.clamp((self.vel - 22) * 0.6, 0, 7), 0, 0) end
	-- ===== inclinacoes: acelerar/frear (frente/tras) e curva (pro lado de dentro) =====
	pose.Root = (pose.Root or ZERO) + v(math.clamp(-self.acel * 0.9, -12, 12), 0, math.clamp(self.yawVel * self.vel * 0.35, -12, 12))

	-- ===== molas -> juntas =====
	local n = math.max(1, math.ceil(dt / (1 / 120)))
	local h = dt / n
	for _, j in ipairs(JUNTAS) do
		local st, pm = self.mola[j], MOLA[j]
		local alvo = pose[j] or ZERO
		for _ = 1, n do
			local acc = (alvo - st.a) * (pm[1] * pm[1]) - st.v * (2 * pm[2] * pm[1])
			st.v = st.v + acc * h
			st.a = st.a + st.v * h
		end
	end
	self.rootPos = self.rootPos:Lerp(pose.RootPos or ZERO, 1 - math.exp(-30 * dt))
	for _, j in ipairs(JUNTAS) do
		local m = self.motores[j]
		if m then
			local a = self.mola[j].a
			local cf = CFrame.fromEulerAnglesYXZ(rad(a.X), rad(a.Y), rad(a.Z))
			if j == "Root" then cf = CFrame.new(self.rootPos) * cf end
			m.C0 = self.c0[j] * cf
			m.Transform = CFrame.identity
		end
	end
	self.hrp.CFrame = CFrame.new(self.pos.X, self.chao + self.altura, self.pos.Z) * CFrame.Angles(0, self.yaw, 0)
	-- rosto (cabeca dinamica): cada musculo vai suave pro valor da expressao
	if self.fc and self.fcAlvo then
		local k = 1 - math.exp(-14 * dt)
		self.fcAtual = self.fcAtual or {}
		local todos = {}
		for nomeM in pairs(self.fcAtual) do todos[nomeM] = true end
		for nomeM in pairs(self.fcAlvo) do todos[nomeM] = true end
		for nomeM in pairs(todos) do
			local atual = self.fcAtual[nomeM] or 0
			local novo = atual + ((self.fcAlvo[nomeM] or 0) - atual) * k
			if math.abs(novo) < 0.001 and not self.fcAlvo[nomeM] then self.fcAtual[nomeM] = nil; novo = 0 else self.fcAtual[nomeM] = novo end
			pcall(function() self.fc[nomeM] = novo end)
		end
	end
end

-- ===== ninguem dentro de ninguem =====
-- REGRA: dois personagens nunca ficam um dentro do outro. Antes de cada quadro, quem esta perto demais e
-- empurrado pro lado (quem esta na esteira nao sai do lugar; quem tem semColisao, ex.: voando, e ignorado).
-- Anim.limite (opcional, o Diretor define): funcao que segura a posicao dentro do mapa (sem atravessar parede).
Anim.DIST_MIN = 3.1
separar = function()
	local n = #ATORES
	for i = 1, n do
		local a = ATORES[i]
		if not a.semColisao then
			for j = i + 1, n do
				local b = ATORES[j]
				if not b.semColisao then
					local d = b.pos - a.pos
					local m = d.Magnitude
					if m < Anim.DIST_MIN then
						local dir = m > 1e-3 and d / m or Vector3.new(1, 0, 0)
						local fa = a.esteiraVel and 0 or 1
						local fb = b.esteiraVel and 0 or 1
						local soma = fa + fb
						if soma > 0 then
							local falta = Anim.DIST_MIN - m
							a.pos = a.pos - dir * falta * fa / soma
							b.pos = b.pos + dir * falta * fb / soma
						end
					end
				end
			end
			if Anim.limite and not a.esteiraVel then a.pos = Anim.limite(a.pos) end
		end
	end
end

-- ===== loop global =====
local ligado = false
function Anim.ligar()
	if ligado then return end
	ligado = true
	local quadros = 0
	task.delay(3, function()
		local nomes = {}
		for _, a in ipairs(ATORES) do table.insert(nomes, a.model.Name .. "(" .. a.nJuntas .. ")") end
		print("[ANIM] " .. quadros .. " quadros animados em 3 s, " .. #ATORES .. " atores: " .. table.concat(nomes, ", "))
	end)
	RunS.Stepped:Connect(function(_, dt)
		dt = math.min(dt, 1 / 20)
		quadros = quadros + 1
		separar()
		for i = #ATORES, 1, -1 do
			local a = ATORES[i]
			if a.model.Parent then
				local ok, err = pcall(a.passo, a, dt)
				if not ok then warn("[Anim] " .. a.model.Name .. ": " .. tostring(err)); table.remove(ATORES, i) end
			else table.remove(ATORES, i) end
		end
	end)
	-- objetos na mao: depois da fisica, antes da camera (sem atraso de 1 quadro)
	RunS:BindToRenderStep("AnimSegurar", Enum.RenderPriority.Camera.Value - 1, function()
		for _, a in ipairs(ATORES) do
			local s = a.segurando
			if s and s.obj.Parent then
				local ref = (s.base == "peito") and (a.model:FindFirstChild("UpperTorso") or a.model:FindFirstChild("Torso")) or a.maoD
				if ref then s.obj:PivotTo(ref.CFrame * s.off) end
			end
		end
	end)
end

Anim.CLIPS = CLIPS
Anim.angulo = angulo
return Anim
