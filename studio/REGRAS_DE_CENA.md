# Regras de cena (do Sam)

- A cena tem que fazer sentido. Quem foge corre pra LONGE de quem persegue, e quem persegue vem ATRÁS. Toda ação tem um motivo visível (anda na ponta do pé porque tem bicho dormindo, para porque viu alguém etc.).
- Bicho ou monstro que aparece de verdade na cena ganha modelo detalhado e bonito. Os de fundo podem ser de bloco.
- O corredor dos biomas tem que ser (ou parecer) enorme: lente aberta, câmera baixa, neblina no fundo.

## Lógica do Steal an Egg (como o Sam entende)

- O jogador sobe a velocidade na esteira e fica super rápido. As criaturas também são rápidas (21/12): quando um bicho persegue, corre no mesmo nível, com efeito de velocidade.
- Rouba os ovos das criaturas nos biomas do corredor e leva pro plot dele.
- No meio do caminho, outros jogadores podem roubar dele.
- Do plot, só se pega pagando Robux (ninguém rouba de plot na cena).
- Os ovos chocam e viram filhotes que geram dinheiro até ficarem adultos.

## Estilo das criaturas (referências do Sam, 21/12)
- Blocos low-poly com quadradinhos (studs) em relevo, olhos que brilham (Neon).
- Galinha branca de blocos (crista vermelha, bico laranja, olhos pretos quadrados), touro preto com chifres de fogo e argola dourada, golem cubo de pedra com rachaduras que brilham e cristais no topo, homem-crocodilo em pé (barriga bege, olho vermelho, garras roxas).
- Ovo secreto: roxo escuro, grande, com espinhos pretos, olhos roxos brilhando e rachaduras.

## Expressões
- Cabeça clássica: rosto desenhado por cima (feliz, susto, raiva, medo, triste, malandro, gritando, dormindo).
- Cabeça especial (dinâmica, furry, máscara): emoção pelo corpo.
- Símbolos (irritado, gota, "!", corações, zzz...): NUNCA desenhados por código no jogo (ficam feios). São os desenhos do Sam, colocados na edição.
  O kit pisca a tela branca no começo da cena (claquete) e anota no Output `[MARCA] 12.4s Sam irritado.png` pros principais.
  Expressão → desenho: raiva=irritado, susto=exclamacao, gritando=susto_tracos, medo=gotas_suor, triste=linhas_tristeza, feliz=coracoes, dormindo=zzz.
- Ovo carregado: em pé, abraçado na altura da barriga (não no peito/rosto).

## Cosplay de Uma Musume (pedido do Sam, 21/12)
- Garotas cavalo (Mambo, Agnes Tachyon, Special Week, Gold Ship...) são as TOP runners, as mais rápidas do servidor.
- Só de fundo, nunca protagonista. Correm mais rápido que todo mundo (modo "top", 50 studs/s) com rastro dourado e poeira forte.
- Visual: avatares de jogadores reais em cosplay (Personagens: Agnes_Turbo, Uma_Relampago, Pista_Dourada), visual congelado. Nada sugestivo.
- Num vídeo sobre elas, elas podem virar o assunto, mas continuam sendo cosplayers (jogadoras), nunca a personagem original.

## Regras de toda cena (pedido do Sam, 21/12, valem daqui pra frente)
- Ninguém dentro de ninguém: o Anim empurra quem chega a menos de 3 studs (Anim.DIST_MIN). Ninguém atravessa parede,
  cerca, esteira, placa ou barraca: as rotas passam pelos vãos e o Anim.limite segura todo mundo dentro do mapa.
- Câmera sempre enquadrando quem age; nada fora de cena, nada cortado, câmera nunca dentro de objeto nem no caminho de quem corre.
- Toda ação com motivo visível. Quem foge corre na frente de quem persegue; o perseguidor nunca encosta (fica uns 15 studs atrás).
- Nada parado ou chato: algo acontece a cada 1,5 a 2 s.
- Nenhum texto de teste na tela no vídeo (legendas de teste só no modo "dragao").
- Começo: tela preta "COMEÇAR" e depois flash branco (o 0.0s das marcas). Fim: tela preta "ACABOU". Corta fora o que vem antes e depois.
- Regra grande, narração e legendas entram na edição, não no jogo. As marcas do Output ([MARCA]) dizem o tempo de cada coisa.
- Final em loop: o último plano é igual ao primeiro.

## Vídeo 1: "Nesse servidor, é PROIBIDO parar de correr" (modo padrão do kit)
1. Sam correndo na esteira, de frente (gancho; regra entra na edição). 1b. Por cima do ombro, o painel SPEED subindo.
2. Plano geral: todo mundo correndo; as TOP runners cruzam o retângulo.
3. O Zeca para pra descansar e é lançado pro céu.
4. Sam pula da esteira e corre pro corredor.
5. Corredor: as TOP runners vêm de trás e passam o Sam.
6. Neve: o Sam pega o ovo dourado correndo, na cara do guardião dormindo.
7. O guardião acorda; o Sam leva susto e pega o turbo.
8. Fuga: Sam na frente, guardião atrás; uma TOP runner passa os dois. O guardião não sai do corredor.
9. Plot do Sam: solta o ovo correndo, e o ovo do like cai do céu (o botão de like vira o ovo na edição).
10. Sam de volta na esteira, mesmo plano do começo (loop). ACABOU.
Modos: "tour" passeia pelo mapa, "dragao" é a cena antiga de teste; qualquer outro valor roda o vídeo.
