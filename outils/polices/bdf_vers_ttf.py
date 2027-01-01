"""Convertit une police en pixels BDF en TTF, sans rien lisser : un pixel = un carré.

    python bdf_vers_ttf.py <entrée.bdf> <sortie.ttf> <nom de famille>

La police est nette à sa taille d'origine (12 pour ncenR12) et à ses multiples.
"""
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

PIXEL = 64


def lire(chemin):
    infos, glyphes, g, lignes = {}, {}, None, None
    for ligne in open(chemin, encoding="latin-1"):
        mot, _, reste = ligne.strip().partition(" ")
        if mot in ("PIXEL_SIZE", "FONT_ASCENT", "FONT_DESCENT"):
            infos[mot] = int(reste)
        elif mot == "STARTCHAR":
            g = {}
        elif mot == "ENCODING":
            g["code"] = int(reste.split()[0])
        elif mot == "DWIDTH":
            g["avance"] = int(reste.split()[0])
        elif mot == "BBX":
            g["boite"] = [int(v) for v in reste.split()]
        elif mot == "BITMAP":
            lignes = []
        elif mot == "ENDCHAR":
            g["lignes"] = lignes
            if g["code"] >= 0:
                glyphes[g["code"]] = g
            lignes = None
        elif lignes is not None:
            lignes.append(mot)
    return infos, glyphes


def dessiner(g):
    plume = TTGlyphPen(None)
    large, haut, dx, dy = g["boite"]
    for y, hexa in enumerate(g["lignes"]):
        bits = bin(int(hexa, 16))[2:].zfill(len(hexa) * 4)[:large] + "0"
        debut = None
        for x, bit in enumerate(bits):
            if bit == "1" and debut is None:
                debut = x
            elif bit == "0" and debut is not None:
                x0, x1 = (dx + debut) * PIXEL, (dx + x) * PIXEL
                y1 = (dy + haut - y) * PIXEL
                plume.moveTo((x0, y1 - PIXEL))
                plume.lineTo((x0, y1))
                plume.lineTo((x1, y1))
                plume.lineTo((x1, y1 - PIXEL))
                plume.closePath()
                debut = None
    return plume.glyph()


def main():
    entree, sortie, famille = sys.argv[1:4]
    infos, glyphes = lire(entree)
    noms = {code: "u%04X" % code for code in glyphes}
    fb = FontBuilder(infos["PIXEL_SIZE"] * PIXEL, isTTF=True)
    fb.setupGlyphOrder([".notdef"] + list(noms.values()))
    fb.setupCharacterMap(noms)
    vide = TTGlyphPen(None).glyph()
    fb.setupGlyf({".notdef": vide} | {noms[c]: dessiner(g) for c, g in glyphes.items()})
    glyf = fb.font["glyf"]
    avances = {".notdef": (infos["PIXEL_SIZE"] * PIXEL // 2, 0)}
    for c, g in glyphes.items():
        avances[noms[c]] = (g["avance"] * PIXEL, getattr(glyf[noms[c]], "xMin", 0))
    fb.setupHorizontalMetrics(avances)
    haut, bas = infos["FONT_ASCENT"] * PIXEL, infos["FONT_DESCENT"] * PIXEL
    fb.setupHorizontalHeader(ascent=haut, descent=-bas)
    fb.setupNameTable({"familyName": famille, "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=haut, sTypoDescender=-bas, usWinAscent=haut, usWinDescent=bas)
    fb.setupPost()
    fb.save(sortie)
    print(sortie, infos, len(glyphes), "caractères")


if __name__ == "__main__":
    main()
