# Monta a place fixa (KitStudio.rbxlx) e o plugin (CarregadorGitHub.rbxmx) a partir desta pasta.
# Uso: python3 build_place.py <pasta_de_saida>
# A place ja vem com os scripts atuais; depois disso o plugin puxa as versoes novas do GitHub sozinho.
import json, os, sys, zipfile, xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, 'saida')
os.makedirs(SAIDA, exist_ok=True)
kit = json.load(open(os.path.join(AQUI, 'kit.json'), encoding='utf-8'))
ref = [0]

def novo_ref():
    ref[0] += 1
    return 'RBX%d' % ref[0]

def ler(c):
    return open(os.path.join(AQUI, c), encoding='utf-8').read()

def cdata(s):
    assert ']]>' not in s
    return '<![CDATA[' + s + ']]>'

def item(classe, props, filhos=()):
    p = ''.join(props)
    return '<Item class="%s" referent="%s"><Properties>%s</Properties>%s</Item>' % (classe, novo_ref(), p, ''.join(filhos))

def nome(n): return '<string name="Name">%s</string>' % escape(n)
def fonte(s): return '<ProtectedString name="Source">%s</ProtectedString>' % cdata(s)
def sval(n, v): return item('StringValue', [nome(n), '<string name="Value">%s</string>' % escape(v)])

plugin_src = ler('plugin/CarregadorGitHub.lua')

# scripts do kit, ja no modo padrao
por_lugar = {}
for s in kit['scripts']:
    txt = ler(s['arquivo'])
    for de, para in (s.get('trocar') or {}).items():
        txt = txt.replace(de, kit['modo'] if para == '$modo' else para)
    por_lugar.setdefault(s['onde'], []).append(item(s['classe'], [nome(s['nome']), fonte(txt)]))

def servico(classe, props=(), filhos=()):
    return item(classe, [nome(classe)] + list(props), list(filhos))

partes = []
partes.append(servico('Workspace', ['<bool name="StreamingEnabled">false</bool>'], por_lugar.pop('Workspace', [])))
partes.append(servico('Players', ['<bool name="CharacterAutoLoads">false</bool>']))
partes.append(servico('Lighting', ['<float name="ClockTime">14</float>', '<token name="Technology">3</token>',
                                    '<bool name="GlobalShadows">true</bool>', '<float name="Brightness">3</float>']))
partes.append(servico('HttpService', ['<bool name="HttpEnabled">true</bool>']))
partes.append(servico('ServerScriptService', [], por_lugar.pop('ServerScriptService', [])))
partes.append(servico('ReplicatedStorage', [], por_lugar.pop('ReplicatedStorage', [])))
sps = por_lugar.pop('StarterPlayer.StarterPlayerScripts', [])
partes.append(servico('StarterPlayer', [], [item('StarterPlayerScripts', [nome('StarterPlayerScripts')], sps)]))

kitpasta = item('Folder', [nome('KitGitHub')], [
    sval('Repo', 'Sammywyz/Videos-Sam'),
    sval('Pasta', 'studio'),
    sval('Branch', ''),
    sval('Modo', ''),
    sval('Status', 'ainda nao atualizado pelo plugin'),
    sval('LEIA', 'Instale o plugin uma vez: clique direito em CarregadorGitHub > Save as Local Plugin. Modo vazio = o do GitHub; ou escreva teste, cena ou tour.'),
    item('Script', [nome('CarregadorGitHub'), fonte(plugin_src)]),
])
por_lugar.pop('ServerStorage.KitGitHub', None)  # o plugin ja vai dentro da pasta KitGitHub
partes.append(servico('ServerStorage', [], [kitpasta] + por_lugar.pop('ServerStorage', [])))
assert not por_lugar, 'lugar sem suporte no build: %s' % list(por_lugar)

CAB = '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
place = CAB + '\n' + '\n'.join(partes) + '\n</roblox>'
ET.fromstring(place)
ref[0] = 0
plug = CAB + '\n' + item('Script', [nome('CarregadorGitHub'), fonte(plugin_src)]) + '\n</roblox>'
ET.fromstring(plug)

open(os.path.join(SAIDA, 'KitStudio.rbxlx'), 'w', encoding='utf-8').write(place)
open(os.path.join(SAIDA, 'CarregadorGitHub.rbxmx'), 'w', encoding='utf-8').write(plug)
with zipfile.ZipFile(os.path.join(SAIDA, 'KitStudio.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
    z.write(os.path.join(SAIDA, 'KitStudio.rbxlx'), 'KitStudio.rbxlx')
    z.write(os.path.join(SAIDA, 'CarregadorGitHub.rbxmx'), 'CarregadorGitHub.rbxmx')
print('ok', SAIDA, len(place), len(plug))
