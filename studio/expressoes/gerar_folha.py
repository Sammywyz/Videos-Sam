# Folha de expressoes (rosto classico do Roblox): 4x4 celulas de 256 px, fundo transparente.
import sys, math
from PIL import Image, ImageDraw
S = 4               # desenha 4x maior e reduz (bordas lisas)
C = 256 * S
NOMES = ["normal","feliz","sorrisao","rindo","susto","medo","raiva","triste",
         "chorando","gritando","malandro","sem_graca","duro","determinado","dormindo","apaixonado"]
P = (22, 22, 22, 255); B = (255, 255, 255, 255); LAG = (90, 180, 255, 255); LING = (225, 80, 95, 255); VER = (235, 60, 80, 255)
W = 13 * S  # espessura da linha

def el(d, cx, cy, rx, ry, fill=None, outline=None, w=0):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill, outline=outline, width=w)
def linha(d, pts, w=W):
    d.line(pts, fill=P, width=w, joint="curve")
    for x, y in (pts[0], pts[-1]): el(d, x, y, w / 2, w / 2, fill=P)
def arco(d, cx, cy, rx, ry, a0, a1):
    d.arc([cx - rx, cy - ry, cx + rx, cy + ry], a0, a1, fill=P, width=W)
    for a in (a0, a1):
        el(d, cx + (rx - W / 2) * math.cos(math.radians(a)), cy + (ry - W / 2) * math.sin(math.radians(a)), W / 2, W / 2, fill=P)
def arco_pts(cx, cy, rx, ry, a0, a1, n=40):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
def olhos(d, tipo):
    for lado in (-1, 1):
        x = C / 2 + lado * 0.17 * C; y = 0.42 * C
        if tipo == "ponto": el(d, x, y, 0.045 * C, 0.075 * C, fill=P)
        elif tipo == "arregalado":
            el(d, x, y, 0.095 * C, 0.12 * C, fill=B, outline=P, w=W)
            el(d, x, y + 0.01 * C, 0.035 * C, 0.045 * C, fill=P)
        elif tipo == "fechado_feliz": arco(d, x, y + 0.02 * C, 0.07 * C, 0.06 * C, 200, 340)
        elif tipo == "fechado": arco(d, x, y - 0.02 * C, 0.07 * C, 0.05 * C, 20, 160)
        elif tipo == "meio":
            el(d, x, y + 0.01 * C, 0.05 * C, 0.06 * C, fill=P)
            d.rectangle([x - 0.07 * C, y - 0.08 * C, x + 0.07 * C, y - 0.005 * C], fill=(0, 0, 0, 0))
            linha(d, [(x - 0.065 * C, y - 0.005 * C), (x + 0.065 * C, y - 0.005 * C)])
        elif tipo == "coracao":
            r = 0.04 * C
            el(d, x - r * 0.9, y - r * 0.4, r, r, fill=VER); el(d, x + r * 0.9, y - r * 0.4, r, r, fill=VER)
            d.polygon([(x - 1.85 * r, y - 0.1 * r), (x + 1.85 * r, y - 0.1 * r), (x, y + 2.0 * r)], fill=VER)
        elif tipo == "x":
            r = 0.05 * C; linha(d, [(x - r, y - r), (x + r, y + r)]); linha(d, [(x - r, y + r), (x + r, y - r)])
def sobr(d, tipo):
    for lado in (-1, 1):
        x = C / 2 + lado * 0.17 * C; y = 0.25 * C; L = 0.08 * C
        if tipo == "brava": ang = lado * -22
        elif tipo == "preocupada": ang = lado * 20
        elif tipo == "alta": ang, y = lado * 8, 0.2 * C
        elif tipo == "uma":
            if lado < 0: continue
            ang = -14
        elif tipo == "decidida": ang = lado * -12
        else: return
        a = math.radians(ang)
        linha(d, [(x - L * math.cos(a), y - L * math.sin(a) * -1 * lado * 0 - L * math.sin(a)), (x + L * math.cos(a), y + L * math.sin(a))])
