#!/usr/bin/env python3
"""Gera assets/demo.gif e assets/print.png (820x460) da demo real.

Estilo: relógio astronômico de torre — azul-noite chapado, anéis
dourados, serifada cor de pergaminho. Sem gradientes nem efeitos.
"""
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent.parent
LARG, ALT = 820, 460
NOITE = (13, 27, 46)
OURO = (201, 162, 39)
PERGAMINHO = (232, 220, 192)
AZUL_CLARO = (127, 163, 200)
AREIA = (184, 168, 136)


def fonte(tamanho, negrito=False):
    nomes = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if negrito
        else "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for nome in nomes:
        try:
            return ImageFont.truetype(nome, tamanho)
        except OSError:
            continue
    return ImageFont.load_default()


def aneis(d, cx, cy):
    for r, cor, larg in [(34, OURO, 2), (26, OURO, 1),
                         (18, AZUL_CLARO, 1), (10, OURO, 2)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=cor,
                  width=larg)
    d.line([cx, cy, cx, cy - 30], fill=PERGAMINHO, width=2)
    d.line([cx, cy, cx + 20, cy + 12], fill=OURO, width=3)
    d.ellipse([cx - 3, cy - 37, cx + 3, cy - 31], fill=OURO)
    d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=OURO)


def quadro(linhas, destaque=None):
    img = Image.new("RGB", (LARG, ALT), NOITE)
    d = ImageDraw.Draw(img)
    d.rectangle([14, 14, LARG - 15, ALT - 15], outline=OURO, width=2)
    d.rectangle([22, 22, LARG - 23, ALT - 23], outline=(51, 80, 122),
                width=1)
    for i in range(36):
        ex = 40 + (i * 197) % 740
        ey = 34 + (i * 89) % 392
        d.ellipse([ex, ey, ex + 2, ey + 2], fill=PERGAMINHO)
    aneis(d, LARG - 66, 66)
    d.text((LARG // 2 - 30, 44), "RELÓGIO ASTRONÔMICO · ARA 395",
           font=fonte(15), fill=OURO, anchor="mm")
    d.line([60, 64, LARG - 120, 64], fill=OURO, width=1)
    y = 84
    for i, linha in enumerate(linhas):
        cor = OURO if i == destaque else PERGAMINHO
        f = fonte(14, negrito=linha.startswith("Anel"))
        d.text((52, y), linha, font=f, fill=cor)
        y += 24
        if y > ALT - 48:
            break
    d.text((LARG // 2, ALT - 34), "ARA 395 · O céu, em engrenagens",
           font=fonte(14), fill=OURO, anchor="mm")
    return img


def main():
    demo = subprocess.run([str(RAIZ / "bin" / "ara395"), "demo"],
                          capture_output=True, text=True, check=True).stdout
    linhas = [l for l in demo.splitlines() if l.strip()]
    # print.png: primeira página do relógio (linhas iniciais da demo)
    quadro(linhas[:14]).save(RAIZ / "assets" / "print.png")
    # demo.gif: anéis revelando-se, ~15 s no total
    paginas = [linhas[i:i + 13] for i in range(0, len(linhas), 13)]
    quadros = []
    for pagina in paginas:
        for corte in range(2, len(pagina) + 1, 2):
            quadros.append(quadro(pagina[:corte], destaque=corte - 1))
        quadros.append(quadro(pagina))
    duracao = max(300, 15000 // len(quadros))
    quadros[0].save(RAIZ / "assets" / "demo.gif", save_all=True,
                    append_images=quadros[1:], duration=duracao, loop=0)
    print(f"{len(quadros)} quadros, {duracao} ms cada, "
          f"total {len(quadros) * duracao / 1000:.1f} s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
