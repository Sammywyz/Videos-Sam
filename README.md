# Videos-Sam

Guardar tudo dos meus video aqui!

## studio/ (kit de cutscene do Roblox Studio)

Uma place fixa que se atualiza sozinha. Nada de baixar place nova a cada ajuste.

- `studio/src/` os scripts do kit (mapa, atores, animações por código).
- `studio/kit.json` diz onde cada script vai na place e qual modo roda: `teste`, `cena` ou `tour`.
- `studio/plugin/CarregadorGitHub.lua` o plugin que puxa o código mais novo daqui e escreve na place.
- `studio/build_place.py` monta a place `KitStudio.rbxlx` e o plugin `.rbxmx`.
- `studio/empacotar.py` junta tudo em `pacote.json` e escreve `versao.txt`. Rode antes de cada commit: o plugin só lê esses dois.
- `studio/REGRAS_DE_CENA.md` regras de direção e a lógica do jogo usada nas cenas.

### Como usar (Sam)

1. Abra a `KitStudio.rbxlx` uma vez e salve como `.rbxl` no PC.
2. Instale o plugin uma vez: no Explorer, `ServerStorage > KitGitHub > CarregadorGitHub`, clique direito > **Save as Local Plugin**.
3. Daí em diante: abra a place e dê Play. O plugin confere o GitHub ao abrir, a cada 2 minutos e no botão **Atualizar kit** (aba Plugins).
4. Para trocar o modo só nesta place: `ServerStorage > KitGitHub > Modo` = `teste`, `cena` ou `tour` (vazio = o do `kit.json`).

O plugin só mexe em places que têm a pasta `ServerStorage > KitGitHub`.

## Vídeo da vez: "Nessa cidade, todo mundo era gringo. Menos ele!" (26/12)

- `studio/src/brasileiro/` cidade (café, restaurante, praça com palco, praia com mar), praia do Brasil e a cutscene inteira (~100 s).
  O `kit.json` aponta a Cena e o Diretor pra essa pasta. O vídeo anterior (Steal an Egg) continua em `studio/src/Cena.server.lua` e `studio/src/Diretor.client.lua`.
- Personagens principais com roupas, cabelos e acessórios reais do catálogo e cabeça clássica.
- `studio/expressoes/folha_expressoes.png`: as 16 expressões numa imagem só. Suba no Roblox uma vez (Asset Manager > Import) e mande o ID: o rosto passa a usar a folha. Sem ID, o kit desenha o rosto por código.
- `audio/unico-brasileiro/GERAR_NARRADOR.bat`: gera o narrador com a voz grátis Antonio (instala o pacote edge-tts na primeira vez) e cria `narrador_antonio.zip`.
- Modo `tour` passeia pela cidade pra conferir o mapa.
