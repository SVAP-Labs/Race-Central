"""Draws docs/agents-office.svg (README, "Claude Code agents"): the agents of
.claude/agents/ as an isometric race paddock. Run again after adding, renaming
or removing an agent (names, colours and places are under "scene"):

    python tool/draw_agents_office.py
"""
import math
import sys

K, Z = 30.0, 34.0            # px per floor unit (half width), px per height unit
OX, OY = 500.0, 172.0        # screen position of the back corner
W, H = 1240, 800
XM, YM, WALL = 24.0, 15.0, 4.2
out = []


def P(x, y, z=0.0):
    return OX + (x - y) * K, OY + (x + y) * K / 2 - z * Z


def f(v):
    return f'{v:.1f}'.rstrip('0').rstrip('.')


def poly(pts, fill, extra=''):
    d = ' '.join(f'{f(a)},{f(b)}' for a, b in pts)
    out.append(f'<polygon points="{d}" fill="{fill}"{(" " + extra) if extra else ""}/>')


def shade(c, m):
    c = c.lstrip('#')
    rgb = [int(c[i:i + 2], 16) for i in (0, 2, 4)]
    rgb = [round(v + (255 - v) * (m - 1)) if m > 1 else round(v * m) for v in rgb]
    return '#%02x%02x%02x' % tuple(min(255, max(0, v)) for v in rgb)


def floor(x0, y0, x1, y1, c, z=0.0, extra=''):
    poly([P(x0, y0, z), P(x1, y0, z), P(x1, y1, z), P(x0, y1, z)], c, extra)


def face_x(x, y0, y1, z0, z1, c, extra=''):       # faces right (+x)
    poly([P(x, y0, z1), P(x, y1, z1), P(x, y1, z0), P(x, y0, z0)], c, extra)


def face_y(y, x0, x1, z0, z1, c, extra=''):       # faces left (+y)
    poly([P(x0, y, z1), P(x1, y, z1), P(x1, y, z0), P(x0, y, z0)], c, extra)


def box(x, y, z, dx, dy, dz, c, top=1.18, left=0.92, right=0.72):
    face_x(x + dx, y, y + dy, z, z + dz, shade(c, right))
    face_y(y + dy, x, x + dx, z, z + dz, shade(c, left))
    floor(x, y, x + dx, y + dy, shade(c, top), z + dz)


def cyl(x, y, z, r, h, c, top=1.2):
    sx, sy = P(x, y, z)
    rx, ry, hp = r * K * 1.414, r * K * 0.707, h * Z
    out.append(f'<path d="M{f(sx-rx)} {f(sy-hp)}V{f(sy)}A{f(rx)} {f(ry)} 0 0 0 {f(sx+rx)} {f(sy)}V{f(sy-hp)}Z" fill="{shade(c, .82)}"/>')
    out.append(f'<ellipse cx="{f(sx)}" cy="{f(sy-hp)}" rx="{f(rx)}" ry="{f(ry)}" fill="{shade(c, top)}"/>')


def disc_y(cx, y, cz, r, c, n=22):                 # wheel side, faces +y
    poly([P(cx + r * math.cos(t), y, cz + r * math.sin(t) * K * 1.118 / Z)
          for t in (2 * math.pi * i / n for i in range(n))], c)


def wheel(cx, y, r, w):
    for i in range(6):
        disc_y(cx, y + w * i / 6, r * 1.0, r, '#15171c')
    disc_y(cx, y + w, r, r, '#23262e')
    disc_y(cx, y + w, r, r * 0.52, '#c9ced8')
    disc_y(cx, y + w, r, r * 0.2, '#23262e')


def floor_text(x, y, s, size=25, c='#1b2430', op=0.62):
    sx, sy = P(x, y)
    out.append(f'<text transform="matrix(1 .5 -1 .5 {f(sx)} {f(sy)})" font-size="{size}" font-weight="700" fill="{c}" fill-opacity="{op}">{s}</text>')


