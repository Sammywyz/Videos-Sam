# Junta kit.json e todos os scripts num arquivo so (pacote.json) e escreve a versao em versao.txt.
# O plugin CarregadorGitHub le versao.txt a cada 2 min e so baixa o pacote quando a versao muda.
# RODE ANTES DE CADA COMMIT: python3 studio/empacotar.py
import hashlib, json, os
AQUI = os.path.dirname(os.path.abspath(__file__))
kit = json.load(open(os.path.join(AQUI, 'kit.json'), encoding='utf-8'))
arquivos = {}
for s in kit['scripts']:
    arquivos[s['arquivo']] = open(os.path.join(AQUI, s['arquivo']), encoding='utf-8').read()
corpo = json.dumps({'kit': kit, 'arquivos': arquivos}, ensure_ascii=False, sort_keys=True)
versao = hashlib.sha1(corpo.encode('utf-8')).hexdigest()[:10]
pacote = {'versao': versao, 'kit': kit, 'arquivos': arquivos}
open(os.path.join(AQUI, 'pacote.json'), 'w', encoding='utf-8').write(json.dumps(pacote, ensure_ascii=False))
open(os.path.join(AQUI, 'versao.txt'), 'w', encoding='utf-8').write(versao + '\n')
print('pacote', versao, len(arquivos), 'arquivos')
