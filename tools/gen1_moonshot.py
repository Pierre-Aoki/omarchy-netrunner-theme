import random, math
from figure import figure_svg

W, H = 2560, 1440
R = random.Random(20771)

BG0, BG1 = "#050102", "#12030a"
HAZE     = "#3d0714"
MOON     = "#dcf3ee"
CITY     = ["#020001", "#070204", "#0d0407", "#150610"]
NEON     = ["#c5003c", "#c5003c", "#e0105f", "#f3e600", "#55ead4", "#ff2a5a"]

HORIZON = 1062          # ligne d'horizon (base de la ville)
MOON_X, MOON_Y, MOON_R = 1760, 545, 300

o = []
a = o.append

a(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
a('<defs>')
a(f'<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">'
  f'<stop offset="0%" stop-color="{BG0}"/>'
  f'<stop offset="55%" stop-color="{BG1}"/>'
  f'<stop offset="100%" stop-color="{HAZE}"/></linearGradient>')
# halo lunaire
a(f'<radialGradient id="halo"><stop offset="0%" stop-color="{MOON}" stop-opacity="0.42"/>'
  f'<stop offset="45%" stop-color="#8ff5e6" stop-opacity="0.13"/>'
  f'<stop offset="100%" stop-color="#55ead4" stop-opacity="0"/></radialGradient>')
# lueur crimson montant de la ville
a(f'<linearGradient id="citylight" x1="0" y1="1" x2="0" y2="0">'
  f'<stop offset="0%" stop-color="#c5003c" stop-opacity="0.42"/>'
  f'<stop offset="40%" stop-color="#880425" stop-opacity="0.16"/>'
  f'<stop offset="100%" stop-color="#880425" stop-opacity="0"/></linearGradient>')
a('<clipPath id="moonclip"><circle cx="%d" cy="%d" r="%d"/></clipPath>' % (MOON_X, MOON_Y, MOON_R))
a('<filter id="soft" x="-40%" y="-40%" width="180%" height="180%">'
  '<feGaussianBlur stdDeviation="14"/></filter>')
a('<filter id="soft2" x="-40%" y="-40%" width="180%" height="180%">'
  '<feGaussianBlur stdDeviation="3"/></filter>')
a('</defs>')

a(f'<rect width="{W}" height="{H}" fill="url(#sky)"/>')

# --- etoiles -------------------------------------------------------------
for _ in range(340):
    x, y = R.uniform(0, W), R.uniform(0, HORIZON - 120)
    fade = 1.0 - (y / (HORIZON - 120)) * 0.75
    r = R.choice([0.7, 0.8, 1.0, 1.0, 1.3, 1.7])
    a(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="#8ff5e6" '
      f'fill-opacity="{R.uniform(0.10,0.55)*fade:.3f}"/>')

# --- lune ----------------------------------------------------------------
a(f'<circle cx="{MOON_X}" cy="{MOON_Y}" r="{MOON_R*2.6:.0f}" fill="url(#halo)"/>')
a(f'<circle cx="{MOON_X}" cy="{MOON_Y}" r="{MOON_R}" fill="{MOON}" fill-opacity="0.93"/>')
a(f'<g clip-path="url(#moonclip)" fill="#9fc4bd">')
for _ in range(26):                       # crateres
    ang, dist = R.uniform(0, 6.283), R.uniform(0, 1) ** 0.6 * MOON_R * 0.94
    cx, cy = MOON_X + math.cos(ang) * dist, MOON_Y + math.sin(ang) * dist
    cr = R.uniform(6, 46)
    a(f'<circle cx="{cx:.0f}" cy="{cy:.0f}" r="{cr:.0f}" fill-opacity="{R.uniform(0.10,0.30):.2f}"/>')
# terminateur : le bord bas-droit s'assombrit
a(f'<circle cx="{MOON_X+150}" cy="{MOON_Y+130}" r="{MOON_R*1.05:.0f}" fill="{BG1}" '
  f'fill-opacity="0.22" filter="url(#soft)"/>')
a('</g>')

# --- ville : 4 plans de profondeur --------------------------------------
def skyline(layer, base_y, hmin, hmax, wmin, wmax, gap, windows):
    col = CITY[layer]
    x = -60
    a(f'<g fill="{col}">')
    rects = []
    while x < W + 60:
        bw = R.uniform(wmin, wmax)
        bh = R.uniform(hmin, hmax)
        top = base_y - bh
        a(f'<rect x="{x:.0f}" y="{top:.0f}" width="{bw:.0f}" height="{bh+40:.0f}"/>')
        # antennes / chateaux d'eau
        if R.random() < 0.22:
            ax = x + bw * R.uniform(0.2, 0.8)
            a(f'<rect x="{ax:.0f}" y="{top-R.uniform(30,110):.0f}" width="4" '
              f'height="120"/>')
        rects.append((x, top, bw, bh))
        x += bw + R.uniform(0, gap)
    a('</g>')
    if not windows:
        return
    a('<g>')
    for (bx, top, bw, bh) in rects:
        cols = max(1, int(bw // 26))
        rows = max(1, int(bh // 34))
        for c in range(cols):
            for r_ in range(rows):
                if R.random() > windows:
                    continue
                wx = bx + 10 + c * 26
                wy = top + 16 + r_ * 34
                if wx > W or wy > base_y - 6:
                    continue
                col_n = R.choice(NEON)
                a(f'<rect x="{wx:.0f}" y="{wy:.0f}" width="{R.choice([5,6,9])}" '
                  f'height="{R.choice([4,7,11])}" fill="{col_n}" '
                  f'fill-opacity="{R.uniform(0.25,0.95):.2f}"/>')
    a('</g>')

skyline(3, HORIZON - 108, 200, 560, 70, 190, 34, 0.06)
skyline(2, HORIZON -  45, 162, 470, 60, 165, 26, 0.10)
skyline(1, HORIZON +  27, 135, 380, 55, 150, 20, 0.14)
skyline(0, HORIZON +  99, 108, 300, 50, 140, 14, 0.17)

# nappe de lumiere crimson au-dessus de la ville
a(f'<rect x="0" y="{HORIZON-470}" width="{W}" height="580" fill="url(#citylight)"/>')

# --- toit au premier plan ------------------------------------------------
ROOF = 1216
a(f'<rect x="0" y="{ROOF}" width="{W}" height="{H-ROOF}" fill="#010000"/>')
a(f'<rect x="0" y="{ROOF-6}" width="{W}" height="6" fill="#c5003c" fill-opacity="0.20"/>')
# garde-corps
a('<g stroke="#0b0206" stroke-width="5" fill="none">')
a(f'<path d="M0,{ROOF-64} L{W},{ROOF-64}"/>')
a(f'<path d="M0,{ROOF-30} L{W},{ROOF-30}"/>')
for x in range(-20, W + 40, 96):
    a(f'<path d="M{x},{ROOF-70} L{x},{ROOF+4}"/>')
a('</g>')
# antennes de toit
for (bx, bh) in [(210, 225), (2340, 171), (2160, 108)]:
    a(f'<rect x="{bx}" y="{ROOF-bh}" width="6" height="{bh}" fill="#020001"/>')
    a(f'<circle cx="{bx+3}" cy="{ROOF-bh}" r="5" fill="#c5003c" fill-opacity="0.8"/>')
# bloc technique
a(f'<rect x="1980" y="{ROOF-135}" width="230" height="135" fill="#020001"/>')

# reflet mouille du toit
a(f'<linearGradient id="wet" x1="0" y1="0" x2="0" y2="1">'
  f'<stop offset="0%" stop-color="#c5003c" stop-opacity="0.22"/>'
  f'<stop offset="100%" stop-color="#c5003c" stop-opacity="0"/></linearGradient>')
a(f'<rect x="0" y="{ROOF}" width="{W}" height="150" fill="url(#wet)"/>')
for _ in range(90):
    x = R.uniform(0, W); L = R.uniform(20, 110)
    a(f'<rect x="{x:.0f}" y="{ROOF+R.uniform(4,120):.0f}" width="{R.uniform(1,3):.1f}" '
      f'height="{L:.0f}" fill="{R.choice(NEON)}" fill-opacity="{R.uniform(0.04,0.16):.3f}"/>')

# vehicules volants : trainees lumineuses
for (vx, vy, vl, vc) in [(430, 468, 190, "#55ead4"), (1180, 360, 130, "#f3e600"),
                          (2210, 747, 240, "#ff2a5a"), (860, 837, 100, "#8ff5e6")]:
    a(f'<rect x="{vx}" y="{vy}" width="{vl}" height="2.2" fill="{vc}" fill-opacity="0.30"/>')
    a(f'<circle cx="{vx+vl}" cy="{vy+1}" r="3.4" fill="{vc}" fill-opacity="0.80"/>')

# --- la silhouette -------------------------------------------------------
FX, FY, FS = 700, 750, 1.55          # pieds a ROOF, taille ~600px
tx = FX
ty = ROOF - 260 * FS
# lueur d'ambiance derriere la figure
a(f'<ellipse cx="{tx+50*FS:.0f}" cy="{ROOF-20}" rx="165" ry="30" fill="#c5003c" '
  f'fill-opacity="0.10" filter="url(#soft)"/>')
# liseret lunaire : copie decalee, tres pale, derriere
a(figure_svg("#8ff5e6", f"translate({tx-7},{ty-4}) scale({FS})", 0.22))
a(figure_svg("#c5003c", f"translate({tx+6},{ty+3}) scale({FS})", 0.16))
a(figure_svg("#000000", f"translate({tx},{ty}) scale({FS})", 0.97))

# --- pluie ---------------------------------------------------------------
a('<g stroke="#8ff5e6" stroke-width="1.1" stroke-linecap="round">')
for _ in range(620):
    x, y = R.uniform(-100, W), R.uniform(0, H)
    L = R.uniform(26, 84)
    a(f'<path d="M{x:.0f},{y:.0f} l{L*0.22:.0f},{L:.0f}" '
      f'stroke-opacity="{R.uniform(0.03,0.13):.3f}"/>')
a('</g>')

# --- HUD discret ---------------------------------------------------------
F = 'CaskaydiaMono Nerd Font, monospace'
a(f'<g font-family="{F}" fill="#c5003c" fill-opacity="0.40" font-size="21" '
  f'letter-spacing="5">')
a(f'<text x="96" y="118">// NETRUNNER</text>')
a(f'<text x="96" y="150" fill="#55ead4" fill-opacity="0.30">LUNA · 384 400 KM</text>')
a('</g>')
a(f'<g font-family="{F}" fill="#55ead4" fill-opacity="0.22" font-size="18" '
  f'letter-spacing="4" text-anchor="end">')
a(f'<text x="{W-96}" y="{H-84}">ALT 0x1F4 · WIND 06</text>')
a(f'<text x="{W-96}" y="{H-56}">SIGNAL ▁▂▄▆█ STABLE</text>')
a('</g>')
a(f'<rect x="96" y="82" width="3" height="82" fill="#c5003c" fill-opacity="0.55"/>')

a('</svg>')
open("4-moonshot.svg", "w").write("\n".join(o))
print("ok")