def shadow(x, y, rx=0.8, ry=0.8):
    sx, sy = P(x, y)
    out.append(f'<ellipse cx="{f(sx)}" cy="{f(sy)}" rx="{f(rx*K*1.414)}" ry="{f(ry*K*.707)}" fill="#000" fill-opacity=".13"/>')


# ---------------------------------------------------------------- figures
def desk(x, y, wood='#c98f4e', mug='#0a47a2'):
    poly([P(x + .1, y + .1), P(x + 1.75, y + .1), P(x + 1.75, y + 2.75), P(x + .1, y + 2.75)], '#000', 'fill-opacity=".1"')
    box(x + .08, y + .1, 0, 1.08, .3, .95, '#6b7280')
    box(x + .08, y + 2.05, 0, 1.08, .3, .95, '#6b7280')
    box(x, y, .95, 1.25, 2.45, .13, wood)
    # papers
    floor(x + .35, y + .25, x + .95, y + .8, '#ffffff', 1.1)
    floor(x + .42, y + .2, x + 1.02, y + .75, '#eef1f6', 1.13)
    # laptop, screen towards the robot
    floor(x + .22, y + 1.0, x + .72, y + 1.72, '#4b5563', 1.1)
    box(x + .72, y + .98, 1.08, .07, .76, .5, '#2b303b')
    disc = P(x + .795, y + 1.36, 1.34)
    out.append(f'<circle cx="{f(disc[0])}" cy="{f(disc[1])}" r="2.6" fill="#ffd700"/>')
    cyl(x + .85, y + 2.12, 1.08, .11, .2, mug)


def chair(x, y, c='#2b303b'):
    cyl(x + .3, y + .4, 0, .3, .08, c)
    cyl(x + .3, y + .4, .08, .06, .4, c)
    box(x - .22, y + .02, .5, .14, .76, 1.05, c)
    box(x - .1, y + .02, .45, .72, .76, .12, c)


def arms(x, y, c):
    box(x + .5, y - .08, .98, .62, .17, .17, c)
    box(x + .5, y + .72, .98, .62, .17, .17, c)


def robot(x, y, c, headset=False, standing=False):
    if standing:
        shadow(x + .3, y + .4, .5, .5)
        box(x + .08, y + .1, 0, .3, .24, .6, '#8b93a3')
        box(x + .08, y + .46, 0, .3, .24, .6, '#8b93a3')
    else:
        chair(x, y)
    box(x, y + .06, .57, .58, .68, .82, c, top=1.25)
    face_x(x + .585, y + .24, y + .56, .92, 1.18, shade(c, 1.55))
    arms(x, y, '#d5dae3')
    box(x + .16, y + .28, 1.39, .26, .26, .1, '#8b93a3')
    box(x - .02, y + .02, 1.47, .66, .76, .64, '#eef1f6', top=1.4, left=.9, right=.82)
    face_x(x + .645, y + .1, y + .7, 1.63, 1.98, '#1d2430')
    for ey in (.25, .53):
        a, b = P(x + .65, y + ey, 1.81)
        out.append(f'<circle cx="{f(a)}" cy="{f(b)}" r="2.7" fill="#7de3ff"/>')
    if headset:
        a = [P(x + .3, y - .02, 1.75), P(x + .3, y + .02, 2.28), P(x + .3, y + .78, 2.28), P(x + .3, y + .84, 1.75)]
        d = f'M{f(a[0][0])} {f(a[0][1])}Q{f(a[1][0])} {f(a[1][1])} {f((a[1][0]+a[2][0])/2)} {f((a[1][1]+a[2][1])/2 - 2)}T{f(a[3][0])} {f(a[3][1])}'
        out.append(f'<path d="{d}" fill="none" stroke="#ffd700" stroke-width="3.4" stroke-linecap="round"/>')
        box(x + .16, y + .78, 1.6, .26, .1, .3, '#ffd700')


