# Ricompone i gettoni personaggio originali (modulo TTS) in italiano: cancella il testo inglese
# (abilità in alto e nome in basso) usando lo sfondo di pietra "pulito" ottenuto come mediana di tutti i gettoni,
# poi scrive abilità e nome italiani con caratteri simili agli originali.
# Uso: python3 tools/prepara_gettoni.py <cartella estratta del modulo TTS con decal_map.json>
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
QUI = os.path.dirname(os.path.abspath(__file__))
RAD = os.path.join(QUI, '..')
SRC = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/mat'
OUT = os.path.join(RAD, 'assets', 'gettoni'); os.makedirs(OUT, exist_ok=True)
mp = json.load(open(os.path.join(SRC, 'decal_map.json')))
dati = json.load(open(os.path.join(RAD, 'data', 'personaggi.json')))
P = dati['personaggi']
N = 590
def carica(p):
    return np.array(Image.open(os.path.join(SRC, mp[p['en'].replace("'", '')])).convert('RGBA').resize((N, N), Image.LANCZOS)).astype(np.float32)
tutti = np.stack([carica(p) for p in P])
_r, _g, _b = tutti[..., 0], tutti[..., 1], tutti[..., 2]
_mx = np.maximum(np.maximum(_r, _g), _b); _mn = np.minimum(np.minimum(_r, _g), _b)
_sat = (_mx - _mn) / (_mx + 1)
_t = tutti.copy(); _t[_sat > 0.18] = np.nan
med = np.nanmedian(_t, axis=0)
med = np.where(np.isnan(med), np.median(tutti, axis=0), med)
F_TESTO = os.path.join(RAD, 'assets', 'font', 'IMFeENrm28P.ttf')
F_NOME = os.path.join(RAD, 'assets', 'font', 'MedievalSharp.ttf')

def maschera_testo(a):
    """pixel di testo inglese da cancellare: nelle fasce testo, poco saturi e diversi dalla pietra"""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx = np.maximum(np.maximum(r, g), b); mn = np.minimum(np.minimum(r, g), b)
    sat = (mx - mn) / (mx + 1)
    diff = np.abs(a[..., :3] - med[..., :3]).sum(-1)
    yy, xx = np.mgrid[0:N, 0:N]
    cx = cy = N / 2
    dist = np.hypot(xx - cx, yy - cy)
    dentro = dist < 248                      # resta fuori il bordo scuro con le foglie
    alto = (yy > 55) & (yy < 236)
    basso = (yy > 372)
    m = dentro & (alto | basso) & (sat < 0.30) & (diff > 18)
    # allarga un poco per prendere l'antialias
    mi = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))
    k = np.array(mi).astype(np.float32) / 255.0
    # non toccare i colori saturi (icona, foglie)
    k[(sat > 0.35)] = 0
    return k

def righe(testo, font, larghezze, draw):
    parole = testo.split(); out = []; i = 0
    for w in larghezze:
        if i >= len(parole): break
        r = parole[i]; i += 1
        while i < len(parole) and draw.textlength(r + ' ' + parole[i], font=font) <= w:
            r += ' ' + parole[i]; i += 1
        out.append(r)
    return out, i >= len(parole)

def scrivi_abilita(img, testo):
    d = ImageDraw.Draw(img)
    R = 300; cx = N / 2
    for size in range(31, 13, -1):
        f = ImageFont.truetype(F_TESTO, size)
        lh = size * 1.08
        y0 = 70
        n = int((226 - y0) // lh)
        larg = []
        for k in range(n):
            y = y0 + k * lh + lh / 2
            dy = abs(y - cx)
            larg.append(2 * math.sqrt(max(R * R - dy * dy, 0)) - 150)
        rr, ok = righe(testo, f, larg, d)
        if ok:
            tot = len(rr) * lh
            y = y0 + max(0, (226 - y0 - tot) / 2) - 4
            for r in rr:
                w = d.textlength(r, font=f)
                d.text((cx - w / 2, y), r, font=f, fill=(22, 20, 18, 255))
                y += lh
            return
    raise SystemExit('testo troppo lungo: ' + testo)

def scrivi_nome(img, nome):
    """nome curvato lungo l'arco inferiore, come sui gettoni originali"""
    R0 = 222
    for size in range(64, 20, -1):
        f = ImageFont.truetype(F_NOME, size)
        d = ImageDraw.Draw(img)
        L = d.textlength(nome, font=f)
        ang = L / (R0 - size * 0.35)
        if ang < math.radians(118): break
    lay = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    r = R0 - size * 0.35
    a = math.pi / 2 + ang / 2      # si parte da sinistra (in basso, angoli in senso orario da +x)
    for ch in nome:
        w = d.textlength(ch, font=f)
        da = w / r
        mid = a - da / 2
        px = N / 2 + r * math.cos(mid); py = N / 2 + r * math.sin(mid)
        g = Image.new('RGBA', (size * 2, size * 2), (0, 0, 0, 0))
        ImageDraw.Draw(g).text((size - w / 2, size * 0.45), ch, font=f, fill=(16, 14, 12, 255))
        g = g.rotate(90 - math.degrees(mid), resample=Image.BICUBIC)
        lay.alpha_composite(g, (int(px - size), int(py - size * 1.05)))
        a -= da
    img.alpha_composite(lay)

for i, p in enumerate(P):
    a = tutti[i]
    k = maschera_testo(a)[..., None]
    pulito = a * (1 - k) + med * k
    img = Image.fromarray(np.clip(pulito, 0, 255).astype(np.uint8), 'RGBA')
    scrivi_abilita(img, p['abilita'])
    scrivi_nome(img, p['nome'])
    img.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, p['id'] + '.webp'), quality=88)
# gettone vuoto (dorso / sconosciuto) e pietra pulita
Image.fromarray(np.clip(med, 0, 255).astype(np.uint8), 'RGBA').resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, '_vuoto.webp'), quality=88)
print('gettoni:', len(P))
