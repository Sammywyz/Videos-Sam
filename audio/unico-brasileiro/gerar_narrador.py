# Gera as falas do narrador com a voz gratis "Antonio" (pt-BR-AntonioNeural, leitura em voz alta do Microsoft Edge).
# Precisa de internet e do pacote edge-tts (o GERAR_NARRADOR.bat instala). Saida: pasta narrador\ + narrador_antonio.zip
import asyncio, os, sys, zipfile
import edge_tts
AQUI = os.path.dirname(os.path.abspath(__file__))
VOZ, RITMO = "pt-BR-AntonioNeural", "+8%"
async def main():
    out = os.path.join(AQUI, "narrador"); os.makedirs(out, exist_ok=True)
    linhas = [l.strip().split("|", 1) for l in open(os.path.join(AQUI, "narrador.txt"), encoding="utf-8") if "|" in l]
    for nome, texto in linhas:
        arq = os.path.join(out, nome + ".mp3")
        await edge_tts.Communicate(texto, VOZ, rate=RITMO).save(arq)
        print("ok", nome, os.path.getsize(arq), "bytes")
    z = os.path.join(AQUI, "narrador_antonio.zip")
    with zipfile.ZipFile(z, "w") as f:
        for nome, _ in linhas: f.write(os.path.join(out, nome + ".mp3"), nome + ".mp3")
    print("PRONTO:", z)
asyncio.run(main())