def driver(x, y):                                  # you: a person in race suit + helmet
    chair(x, y)
    box(x, y + .06, .57, .58, .68, .82, '#0a47a2', top=1.25)
    face_x(x + .585, y + .3, y + .5, .6, 1.39, '#ffd700')
    arms(x, y, '#0a47a2')
    box(x + 1.1, y - .08, .98, .14, .17, .17, '#e0a985')
    box(x + 1.1, y + .72, .98, .14, .17, .17, '#e0a985')
    hx, hy = P(x + .3, y + .4, 1.78)
    out.append(f'<g transform="translate({f(hx)} {f(hy)})">'
               '<path d="M-19 7C-21-15-9-21 1-21 13-21 20-12 19 2 19 11 14 16 6 17L-8 16C-15 15-18 12-19 7Z" fill="#ffd700"/>'
               '<path d="M-19 7C-21-15-9-21 1-21L3-21C-6-17-10-9-10 4L-8 16C-15 15-18 12-19 7Z" fill="#d9b400"/>'
               '<path d="M-3-21C-1-14-1-10-2-5L6-2C7-9 6-16 4-21Z" fill="#0a47a2"/>'
               '<path d="M0-6 18-3C19.500 1 19 5 17 8L1 6C-2 3-2-3 0-6Z" fill="#141a26"/>'
               '<path d="M4-3 12-1.800 9 3 3 2Z" fill="#7de3ff" fill-opacity=".75"/></g>')


labels = []


def tag(x, y, title, sub, c, ztop=2.12, ink='#fff', side='right', lift=14):
    """Queued; drawn last so nothing covers a name."""
    labels.append((x, y, title, sub, c, ztop, ink, side, lift))


def draw_tag(x, y, title, sub, c, ztop, ink, side, lift):
    sx, sy = P(x, y, ztop)
    w = max(len(title) * 9.0, len(sub) * 7.7) + 24
    h = 45
    top = sy - lift - h
    lx = {'right': sx - 26, 'left': sx + 18 - w, 'mid': sx - w / 2}[side]
    out.append(f'<g><path d="M{f(sx)} {f(sy)}V{f(top+h)}" stroke="{c}" stroke-width="3"/><circle cx="{f(sx)}" cy="{f(sy)}" r="4.500" fill="{c}"/>'
               f'<path d="M{f(sx-7)} {f(top+h-1)}h14l-7 8z" fill="{c}"/>'
               f'<rect x="{f(lx)}" y="{f(top)}" width="{f(w)}" height="{h}" rx="6" fill="{c}"/>'
               f'<text x="{f(lx+12)}" y="{f(top+19)}" font-size="16.500" font-weight="700" fill="{ink}">{title}</text>'
               f'<text x="{f(lx+12)}" y="{f(top+36.5)}" font-size="14" fill="{ink}">{sub}</text></g>')


badges = []


def flow(pts, n, at):
    """Dashed arrow on the floor through [pts]; numbered badge at [at]."""
    s = [P(*p) for p in pts]
    (x0, y0), (x1, y1) = pts[-2], pts[-1]
    L = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / L, (y1 - y0) / L
    s[-1] = P(x1 - ux * .35, y1 - uy * .35)
    d = 'M' + 'L'.join(f'{f(a)} {f(b)}' for a, b in s)
    out.append(f'<path class="flow" d="{d}"/>')
    poly([P(x1, y1), P(x1 - ux * .75 - uy * .38, y1 - uy * .75 + ux * .38),
          P(x1 - ux * .75 + uy * .38, y1 - uy * .75 - ux * .38)], '#0a47a2')
    if n:
        badges.append((n, at))