def boca(d, tipo):
    cx, cy = C / 2, 0.68 * C
    if tipo == "sorriso": arco(d, cx, cy - 0.04 * C, 0.2 * C, 0.1 * C, 15, 165)
    elif tipo == "sorrisao":
        pts = arco_pts(cx, cy - 0.05 * C, 0.2 * C, 0.15 * C, 0, 180)
        d.polygon(pts, fill=P)
        d.polygon(arco_pts(cx, cy + 0.06 * C, 0.1 * C, 0.035 * C, 0, 180) , fill=LING)
        d.rectangle([cx - 0.15 * C, cy - 0.05 * C, cx + 0.15 * C, cy - 0.02 * C], fill=B)
    elif tipo == "triste": arco(d, cx, cy + 0.08 * C, 0.14 * C, 0.07 * C, 200, 340)
    elif tipo == "aberta": el(d, cx, cy + 0.03 * C, 0.07 * C, 0.09 * C, fill=P)
    elif tipo == "grito":
        el(d, cx, cy + 0.03 * C, 0.15 * C, 0.14 * C, fill=P)
        el(d, cx, cy + 0.1 * C, 0.08 * C, 0.04 * C, fill=LING)
    elif tipo == "tremida":
        pts = [(cx - 0.14 * C + i * 0.035 * C, cy + 0.03 * C + (0.02 * C if i % 2 else -0.02 * C)) for i in range(9)]
        linha(d, pts)
    elif tipo == "canto": arco(d, cx + 0.05 * C, cy - 0.03 * C, 0.13 * C, 0.07 * C, 10, 150)
    elif tipo == "reta": linha(d, [(cx - 0.1 * C, cy + 0.03 * C), (cx + 0.1 * C, cy + 0.03 * C)])
    elif tipo == "torta":
        linha(d, [(cx - 0.12 * C, cy + 0.04 * C), (cx - 0.02 * C, cy + 0.01 * C), (cx + 0.06 * C, cy + 0.03 * C), (cx + 0.13 * C, cy - 0.01 * C)])
    elif tipo == "decidida": arco(d, cx + 0.03 * C, cy - 0.03 * C, 0.12 * C, 0.05 * C, 15, 165)
def lagrimas(d):
    for lado in (-1, 1):
        x = C / 2 + lado * 0.2 * C
        d.polygon([(x, 0.5 * C), (x - 0.03 * C, 0.6 * C), (x + 0.03 * C, 0.6 * C)], fill=LAG)
        el(d, x, 0.61 * C, 0.032 * C, 0.035 * C, fill=LAG)
def bochecha(d):
    for lado in (-1, 1): el(d, C / 2 + lado * 0.3 * C, 0.56 * C, 0.06 * C, 0.035 * C, fill=(255, 120, 130, 120))
ROSTO = {
    "normal": ("ponto", None, "sorriso", []),
    "feliz": ("ponto", None, "sorrisao", ["boch"]),
    "sorrisao": ("fechado_feliz", None, "sorrisao", ["boch"]),
    "rindo": ("fechado", None, "sorrisao", ["boch", "lag"]),
    "susto": ("arregalado", "alta", "aberta", []),
    "medo": ("arregalado", "preocupada", "tremida", []),
    "raiva": ("ponto", "brava", "triste", []),
    "triste": ("ponto", "preocupada", "triste", []),
    "chorando": ("fechado", "preocupada", "grito", ["lag"]),
    "gritando": ("fechado", "brava", "grito", []),
    "malandro": ("meio", "uma", "canto", []),
    "sem_graca": ("ponto", "preocupada", "torta", ["boch"]),
    "duro": ("arregalado", "alta", "reta", []),
    "determinado": ("ponto", "decidida", "decidida", []),
    "dormindo": ("fechado", None, "reta", []),
    "apaixonado": ("coracao", None, "sorrisao", ["boch"]),
}
def celula(nome):
    im = Image.new("RGBA", (C, C), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    o, s, b, ex = ROSTO[nome]
    if "boch" in ex: bochecha(d)
    olhos(d, o); sobr(d, s); boca(d, b)
    if "lag" in ex: lagrimas(d)
    return im.resize((256, 256), Image.LANCZOS)
out = sys.argv[1]
folha = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
prev = Image.new("RGBA", (1024, 1024 + 0), (255, 214, 170, 255))
pd = ImageDraw.Draw(prev)
for i, n in enumerate(NOMES):
    c = celula(n); x, y = (i % 4) * 256, (i // 4) * 256
    folha.alpha_composite(c, (x, y))
    pd.rectangle([x + 4, y + 4, x + 252, y + 252], outline=(150, 110, 80, 255), width=3)
    prev.alpha_composite(c, (x, y)); pd.text((x + 10, y + 232), n, fill=(60, 40, 30, 255))
folha.save(out + "/folha_expressoes.png"); prev.convert("RGB").save(out + "/folha_expressoes_previa.jpg", quality=90)
print("ok", NOMES)
