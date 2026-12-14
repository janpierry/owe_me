"""Draws the OweMe app icon and renders the masters flutter_launcher_icons uses.

The mark is an italic "Om": the white O lets out a green arrow going up
("Me deve") and the white m ends in an orange arrow going down ("Eu devo"),
on the dark `tinta` background. It was chosen over ten rounds of concepts
(see docs/design/proposta.md, section 4.5).

Run from the repo root:

    python3 docs/design/icone/gen_icon.py
    dart run flutter_launcher_icons

The first command writes the SVGs and the 1024 px PNGs to assets/icon/ (it
renders them with headless Google Chrome); the second turns the PNGs into the
iOS and Android icon files.
"""
import math
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[3]
OUT = ROOT / 'assets' / 'icon'
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'

TINTA = '#1D1B18'     # background (tinta, light theme)
BRANCO = '#F3F0EA'    # letters (tinta, dark theme)
VERDE = '#6BCB8B'     # aFavor, dark theme: "Me deve", the arrow going up
LARANJA = '#FB923C'   # contra, dark theme: "Eu devo", the arrow going down

# Geometry, in the drawing's own units (the O is centred on 0, 0).
SLANT = 14            # italic angle, degrees
K = 1.2               # the O is 20% bigger than the m
STROKE = 74
UP = -212             # how far the green arrow rises (scaled by K)
DOWN = 748            # where the orange arrow ends, in the m's units
SCALE = 0.8776        # drawing units to icon pixels, in the full icon
SAFE_RADIUS = 300     # Android: the mark stays inside this circle (of 512)


def _head(x, y, angle, color, width, arm):
    """An open arrowhead with its tip at (x, y), pointing along `angle`."""
    pts = []
    for side in (-45, 45):
        a = math.radians(angle + 180 + side)
        pts.append((x + arm * math.cos(a), y + arm * math.sin(a)))
    (x1, y1), (x2, y2) = pts
    return (f'<path d="M{x1:.1f} {y1:.1f} L{x:.1f} {y:.1f} L{x2:.1f} {y2:.1f}" '
            f'fill="none" stroke="{color}" stroke-width="{width:.1f}" '
            f'stroke-linecap="round" stroke-linejoin="round"/>')


def _geometry():
    t = math.tan(math.radians(SLANT))
    m_dx, m_dy = 112 * K, 48 * K
    tx, ty = m_dx - 616, m_dy - 448          # moves the m next to the O
    rx, ry = 124 * K, 130 * K
    half = STROKE / 2
    arrow_x, arrow_tip = 900 + tx, DOWN + ty
    left, right = -rx - half, arrow_x + 80
    top, bottom = UP * K - half, arrow_tip + 40
    cx, cy = (left + right) / 2, (top + bottom) / 2
    pts = [((rx + half) * math.cos(a / 36 * math.pi), (ry + half) * math.sin(a / 36 * math.pi))
           for a in range(72)]
    pts += [(208 * K + dx, UP * K + dy) for dx in (-80, 80) for dy in (-40, 60)]
    pts += [(arrow_x + dx, arrow_tip + 40) for dx in (-80, 80)]
    pts += [(616 + tx - half, 448 + ty - half), (900 + tx + half, 448 + ty - half),
            (616 + tx - half, 702 + ty + half)]
    slanted = [((x - cx) - t * (y - cy), y - cy) for x, y in pts]
    xs, ys = [p[0] for p in slanted], [p[1] for p in slanted]
    bx, by = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    reach = max(math.hypot(x - bx, y - by) for x, y in slanted)
    return dict(t=t, tx=tx, ty=ty, rx=rx, ry=ry, cx=cx, cy=cy, bx=bx, by=by,
                arrow_x=arrow_x, arrow_tip=arrow_tip, reach=reach)


