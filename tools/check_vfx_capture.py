import numpy as np
import sys
from PIL import Image

W, H = 1280, 720
MARGIN_MIN = 16          # px livres nas 4 bordas (efeito inteiro no quadro)
BLACK_MAX = 10           # "preto opaco" = max canal < 10
BLACK_DARKEN = 15        # ou mais escuro que o fundo por este numero
SLASH_MIN_H = 300        # pedido: bbox colorido > 300 px de altura
VIRUS_MIN_FRAC = 0.40    # pedido: virus > 40% da altura do quadro


def load(p):
    return np.array(Image.open(p).convert("RGB")).astype(int)


def bg_of(im):
    # mediana das bordas (20 px) = fundo da cena
    b = 20
    edge = np.concatenate([im[:b].reshape(-1, 3), im[-b:].reshape(-1, 3),
                           im[:, :b].reshape(-1, 3), im[:, -b:].reshape(-1, 3)])
    return np.median(edge, axis=0)


def analyze(path, name, min_h):
    im = load(path)
    h, w = im.shape[:2]
    bg = bg_of(im)
    bg_max, bg_lum = int(bg.max()), float(0.2126 * bg[0] + 0.7152 * bg[1] + 0.0722 * bg[2])

    mx = im.max(axis=2)
    mn = im.min(axis=2)
    lum = 0.2126 * im[..., 0] + 0.7152 * im[..., 1] + 0.0722 * im[..., 2]
    # o fundo e uniforme (medido: 0 de variacao), entao qualquer pixel com
    # diferenca > 12 em um canal e efeito (o aditivo nunca escurece).
    diff = np.abs(im - bg).max(axis=2)
    effect = diff > 12

    ys, xs = np.where(effect)
    if len(xs) == 0:
        print(f"== {name}: SEM pixels de efeito")
        return False

    x0, x1, y0, y1 = int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    margins = (x0, y0, w - 1 - x1, h - 1 - y1)
    black = int((mx < BLACK_MAX).sum())
    dark = int((lum < bg_lum - BLACK_DARKEN).sum())
    # anel ao redor do bbox: sem preto opaco nem pontos mais escuros que o fundo
    pad = 40
    rx0, ry0 = max(0, x0 - pad), max(0, y0 - pad)
    rx1, ry1 = min(w, x1 + pad + 1), min(h, y1 + pad + 1)
    ring = np.zeros((h, w), bool)
    ring[ry0:ry1, rx0:rx1] = True
    ring[y0:y1 + 1, x0:x1 + 1] = False
    ring_black = int((mx < BLACK_MAX)[ring].sum()) if ring.any() else 0

    print(f"== {name} {path}")
    print(f"   bg RGB={bg.astype(int).tolist()} (max {bg_max}, lum {bg_lum:.1f})")
    print(f"   bbox colorido x={x0}..{x1} y={y0}..{y1} -> {bw}x{bh} px "
          f"({100*bh/H:.1f}% da altura, {100*bw/W:.1f}% da largura)")
    print(f"   margens L{x0} T{y0} R{w-1-x1} B{h-1-y1} (min {min(margins)} px)")
    print(f"   px preto opaco (max<{BLACK_MAX}): {black} | mais escuro que o fundo: {dark}")
    print(f"   preto no anel de 40 px ao redor: {ring_black}")
    print(f"   cobertura do bbox: {100*effect[y0:y1+1, x0:x1+1].mean():.1f}%")

    ok = bh >= min_h and min(margins) >= MARGIN_MIN and black == 0 and dark == 0 and ring_black == 0
    print(f"   CHECK: {'PASS' if ok else 'FAIL'} "
          f"(altura>={min_h}, margem>={MARGIN_MIN}, preto=0)")
    return ok


slash = load("screenshots/vfx_slash_meio.png")
early = load("screenshots/.tmp_slash_f3.png")
virus = load("screenshots/vfx_virus.png")

ok1 = analyze("screenshots/vfx_slash_meio.png", "SLASH frame 8", SLASH_MIN_H)
ok2 = analyze("screenshots/vfx_virus.png", "VIRUS frame 9", int(H * VIRUS_MIN_FRAC))

# diff frame 3 vs frame 8 dentro do bbox do frame 8 (o fundo e identico,
# entao a media local mede so o movimento/pose do efeito)
a = slash.astype(int)
b = early.astype(int)
bg = np.median(np.concatenate([a[:20].reshape(-1, 3), a[-20:].reshape(-1, 3),
                              a[:, :20].reshape(-1, 3), a[:, -20:].reshape(-1, 3)]), axis=0)
ys, xs = np.where(np.abs(a - bg).max(axis=2) > 12)
if len(xs):
    x0, x1 = max(0, xs.min() - 20), min(a.shape[1], xs.max() + 21)
    y0, y1 = max(0, ys.min() - 20), min(a.shape[0], ys.max() + 21)
    d = float(np.abs(a[y0:y1, x0:x1] - b[y0:y1, x0:x1]).mean())
else:
    d = 0.0
print(f"== DIFF slash frame8 vs frame3 (bbox do frame 8): {d:.2f} -> "
      f"{'PASS (frame advances)' if d > 5 else 'FAIL (static?)'}")

print(f"RESULT: {'ALL PASS' if (ok1 and ok2 and d > 5) else 'FAIL'}")
sys.exit(0 if (ok1 and ok2 and d > 5) else 1)