# ---------------------------------------------------------------- building
def building():
    # slab
    face_y(YM, 0, XM, -.55, 0, '#8b8f98')
    face_x(XM, 0, YM, -.55, 0, '#6d717b')
    # floors
    floor(0, 0, XM, YM, '#c9ced6')
    floor(0, 0, 10.4, 5.4, '#bcd3f7')              # paddock
    floor(10.4, 0, XM, 5.4, '#dcdad2')             # garage
    floor(0, 5.4, XM, 7.4, '#8d939e')              # pit lane
    floor(0, 7.4, 5, YM, '#d9c9f0')                # records
    floor(5, 7.4, 11.4, YM, '#fbe08a')             # scrutiny
    floor(11.4, 7.4, 18.4, YM, '#f8c3a4')          # race control
    floor(18.4, 7.4, XM, YM, '#bfe3c8')            # test lab
    # pit lane markings
    for y in (5.52, 7.2):
        floor(0, y, XM, y + .08, '#ffffff', 0, 'fill-opacity=".8"')
    s = .28
    for i in range(3):                             # start / finish line
        for j in range(6):
            floor(1.6 + i * s, 5.62 + j * s * .93, 1.6 + (i + 1) * s, 5.62 + (j + 1) * s * .93,
                  '#ffffff' if (i + j) % 2 else '#1b2430')
    # back walls
    face_x(0, 0, YM, 0, WALL, '#e9e2d2')
    face_y(0, 0, XM, 0, WALL, '#dedcd6')
    face_x(0, 0, YM, 0, .3, '#0a47a2')
    face_y(0, 0, XM, 0, .3, '#093d8c')
    t = .22
    poly([P(0, 0, WALL), P(0, YM, WALL), P(-t, YM, WALL), P(-t, -t, WALL), P(XM, -t, WALL), P(XM, 0, WALL)], '#ffffff', 'stroke="#c4c8d0" stroke-width=".8"')
    face_y(YM, -t, 0, -.55, WALL, '#b9b3a4')
    face_x(XM, -t, 0, -.55, WALL, '#a9a79f')


def wall_decor():
    # left wall: clock, trophy shelf
    cx, cy = P(0, 13.4, 2.95)
    out.append(f'<g transform="translate({f(cx)} {f(cy)}) skewY(-26.6)"><ellipse rx="17" ry="20" fill="#1b2430"/><ellipse rx="13.500" ry="16.500" fill="#fff"/><path d="M0-10V0L7 5" fill="none" stroke="#1b2430" stroke-width="2.600" stroke-linecap="round"/></g>')
    # track map on the left wall, paddock side
    face_x(.02, 2.0, 5.7, 1.95, 3.85, '#1b2430')
    face_x(.03, 2.1, 5.6, 2.03, 3.77, '#ffffff')
    a, b = P(.04, 5.4, 2.15)
    out.append(f'<g transform="matrix(1 -.5 0 1 {f(a)} {f(b)})"><path d="M8-14C8-40 26-50 42-44S58-22 72-30 92-44 90-22 70-2 52-10 34-22 26-12 8 0 8-14Z" fill="none" stroke="#1b2430" stroke-width="7" stroke-linejoin="round"/><path d="M8-14C8-40 26-50 42-44S58-22 72-30 92-44 90-22 70-2 52-10 34-22 26-12 8 0 8-14Z" fill="none" stroke="#ffd700" stroke-width="1.800" stroke-dasharray="5 4"/></g>')
    # right wall, paddock: pennants in the representatives' colours
    for i, c in enumerate(('#3f6b10', '#0b6e5b', '#b23a0a')):
        x = 5.6 + i * 1.45
        poly([P(x, .02, 3.95), P(x + 1.0, .02, 3.95), P(x + 1.0, .02, 3.1), P(x + .5, .02, 2.8), P(x, .02, 3.1)], c)
        poly([P(x, .02, 3.95), P(x + 1.0, .02, 3.95), P(x + 1.0, .02, 3.77), P(x, .02, 3.77)], '#ffd700')
    # garage wall: palette, then web / Android / iPhone screens
    face_y(.02, 11.2, 13.9, 2.35, 3.8, '#1b2430')
    face_y(.03, 11.3, 13.8, 2.42, 3.73, '#ffffff')
    for i, c in enumerate(('#ffd700', '#0a47a2', '#4caf50', '#d50000')):
        face_y(.04, 11.5 + i * .57, 11.96 + i * .57, 2.65, 3.5, c)
    face_y(.02, 15.1, 18.2, 2.3, 3.85, '#1b2430')
    face_y(.03, 15.2, 18.1, 2.4, 3.77, '#0e2f66')
    a, b = P(15.35, .04, 3.45)
    for i, (w, c) in enumerate(((40, '#ffd700'), (58, '#7de3ff'), (30, '#ffffff'), (50, '#ffd700'))):
        out.append(f'<path d="M{f(a + (12 if i in (1, 2) else 0))} {f(b + i * 9 + (6 if i in (1, 2) else 0))}l{w} {w/2:.1f}" stroke="{c}" stroke-width="3" stroke-linecap="round"/>')
    face_y(.02, 19.5, 21.4, 2.5, 3.8, '#1b2430')   # web
    face_y(.03, 19.6, 21.3, 2.6, 3.72, '#7db7ff')
    face_y(.04, 19.6, 21.3, 3.52, 3.72, '#0a47a2')
    for x, c in ((21.85, '#4caf50'), (22.75, '#eef1f6')):
        face_y(.02, x, x + .62, 2.5, 3.8, '#1b2430')
        face_y(.03, x + .07, x + .55, 2.62, 3.7, c)


