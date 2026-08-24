import random, math
from figure import paths_svg, REACHING, WIRE_HAND

W, H = 2560, 1440
R = random.Random(3141)
F = 'CaskaydiaMono Nerd Font, monospace'

VPX, VPY, HORIZ = 1420, 810, 851          # point de fuite / horizon du sol
FS, FX, FEET = 1.85, 300, 1197            # echelle / x / y des pieds
FTOP = FEET - 260 * FS
HX = FX + WIRE_HAND[0] * FS               # sortie du fil
HY = FTOP + WIRE_HAND[1] * FS

# --- le fouet : chaine de beziers cubiques -------------------------------
SEGS = [
    ((HX, HY),   (820, 423),  (1240, 225), (1660, 270)),
    ((1660, 270),(2080, 315), (2400, 576), (2320, 864)),
    ((2320, 864),(2245,1120), (1810,1210), (1505,1062)),
    ((1505,1062),(1290, 957), (1288, 803), (1432, 731)),
]

def bez(p0, p1, p2, p3, t):
    u = 1 - t
    return (u*u*u*p0[0] + 3*u*u*t*p1[0] + 3*u*t*t*p2[0] + t*t*t*p3[0],
            u*u*u*p0[1] + 3*u*u*t*p1[1] + 3*u*t*t*p2[1] + t*t*t*p3[1])

def bez_d(p0, p1, p2, p3, t):
    u = 1 - t
    return (3*u*u*(p1[0]-p0[0]) + 6*u*t*(p2[0]-p1[0]) + 3*t*t*(p3[0]-p2[0]),
            3*u*u*(p1[1]-p0[1]) + 6*u*t*(p2[1]-p1[1]) + 3*t*t*(p3[1]-p2[1]))

WIRE_D = "M %.0f,%.0f " % SEGS[0][0] + " ".join(
    "C %.0f,%.0f %.0f,%.0f %.0f,%.0f" % (s[1][0], s[1][1], s[2][0], s[2][1],
                                          s[3][0], s[3][1]) for s in SEGS)

def sample(n):
    out = []
    for i in range(n):
        g = i / (n - 1) * len(SEGS)
        k = min(int(g), len(SEGS) - 1)
        t = g - k
        p = bez(*SEGS[k], t)
        d = bez_d(*SEGS[k], t)
        m = math.hypot(*d) or 1.0
        out.append((p, (d[0]/m, d[1]/m), i/(n-1)))
    return out

