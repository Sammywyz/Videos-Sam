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
