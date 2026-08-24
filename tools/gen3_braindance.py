import random, math
from figure import PROFILE, _P_HAIR, _P_FACE, paths_svg

W, H = 2560, 1440
R = random.Random(60413)
F = 'CaskaydiaMono Nerd Font, monospace'

S  = 7.75                                 # echelle du buste
BX = 1730 - 50 * S                        # buste centre sur x=1730
BY = H - 150 * S                          # epaules coupees par le bas du cadre
def bx(u): return BX + u * S
def by(v): return BY + v * S
CX, CY   = bx(52), by(46)                 # centre du crane
SKULL_T  = by(9)
NAPE_X   = bx(79)

o = []
a = o.append
a(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
a('<defs>')
a('<radialGradient id="bg" cx="0.60" cy="0.55" r="0.80">'
  '<stop offset="0%" stop-color="#1e050c"/><stop offset="58%" stop-color="#0b0205"/>'
  '<stop offset="100%" stop-color="#030001"/></radialGradient>')
a('<radialGradient id="aura"><stop offset="0%" stop-color="#c5003c" stop-opacity="0.46"/>'
  '<stop offset="55%" stop-color="#880425" stop-opacity="0.13"/>'
  '<stop offset="100%" stop-color="#880425" stop-opacity="0"/></radialGradient>')
a('<linearGradient id="bustfill" x1="0" y1="0" x2="0" y2="1">'
  '<stop offset="0%" stop-color="#150409"/><stop offset="55%" stop-color="#060102"/>'
  '<stop offset="100%" stop-color="#020000"/></linearGradient>')
a('<filter id="b8" x="-50%" y="-50%" width="200%" height="200%">'
  '<feGaussianBlur stdDeviation="8"/></filter>')
a('<linearGradient id="sink" x1="0" y1="0" x2="0" y2="1">'
  '<stop offset="0%" stop-color="#030001" stop-opacity="0"/>'
  '<stop offset="100%" stop-color="#030001" stop-opacity="0.85"/></linearGradient>')
a(f'<clipPath id="faceclip"><rect x="{bx(14):.0f}" y="{by(28):.0f}" '
  f'width="{45*S:.0f}" height="{56*S:.0f}"/></clipPath>')
a('</defs>')
a(f'<rect width="{W}" height="{H}" fill="url(#bg)"/>')
a(f'<circle cx="{CX:.0f}" cy="{CY:.0f}" r="900" fill="url(#aura)"/>')

# --- anneaux de scan, decentres vers le vide a gauche --------------------
a('<g fill="none" stroke="#55ead4">')
for i, r in enumerate((300, 400, 530, 700, 910, 1160)):
    a(f'<circle cx="{CX:.0f}" cy="{CY:.0f}" r="{r}" stroke-opacity="{0.14 - i*0.017:.3f}" '
      f'stroke-width="1.4"/>')
for k in range(84):
    ang = k / 84 * 2 * math.pi
    L = 24 if k % 7 == 0 else 11
    a(f'<path d="M{CX+math.cos(ang)*530:.0f},{CY+math.sin(ang)*530:.0f} '
      f'L{CX+math.cos(ang)*(530+L):.0f},{CY+math.sin(ang)*(530+L):.0f}" '
      f'stroke-opacity="0.15" stroke-width="1.3"/>')
a(f'<path d="M{CX-1210:.0f},{CY:.0f} L{CX-330:.0f},{CY:.0f}" stroke-opacity="0.11"/>')
a(f'<path d="M{CX:.0f},{CY-1210:.0f} L{CX:.0f},{CY-330:.0f}" stroke-opacity="0.07"/>')
a('</g>')
# --- balayage de fond ----------------------------------------------------
a('<g stroke="#c5003c">')
for _ in range(80):
    y = R.uniform(0, H)
    a(f'<path d="M0,{y:.0f} L{W},{y:.0f}" stroke-opacity="{R.uniform(0.010,0.040):.3f}" '
      f'stroke-width="{R.choice([1,1,1,2,3])}"/>')
a('</g>')

# --- fantomes chromatiques ----------------------------------------------
a(paths_svg(PROFILE, "#55ead4", f"translate({BX-13:.1f},{BY-5:.1f}) scale({S})", 0.26))
a(paths_svg(PROFILE, "#e0105f", f"translate({BX+14:.1f},{BY+5:.1f}) scale({S})", 0.28))

# --- buste en tranches glitchees ----------------------------------------
TOP, BOT, NB = SKULL_T - 30, H, 58
a('<defs>')
for i in range(NB):
    y0 = TOP + (BOT - TOP) * i / NB
    y1 = TOP + (BOT - TOP) * (i + 1) / NB
    a(f'<clipPath id="bd{i}"><rect x="0" y="{y0:.1f}" width="{W}" height="{y1-y0+1.2:.1f}"/></clipPath>')
a('</defs>')
for i in range(NB):
    u = i / (NB - 1)
    glitch = R.random() < 0.20
    dx = R.choice([-52, -30, -18, 18, 30, 50]) * (1.0 - u * 0.5) if glitch else 0.0
    fill = R.choice(["#2b0410", "#0a201d", "#1c0309"]) if (glitch and R.random() < 0.4) \
           else "url(#bustfill)"
    a(f'<g clip-path="url(#bd{i})">'
      + paths_svg(PROFILE, fill, f"translate({BX+dx:.1f},{BY:.1f}) scale({S})")
      + '</g>')
    if glitch:
        y0 = TOP + (BOT - TOP) * i / NB
        col = R.choice(["#55ead4", "#ff2a5a", "#f3e600"])
        a(f'<g clip-path="url(#bd{i})"><rect x="{BX+dx+R.uniform(10,120):.0f}" y="{y0:.0f}" '
          f'width="{R.uniform(0.3,0.8)*90*S:.0f}" height="{R.choice([1.6,2.4,3.4])}" '
          f'fill="{col}" fill-opacity="{R.uniform(0.14,0.32):.2f}"/></g>')

# --- liseret : redessine le trait de coupe du carre et l'arete du visage --
a(f'<g transform="translate({BX:.1f},{BY:.1f}) scale({S})" fill="none" '
  f'stroke-width="{2.2/S:.4f}">')
a(f'<path d="{_P_HAIR}" stroke="#8ff5e6" stroke-opacity="0.30"/>')
a('</g>')
a(f'<g transform="translate({BX:.1f},{BY:.1f}) scale({S})" fill="none" '
  f'stroke-width="{3.0/S:.4f}" clip-path="url(#faceclip)">')
a(f'<path d="{_P_FACE}" stroke="#ff2a5a" stroke-opacity="0.55"/>')
a('</g>')

# --- dissolution : la nuque part en donnees vers le haut-droite ---------
for _ in range(1200):
    t = R.random() ** 1.9
    ang = R.uniform(-1.35, -0.15)
    d = t * 900
    x = NAPE_X - 90 + math.cos(ang) * d + R.gauss(0, 40 * t)
    y = by(R.uniform(10, 56)) + math.sin(ang) * d * 0.85 + R.gauss(0, 30 * t)
    if not (0 < x < W and 0 < y < H):
        continue
    s = R.uniform(1.8, 9.0) * (1.0 - t * 0.55)
    col = R.choice(["#c5003c", "#c5003c", "#e0105f", "#55ead4", "#f3e600", "#ff2a5a"])
    a(f'<rect x="{x:.0f}" y="{y:.0f}" width="{s:.1f}" '
      f'height="{s*R.uniform(0.25,1.0):.1f}" fill="{col}" '
      f'fill-opacity="{R.uniform(0.10,0.85)*(1.0-t*0.55):.2f}"/>')
# morsures sombres qui rongent l'arriere du crane
for _ in range(95):
    t = R.random() ** 1.4
    x = NAPE_X - 55 + t * 190
    y = by(R.uniform(9, 54)) + R.gauss(0, 26)
    a(f'<rect x="{x:.0f}" y="{y:.0f}" width="{R.uniform(5,26):.0f}" '
      f'height="{R.uniform(2,8):.0f}" fill="#0a0204" fill-opacity="{R.uniform(0.5,1.0):.2f}"/>')

# reticule sur l'oeil
EX, EY = bx(31), by(46)
a(f'<g fill="none" stroke="#f3e600" stroke-opacity="0.40" stroke-width="1.8">'
  f'<circle cx="{EX:.0f}" cy="{EY:.0f}" r="52"/>'
  f'<path d="M{EX-86:.0f},{EY:.0f} L{EX-60:.0f},{EY:.0f} M{EX+60:.0f},{EY:.0f} '
  f'L{EX+86:.0f},{EY:.0f} M{EX:.0f},{EY-86:.0f} L{EX:.0f},{EY-60:.0f} '
  f'M{EX:.0f},{EY+60:.0f} L{EX:.0f},{EY+86:.0f}"/></g>')
a(f'<text x="{EX-92:.0f}" y="{EY-76:.0f}" font-family="{F}" font-size="17" '
  f'fill="#f3e600" fill-opacity="0.34" text-anchor="end" letter-spacing="3">OPTIC ▸ LOCK</text>')

# --- ligne de coupe ------------------------------------------------------
CUT = by(103)
a(f'<rect x="0" y="{CUT:.0f}" width="{W}" height="1.8" fill="#ff2a5a" fill-opacity="0.32"/>')
a(f'<rect x="0" y="{CUT-12:.0f}" width="{W}" height="26" fill="#ff2a5a" fill-opacity="0.07" '
  f'filter="url(#b8)"/>')

a(f'<rect x="0" y="{H-500}" width="{W}" height="500" fill="url(#sink)"/>')

# --- HUD -----------------------------------------------------------------
a(f'<g font-family="{F}" letter-spacing="5">')
a(f'<text x="96" y="120" font-size="22" fill="#c5003c" fill-opacity="0.60">// BRAINDANCE</text>')
a(f'<text x="96" y="154" font-size="18" fill="#55ead4" fill-opacity="0.34">EDIT · LAYER 03/07</text>')
a(f'<text x="96" y="182" font-size="18" fill="#55ead4" fill-opacity="0.20">BUFFER 0x7F3A · DESYNC</text>')
a(f'<text x="{W-96}" y="128" font-size="18" fill="#f3e600" fill-opacity="0.30" '
  f'text-anchor="end">▲ INTEGRITY 61%</text>')
a(f'<text x="{W-96}" y="{H-58}" font-size="18" fill="#c5003c" fill-opacity="0.30" '
  f'text-anchor="end">TRACE ▸ NULL</text>')
a(f'<text x="96" y="{H-58}" font-size="18" fill="#c5003c" fill-opacity="0.26">'
  f'▮▮▮▮▮▯▯▯▯▯  SIGNAL DEGRADED</text>')
a('</g>')
a('<rect x="96" y="86" width="3" height="110" fill="#c5003c" fill-opacity="0.6"/>')
for (x, y, sx, sy) in [(52,52,1,1), (W-52,52,-1,1), (52,H-52,1,-1), (W-52,H-52,-1,-1)]:
    a(f'<path d="M{x},{y+38*sy} L{x},{y} L{x+38*sx},{y}" fill="none" stroke="#c5003c" '
      f'stroke-opacity="0.35" stroke-width="2.4"/>')

a('</svg>')
open("6-braindance.svg", "w").write("\n".join(o))
print("ok")
