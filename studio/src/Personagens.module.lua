-- Personagens feitos de avatares reais (UserIds que o Sam mandou).
-- O plugin CarregadorGitHub CONGELA o visual de cada um em ServerStorage > KitGitHub > Visuais (uma vez so):
-- se o jogador trocar de skin depois, o personagem continua igual. Pra atualizar um visual, apague o item dele la.
-- Campos: nome, userId, papel ("principal" ou "figurante"), x, z, giro, comp (comportamento) e extra.
local V = Vector3.new
return {
	{nome = "Sam", userId = 43339727, papel = "principal"},

	-- 12 primeiros
	{nome = "Dudu_Veloz", userId = 1853451658, x = -40, z = 62, giro = 180, comp = "parado"},
	{nome = "Mel_Docinho", userId = 5149568745, x = 2, z = 60, comp = "conversa", extra = {Par = "Rafa_Gamer2011"}},
	{nome = "Rafa_Gamer2011", userId = 829316947, x = 6, z = 63, comp = "conversa", extra = {Par = "Mel_Docinho"}},
	{nome = "Leo_Sombra", userId = 5137961187, x = 40, z = 58, comp = "anda", extra = {AndaA = V(40, 0, 58), AndaB = V(40, 0, 74)}},
	{nome = "Juju_Corre", userId = 8418129931, x = -34, z = 38, comp = "esteira", extra = {Esteira = 1}},
	{nome = "Pedrinho_XP", userId = 7508937557, x = 82, z = 26, comp = "conversa", extra = {Par = "Kaka_Pro"}},
	{nome = "Kaka_Pro", userId = 7001323522, x = 78, z = 20, comp = "conversa", extra = {Par = "Pedrinho_XP"}},
	{nome = "Bruninho_Zz", userId = 198877301, x = 14, z = 20, comp = "anda", extra = {AndaA = V(14, 0, 20), AndaB = V(56, 0, 18)}},
	{nome = "Lulu_Estrela", userId = 4298544725, x = -14, z = 30, comp = "conversa", extra = {Par = "Caio_Turbinho"}},
	{nome = "Caio_Turbinho", userId = 4206090223, x = -10, z = 26, comp = "conversa", extra = {Par = "Lulu_Estrela"}},
	{nome = "Nina_Comprinhas", userId = 4780643133, x = -57, z = 12.5, comp = "parado"}, -- comprando na barraca
	{nome = "Ryan_Flash", userId = 2053307330, x = 22, z = -930, comp = "carrega", extra = {Rota = "fundo"}}, -- rouba ovo no fundo e leva pro plot

	-- 7 novos (21/12)
	{nome = "Manu_Gelada", userId = 560771646, x = 33, z = -520, giro = 200, comp = "parado"},   -- no bioma Neve, ao fundo da cena
	{nome = "Zeca_Noob", userId = 351925462, x = -12, z = -30, comp = "anda", extra = {AndaA = V(-12, 0, -30), AndaB = V(-12, 0, -100)}},
	{nome = "Vini_Ninja", userId = 3948424368, x = -33, z = -505, giro = 140, comp = "parado"},  -- no bioma Neve, do outro lado
	{nome = "Lara_Arcoiris", userId = 1305096176, x = 59, z = 46, comp = "conversa", extra = {Par = "Tito_Bigode"}},
	{nome = "Tito_Bigode", userId = 1250512691, x = 63, z = 49, comp = "conversa", extra = {Par = "Lara_Arcoiris"}},
	{nome = "Yasmin_XD", userId = 3084947812, x = 80, z = 64, giro = 200, comp = "parado"},     -- no plot, olhando os filhotes
	{nome = "Guto_Relampago", userId = 1443933824, x = -20, z = -140, comp = "anda", extra = {AndaA = V(-20, 0, -140), AndaB = V(-20, 0, -220)}},

	-- TOP runners: jogadores reais em cosplay de Uma Musume (21/12), as mais rapidas do servidor. So de fundo.
	{nome = "Agnes_Turbo", userId = 10610475104, x = 18, z = -6, giro = 180, comp = "topRunner", extra = {Atraso = 0}},        -- cosplay da Agnes Tachyon
	{nome = "Uma_Relampago", userId = 4093014477, x = 20, z = -2, giro = 180, comp = "topRunner", extra = {Atraso = 0.6}},
	{nome = "Pista_Dourada", userId = 3443636545, x = 26, z = -420, giro = 0, comp = "topRunner", extra = {Atraso = 3, Volta = true}},
}