def low_walls_back():
    c = '#f3f1ec'
    box(10.3, 0.02, 0, .2, 3.6, .55, c)


def low_wall_front(x):
    box(x - .1, 7.5, 0, .2, 1.2, .55, '#f3f1ec')


def cabinets():
    for y in (8.1, 9.65, 11.2):
        c = '#8467b8'
        box(.15, y, 0, 1.25, 1.4, 2.0, c)
        for z in (.12, .76, 1.4):
            face_x(1.41, y + .12, y + 1.28, z, z + .5, shade(c, .9))
            face_x(1.42, y + .5, y + .9, z + .24, z + .33, '#ffd700')


def kart(x, y):
    # scales
    box(x - .55, y - .55, 0, 4.3, 2.9, .16, '#5c6370')
    floor(x - .4, y - .4, x + 3.6, y + 2.2, '#7b8391', .165)
    z = .16
    out.append(f'<g transform="translate(0 {-z*Z:.1f})">')
    wheel(x + .45, y - .1, .36, .34)
    wheel(x + 2.7, y - .05, .33, .3)
    box(x + .1, y + .35, .16, 2.95, 1.1, .16, '#2b303b')
    box(x + 2.35, y + .3, .26, .95, 1.2, .24, '#ffd700')
    box(x + .85, y + .05, .22, 1.35, .28, .3, '#0a47a2')
    box(x + .95, y + .6, .3, .12, .65, .85, '#1b2430')
    box(x + 1.0, y + .6, .3, .65, .65, .16, '#1b2430')
    a = P(x + 2.3, y + .93, .45)
    b = P(x + 1.95, y + .93, .98)
    out.append(f'<path d="M{f(a[0])} {f(a[1])}L{f(b[0])} {f(b[1])}" stroke="#15171c" stroke-width="3"/><ellipse cx="{f(b[0])}" cy="{f(b[1])}" rx="7" ry="8.500" fill="none" stroke="#15171c" stroke-width="3.200"/>')
    box(x + .85, y + 1.47, .22, 1.35, .28, .3, '#0a47a2')
    wheel(x + .45, y + 1.5, .36, .34)
    wheel(x + 2.7, y + 1.5, .33, .3)
    out.append('</g>')


def display(x, y):
    box(x, y, 0, .16, .16, 1.0, '#5c6370')
    box(x - .1, y - .45, 1.0, .2, 1.1, .55, '#1b2430')
    face_x(x + .11, y - .35, y + .55, 1.1, 1.45, '#ffd700')


def tyres(x, y, n=4):
    shadow(x, y, .62, .62)
    for i in range(n):
        cyl(x, y, i * .26, .42, .25, '#23262e', top=1.12)
    sx, sy = P(x, y, n * .26 - .01)
    out.append(f'<ellipse cx="{f(sx)}" cy="{f(sy)}" rx="8.500" ry="4.300" fill="#c9ced8"/>')