o = []
a = o.append
a(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">')
a('<defs>')
a('<radialGradient id="bg" cx="0.42" cy="0.52" r="0.78">'
  '<stop offset="0%" stop-color="#22060e"/>'
  '<stop offset="55%" stop-color="#0d0206"/>'
  '<stop offset="100%" stop-color="#040001"/></radialGradient>')
a('<radialGradient id="rim"><stop offset="0%" stop-color="#c5003c" stop-opacity="0.55"/>'
  '<stop offset="100%" stop-color="#c5003c" stop-opacity="0"/></radialGradient>')
a('<radialGradient id="cyanpool"><stop offset="0%" stop-color="#55ead4" stop-opacity="0.30"/>'
  '<stop offset="100%" stop-color="#55ead4" stop-opacity="0"/></radialGradient>')
a('<filter id="b30" x="-50%" y="-50%" width="200%" height="200%">'
  '<feGaussianBlur stdDeviation="30"/></filter>')
a('<filter id="b10" x="-50%" y="-50%" width="200%" height="200%">'
  '<feGaussianBlur stdDeviation="10"/></filter>')
a('<filter id="b3" x="-50%" y="-50%" width="200%" height="200%">'
  '<feGaussianBlur stdDeviation="3"/></filter>')
a(f'<clipPath id="floor"><rect x="0" y="{HORIZ}" width="{W}" height="{H-HORIZ}"/></clipPath>')
a('</defs>')
a(f'<rect width="{W}" height="{H}" fill="url(#bg)"/>')

# --- sol : grille en perspective ----------------------------------------
a('<g stroke="#c5003c" fill="none" stroke-width="1.6" clip-path="url(#floor)">')
for i in range(-30, 31):                      # fuyantes
    x_bottom = VPX + i * 190
    a(f'<path d="M{VPX},{VPY} L{x_bottom},{H+40}" stroke-opacity="0.10"/>')
y, step = HORIZ, 7.0
while y < H + 60:                             # transversales
    op = 0.05 + 0.16 * min(1.0, (y - HORIZ) / 640.0)
    a(f'<path d="M0,{y:.0f} L{W},{y:.0f}" stroke-opacity="{op:.3f}"/>')
    step *= 1.155
    y += step
a('</g>')
a(f'<rect x="0" y="{HORIZ-90}" width="{W}" height="150" fill="#040001" '
  f'fill-opacity="0.75" filter="url(#b30)"/>')

# --- blocs de donnees flottants, tranches par le fil ---------------------
for _ in range(10):
    bx, by = R.uniform(120, W - 220), R.uniform(160, 1116)
    bw, bh = R.uniform(60, 210), R.uniform(30, 110)
    a(f'<rect x="{bx:.0f}" y="{by:.0f}" width="{bw:.0f}" height="{bh:.0f}" '
      f'fill="#c5003c" fill-opacity="{R.uniform(0.02,0.05):.3f}" '
      f'stroke="#c5003c" stroke-opacity="{R.uniform(0.06,0.15):.2f}" stroke-width="1.4"/>')
    if R.random() < 0.55:                     # trait de coupe
        cy = by + bh * R.uniform(0.3, 0.7)
        a(f'<path d="M{bx:.0f},{cy:.0f} L{bx+bw:.0f},{cy-R.uniform(4,14):.0f}" '
          f'stroke="#ff2a5a" stroke-opacity="0.32" stroke-width="1.4"/>')

# --- lueurs d'ambiance ---------------------------------------------------
a(f'<ellipse cx="{FX+100*FS:.0f}" cy="{FEET-144}" rx="470" ry="425" fill="url(#rim)" '
  f'opacity="0.45"/>')
a(f'<circle cx="{HX:.0f}" cy="{HY:.0f}" r="420" fill="url(#cyanpool)"/>')

# --- le monowire ---------------------------------------------------------
a(f'<path d="{WIRE_D}" fill="none" stroke="#55ead4" stroke-opacity="0.16" '
  f'stroke-width="34" filter="url(#b30)"/>')
a(f'<path d="{WIRE_D}" fill="none" stroke="#8ff5e6" stroke-opacity="0.34" '
  f'stroke-width="9" filter="url(#b10)"/>')
pts = sample(320)
a('<g stroke="#e8fffb" stroke-linecap="round" fill="none">')
for i in range(len(pts) - 1):
    (p, _, u), (q, _, _) = pts[i], pts[i + 1]
    w = 0.45 + 3.0 * (1.0 - u) ** 1.35
    a(f'<path d="M{p[0]:.1f},{p[1]:.1f} L{q[0]:.1f},{q[1]:.1f}" stroke-width="{w:.2f}" '
      f'stroke-opacity="{0.55 + 0.42 * (1.0 - u):.2f}"/>')
a('</g>')
# micro-barbes perpendiculaires (le fil vibre)
a('<g stroke="#8ff5e6" stroke-width="1.1">')
for (p, d, u) in pts:
    if R.random() > 0.30:
        continue
    n = (-d[1], d[0])
    L = R.uniform(4, 26) * (0.35 + 0.65 * math.sin(math.pi * u))
    sgn = R.choice([-1, 1])
    a(f'<path d="M{p[0]:.0f},{p[1]:.0f} l{n[0]*L*sgn:.1f},{n[1]*L*sgn:.1f}" '
      f'stroke-opacity="{R.uniform(0.12,0.45):.2f}"/>')
a('</g>')
# etincelles
for (p, d, u) in pts:
    if R.random() > 0.16:
        continue
    n = (-d[1], d[0])
    off = R.gauss(0, 26)
    x, y2 = p[0] + n[0]*off + R.gauss(0, 9), p[1] + n[1]*off + R.gauss(0, 9)
    r = R.uniform(1.0, 3.4)
    col = R.choice(["#8ff5e6", "#55ead4", "#e8fffb", "#f3e600"])
    a(f'<circle cx="{x:.0f}" cy="{y2:.0f}" r="{r:.1f}" fill="{col}" '
      f'fill-opacity="{R.uniform(0.20,0.90):.2f}"/>')
# noeuds lumineux
for u in (0.13, 0.34, 0.58, 0.79, 0.94):
    i = int(u * (len(pts) - 1))
    p = pts[i][0]
    a(f'<circle cx="{p[0]:.0f}" cy="{p[1]:.0f}" r="16" fill="#8ff5e6" '
      f'fill-opacity="0.22" filter="url(#b3)"/>')
    a(f'<circle cx="{p[0]:.0f}" cy="{p[1]:.0f}" r="3.4" fill="#e8fffb"/>')

# reflet diffus du fil sur le sol
a(f'<g clip-path="url(#floor)" filter="url(#b30)">')
a(f'<path d="{WIRE_D}" fill="none" stroke="#55ead4" stroke-opacity="0.10" '
  f'stroke-width="26" transform="translate(0,{2*HORIZ}) scale(1,-1)"/>')
a('</g>')

# --- traces de coupe dans le vide ---------------------------------------
a('<g stroke-linecap="round">')
for _ in range(6):
    x, y2 = R.uniform(300, W - 200), R.uniform(180, 1260)
    ang = R.uniform(-0.9, -0.2)
    L = R.uniform(120, 420)
    dx, dy = math.cos(ang) * L, math.sin(ang) * L
    a(f'<path d="M{x:.0f},{y2:.0f} l{dx:.0f},{dy:.0f}" stroke="#ff2a5a" '
      f'stroke-opacity="{R.uniform(0.06,0.18):.3f}" stroke-width="2.4"/>')
a('</g>')

# --- la silhouette -------------------------------------------------------
T = f"translate({FX},{FTOP:.0f}) scale({FS})"
a(paths_svg(REACHING, "#8ff5e6", f"translate({FX-6},{FTOP-4:.0f}) scale({FS})", 0.30))
a(paths_svg(REACHING, "#c5003c", f"translate({FX+7},{FTOP+4:.0f}) scale({FS})", 0.22))
a(paths_svg(REACHING, "#000000", T, 0.98))
# ombre portee au sol
a(f'<ellipse cx="{FX+50*FS:.0f}" cy="{FEET+8}" rx="{60*FS:.0f}" ry="16" '
  f'fill="#000000" fill-opacity="0.7" filter="url(#b10)"/>')

# --- HUD -----------------------------------------------------------------
a(f'<g font-family="{F}" letter-spacing="5">')
a(f'<text x="96" y="120" font-size="22" fill="#c5003c" fill-opacity="0.55">// MONOWIRE</text>')
a(f'<text x="96" y="154" font-size="18" fill="#55ead4" fill-opacity="0.34">'
  f'SUBDERMAL GRIP · 98%</text>')
a(f'<text x="96" y="182" font-size="18" fill="#55ead4" fill-opacity="0.22">'
  f'TENSION 0x3E8 · ARC 412°</text>')
a(f'<text x="{W-96}" y="{H-58}" font-size="18" fill="#c5003c" fill-opacity="0.34" '
  f'text-anchor="end">QUICKHACK QUEUE ▸ 3</text>')
a('</g>')
a('<rect x="96" y="86" width="3" height="110" fill="#c5003c" fill-opacity="0.6"/>')

a('</svg>')
open("5-monowire.svg", "w").write("\n".join(o))
print("ok")
