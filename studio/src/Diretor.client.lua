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
	local cf = CFrame.lookAt(alvo + off, alvo + (s.mira or V3(0, -0.3, 0)))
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
local function ambiente(a)
	local m = a.model
	local tipo = m:GetAttribute("Comportamento") or "parado"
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

-- ================= roteiro =================
local sam, mae = atores.Sam, atores.Mae
local ovoM = workspace:WaitForChild("Mapa"):WaitForChild("OvoDourado")

local function roteiro()
	if not (sam and mae) then warn("[DIRETOR] Sam ou Mae nao carregou"); return end
	sam:colocar(V3(-34, 0, 38), sam:yawPara(V3(-50, 0, 27)))
	mae:colocar(V3(-5, 0, 46), mae:yawPara(V3(-30, 0, 32)))
	local cabSam = function() return sam:cabeca() end
	local cabMae = function() return mae:cabeca() end
	task.wait(0.8)

	legenda("Parado (respirando)")
	corte({alvo = cabSam, rel = sam, de = V3(2.5, 0.6, -8.5), para = V3(2, 0.4, -6.5), dur = 2.6, f0 = 45, f1 = 42})
	task.wait(2.6)

	legenda("Olhando pros lados")
	corte({alvo = cabSam, rel = sam, de = V3(-1.4, 0.3, -4.6), para = V3(-1.1, 0.2, -4), dur = 2.6, f0 = 42, f1 = 40})
	sam:acao("olharLados")

	legenda("Andando")
	corte({alvo = cabSam, rel = sam, de = V3(8, 1.2, -4), dur = 1, f0 = 50, suave = 0.15})
	sam:irPara({V3(-50, 0, 27), V3(-62, 0, 22.4)}, "andar")

	legenda("Na ponta do pe")
	corte({alvo = cabSam, rel = sam, de = V3(3.5, -0.6, -7), para = V3(2.6, -0.5, -5.5), dur = 4, f0 = 48, f1 = 44, suave = 0.2})
	sam:irPara({V3(-70, 0, 22), V3(-84, 0, 22)}, "fininho")

	legenda("Pegando o ovo")
	corte({alvo = function() return sam:cabeca() - V3(0, 1, 0) end, rel = sam, de = V3(-3.6, 0.3, -3.8), para = V3(-2.9, 0.1, -3.1), dur = 1.6, f0 = 45, f1 = 40, suave = 0.3})
	sam:acao("pegar", {eventos = {pega = function() sam:segurar(ovoM, OVO_NA_MAO); sam:postura("segurarOvo", true) end}})

	legenda("Comemorando")
	corte({alvo = function() return sam:cabeca() + V3(0, 0.8, 0) end, rel = sam, de = V3(1.8, -1.7, -5.5), para = V3(1.5, -1.5, -4.6), dur = 1.8, f0 = 50, f1 = 46})
	sam:acao("comemorar")

	legenda("Correndo e freando")
	corte({alvo = cabMae, rel = mae, de = V3(2.5, 0.8, -11), dur = 1, f0 = 50, suave = 0.18})
	mae:irPara({V3(-30, 0, 32), V3(-58, 0, 24), V3(-62.5, 0, 22.3)}, "correr")

	legenda("Apontando (brava)")
	mae:olhar(sam); mae:virarPara(sam)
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

	legenda("Fugindo com o ovo")
	sam:olhar(nil)
	local meio = function() return (sam:cabeca() + mae:cabeca()) / 2 end
	corte({alvo = meio, rel = sam, de = V3(4, 3.5, -16), dur = 1, f0 = 52, suave = 0.12})
	task.spawn(function()
		task.wait(0.45); mae:olhar(nil)
		mae:irPara({V3(-56, 0, 19), V3(-30, 0, 15), V3(0, 0, 0), V3(0, 0, -110)}, "correr")
	end)
	sam:irPara({V3(-65, 0, 18.2), V3(-52, 0, 18), V3(-30, 0, 15), V3(0, 0, 0), V3(0, 0, -120)}, "correr")
	legenda(MODO == "teste" and "Fim do teste" or "")
	print("[CENA] fim")
end

local function tour()
	cam.FieldOfView = 60
	-- 1) visao alta do retangulo dos plots
	voo({{V3(0, 120, 170), V3(0, 0, 40)}, {V3(-60, 70, 120), V3(-40, 0, 40)}}, 5)
	-- 2) rasante pelos plots, pela barraca Sell Eggs e pela entrada do corredor
	voo({{V3(-90, 10, 45), V3(-82, 2, 22)}, {V3(-30, 9, 30), V3(-46, 4, 7)}, {V3(60, 10, 45), V3(82, 2, 22)}}, 4)
	-- 3) entrando no corredor dos biomas
	voo({{V3(0, 30, 60), V3(0, 0, -40)}, {V3(0, 14, 0), V3(0, 2, -60)}}, 4)
	-- 4) passeio pelo corredor inteiro (Floresta ate Cosmico)
	voo({{V3(0, 14, 0), V3(0, 2, -60)}, {V3(0, 14, -540), V3(0, 2, -576)}}, 14)
	-- 5) volta subindo pra ver o mapa todo
	voo({{V3(0, 14, -540), V3(0, 2, -576)}, {V3(120, 220, 60), V3(0, 0, -200)}}, 5)
	print("[CENA] fim")
end

if MODO == "tour" then
	if sam then task.spawn(ambiente, sam) end
	if mae then task.spawn(ambiente, mae) end
	tour()
else
	roteiro()
end