def database(x, y):
    shadow(x, y, .7, .7)
    for i in range(3):
        cyl(x, y, i * .5, .42, .42, '#2f9e57', top=1.25)


def check_board(x, y):
    box(x + .1, y, 0, .1, .1, .5, '#5c6370')
    box(x + 2.2, y, 0, .1, .1, .5, '#5c6370')
    box(x, y, .5, 2.4, .1, 1.75, '#ffffff', left=1)
    a, b = P(x + .25, y + .11, 1.95)
    out.append(f'<g transform="matrix(1 .5 0 1 {f(a)} {f(b)})">')
    for i in range(3):
        out.append(f'<path d="M0 {i*16}l5 6 9-12" fill="none" stroke="#1f7a37" stroke-width="3.400" stroke-linecap="round" stroke-linejoin="round"/><path d="M22 {i*16}h{(32, 24, 34)[i]}" stroke="#7b8391" stroke-width="3" stroke-linecap="round"/>')
    out.append('</g>')


def plant(x, y):
    shadow(x, y, .5, .5)
    cyl(x, y, 0, .28, .5, '#b5651d')
    sx, sy = P(x, y, .55)
    for a in (-55, -25, 5, 35, 62):
        out.append(f'<path d="M0 0C-9-14-6-30 0-38 6-30 9-14 0 0Z" transform="translate({f(sx)} {f(sy)}) rotate({a})" fill="{"#2f7d3b" if a % 2 else "#3d9a4b"}"/>')


def start_lights(x, y):
    box(x, y, 0, .14, .14, 2.0, '#5c6370')
    box(x - .1, y - .75, 2.0, .3, 1.65, .5, '#1b2430')
    for i in range(3):
        a, b = P(x + .21, y - .45 + i * .52, 2.25)
        out.append(f'<ellipse cx="{f(a)}" cy="{f(b)}" rx="4.600" ry="5.400" fill="{("#d50000", "#ffb300", "#4caf50")[i]}"/>')


# ---------------------------------------------------------------- scene
building()
wall_decor()

floor_text(.45, 5.15, 'Championships')
floor_text(10.8, 5.15, 'Garage')
floor_text(2.75, 6.74, 'PIT LANE', 17, '#ffffff', .85)
floor_text(.5, 14.65, 'Records')
floor_text(5.5, 14.65, 'Scrutiny bay')
floor_text(12.0, 14.65, 'Race control')
floor_text(19.0, 14.65, 'Test lab')

# the way a task travels
flow([(16.9, 13.55), (13.0, 13.55)], 1, (15.1, 13.55))
flow([(12.3, 9.0), (12.3, 6.45), (8.9, 6.45), (8.9, 4.45)], 0, None)
flow([(8.9, 6.45), (5.95, 6.45), (5.95, 8.9)], 2, (7.45, 6.45))
flow([(15.0, 7.3), (15.0, 4.2)], 3, (15.0, 6.1))
flow([(19.4, 4.35), (19.4, 8.1)], 4, (19.4, 6.6))
flow([(20.6, 13.55), (17.5, 13.55)], 5, (19.15, 13.55))
flow([(12.0, 13.55), (3.4, 13.55)], 6, (6.4, 13.55))

low_walls_back()
start_lights(.35, 6.7)
ROW, FRONT = 1.9, 11.0
back = [
    (1.5, '#3f6b10', 'MECO rep', 'meco-championship'),
    (4.7, '#0b6e5b', 'IAME rep', 'iame-championship'),
    (7.8, '#b23a0a', 'JK Tyre rep', 'jk-championship'),
    (11.4, '#a82a6f', 'UI designer', 'ui-designer'),
    (14.5, '#0a47a2', 'Flutter developer', 'flutter-dev'),
    (17.6, '#1f7a37', 'Database specialist', 'supabase-data'),
    (20.7, '#5f45ad', 'Release engineer', 'release-platform'),
]
plant(23.3, .8)
for x, c, t, sub_ in back:
    robot(x, ROW + .85, c)
    desk(x + .85, ROW, '#c98f4e' if x < 10 else '#aab1bd', c)
    tag(x + .3, ROW + 1.25, t, sub_, c)