def mark(scale, o=BRANCO, up=VERDE, m=BRANCO, down=LARANJA, background=None):
    """The icon as an SVG document. `background=None` leaves it transparent.
    Where the m crosses the O, the O is cut by a gap (a mask, so it works on
    any background)."""
    g = _geometry()
    t, tx, ty = g['t'], g['tx'], g['ty']
    ox, oy = 512 - g['bx'] * scale, 512 - g['by'] * scale

    def screen(x, y):
        return (ox + scale * ((x - g['cx']) - t * (y - g['cy'])),
                oy + scale * (y - g['cy']))

    def k(x, y):
        return f'{x * K:.0f} {y * K:.0f}'
    rising = (f'M {k(95, -84)} C {k(140, -92)}, {k(188, -90)}, {k(200, -110)} '
              f'C {k(206, -120)}, {k(208, -140)}, {k(208, -160)} L {k(208, UP + 12)}')
    m_left = ('M 616 702 L 616 560 M 616 560 C 620 482, 668 448, 708 448 '
              'C 748 448, 758 488, 758 540 L 758 702')
    m_full = m_left + ' M 758 560 C 762 482, 810 448, 850 448 C 890 448, 900 488, 900 540'
    up_deg = math.degrees(math.atan2(-1, t))
    down_deg = math.degrees(math.atan2(1, -t))
    gx, gy = screen(208 * K, UP * K)
    dx, dy = screen(g['arrow_x'], g['arrow_tip'])
    arm = 66 * STROKE / 64
    bg = f'<rect width="1024" height="1024" fill="{background}"/>' if background else ''
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  {bg}
  <g transform="translate({ox:.1f} {oy:.1f}) skewX({-SLANT}) scale({scale:.4f}) translate({-g['cx']:.1f} {-g['cy']:.1f})"
     fill="none" stroke-linecap="round" stroke-linejoin="round" stroke-width="{STROKE}">
    <mask id="gap" maskUnits="userSpaceOnUse" x="-3000" y="-3000" width="6000" height="6000">
      <rect x="-3000" y="-3000" width="6000" height="6000" fill="white"/>
      <path transform="translate({tx:.1f} {ty:.1f})" stroke="black" stroke-width="{STROKE + 40}" d="{m_left}"/>
    </mask>
    <path stroke="{up}" d="{rising}"/>
    <ellipse cx="0" cy="0" rx="{g['rx']:.1f}" ry="{g['ry']:.1f}" stroke="{o}" mask="url(#gap)"/>
    <path transform="translate({tx:.1f} {ty:.1f})" stroke="{m}" d="{m_full}"/>
    <path stroke="{down}" d="M {g['arrow_x']:.1f} {540 + ty:.1f} L {g['arrow_x']:.1f} {g['arrow_tip'] - 10:.1f}"/>
  </g>
  {_head(gx, gy, up_deg, up, STROKE * scale, arm * scale)}
  {_head(dx, dy, down_deg, down, STROKE * scale, arm * scale)}
</svg>
'''


def render(svg_path, png_path):
    """Renders a 1024 px SVG to PNG with headless Chrome, keeping transparency."""
    with tempfile.TemporaryDirectory() as tmp:
        page = pathlib.Path(tmp) / 'page.html'
        page.write_text('<html><body style="margin:0;background:transparent">'
                        f'<img src="{svg_path.as_uri()}" width="1024" height="1024" '
                        'style="display:block"></body></html>')
        subprocess.run([CHROME, '--headless', '--disable-gpu', '--hide-scrollbars',
                        '--force-device-scale-factor=1', '--default-background-color=00000000',
                        '--window-size=1024,1024', f'--screenshot={png_path}', page.as_uri()],
                       check=True, capture_output=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # Android adaptive icons show only a circle in the middle of the layer
    # (66 of 108 dp): shrink the mark until its farthest point fits.
    safe = SAFE_RADIUS / _geometry()['reach']
    icons = {
        # iOS and legacy Android: the full icon, opaque.
        'app_icon': mark(SCALE, background=TINTA),
        # iOS 18 dark home screen: the system draws the background.
        'app_icon_dark': mark(SCALE),
        # iOS 18 tinted home screen: flutter_launcher_icons makes it grayscale.
        'app_icon_tinted': mark(SCALE),
        # Android adaptive icon: the mark alone, inside the safe circle; the
        # background colour is set in flutter_launcher_icons.yaml.
        'app_icon_foreground': mark(safe),
        # Android 13+ themed icons: one colour, the system tints it.
        'app_icon_monochrome': mark(safe, o='#FFFFFF', up='#FFFFFF', m='#FFFFFF',
                                    down='#FFFFFF'),
    }
    for name, svg in icons.items():
        svg_path = OUT / f'{name}.svg'
        svg_path.write_text(svg)
        render(svg_path, OUT / f'{name}.png')
        print(OUT / f'{name}.png')


if __name__ == '__main__':
    main()