database(17.5, 4.7)

for wx in (5, 11.4, 18.4):
    low_wall_front(wx)
cabinets()
tag(.75, 10.3, 'Project memory', 'tasks, decisions, log', '#5b3f96', 2.0, side='mid')
robot(5.65, FRONT, '#7a5600', standing=True)
kart(7.0, FRONT - .5)
display(6.65, FRONT + 1.95)
tag(5.95, FRONT + .4, 'Scrutineer rep', 'scrutineer', '#7a5600', side='left')

robot(12.7, FRONT, '#16294d', headset=True)
desk(13.55, FRONT - .85, '#8a5a34', '#ffd700')
tag(13.0, FRONT + .4, 'Orchestrator', '/orchestrate', '#16294d', 2.25, side='left')
driver(15.85, FRONT)
desk(16.7, FRONT - .85, '#8a5a34', '#0a47a2')
tag(16.15, FRONT + .4, 'You', 'Owner, decides', '#ffd700', 2.4, '#000')

tyres(23.1, 4.75, 3)
check_board(21.35, 7.9)
robot(19.3, FRONT, '#b3161b')
desk(20.15, FRONT - .85, '#aab1bd', '#b3161b')
tag(19.6, FRONT + .4, 'QA reviewer', 'qa-reviewer', '#b3161b')
plant(23.2, 13.9)

for n, at in badges:
    a, b = P(*at)
    out.append(f'<circle cx="{f(a)}" cy="{f(b)}" r="12.500" fill="#0a47a2" stroke="#fff" stroke-width="2.500"/><text x="{f(a)}" y="{f(b+5.3)}" font-size="15" font-weight="700" fill="#fff" text-anchor="middle">{n}</text>')
for l in labels:
    draw_tag(*l)

# ---------------------------------------------------------------- steps
steps = ['You ask for something', 'The reps say what must not break', 'The builders make the change',
         'QA tests it, the reps confirm', 'You get the report and decide', 'Decisions and tasks are saved']
x0, y0 = 24, 594
out.append(f'<rect x="{x0}" y="{y0}" width="318" height="186" rx="14" fill="#041c41"/>')
for i, s in enumerate(steps):
    y = y0 + 28 + i * 27
    out.append(f'<circle cx="{x0+26}" cy="{y}" r="10.500" fill="#ffd700"/><text x="{x0+26}" y="{y+4.8}" font-size="13.500" font-weight="700" fill="#000" text-anchor="middle">{i+1}</text>'
               f'<text x="{x0+46}" y="{y+5.2}" font-size="15.500" fill="#fff">{s}</text>')

head = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" role="img" aria-labelledby="t d" font-family="'Segoe UI',system-ui,-apple-system,Roboto,Helvetica,Arial,sans-serif">
<title id="t">Race Central's AI agents as a race paddock</title>
<desc id="d">Championship reps: MECO, IAME and JK Tyre. Build garage: UI designer, Flutter developer, database specialist, release engineer. Scrutiny bay: scrutineer rep. Race control: the owner and the orchestrator. Test lab: QA reviewer. Records: project memory. A task goes from the owner to the reps, the builders, QA, back to the owner, and into the records.</desc>
<style>.flow{{fill:none;stroke:#0a47a2;stroke-width:4.500;stroke-dasharray:10 7;stroke-linejoin:round;animation:run 1.4s linear infinite}}@keyframes run{{to{{stroke-dashoffset:-34}}}}@media (prefers-reduced-motion:reduce){{.flow{{animation:none}}}}</style>
'''
svg = head + '\n'.join(out) + '\n</svg>\n'
target = sys.argv[1] if len(sys.argv) > 1 else 'docs/agents-office.svg'
open(target, 'w', encoding='utf-8', newline='\n').write(svg)
print(target, len(svg), 'bytes')
