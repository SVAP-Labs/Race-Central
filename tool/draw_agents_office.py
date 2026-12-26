"""Draws docs/agents-office.svg (README, "Claude Code agents"): the agents of
.claude/agents/ in an isometric race office, with a robot that carries a task
around the track. Movement is plain CSS inside the SVG (no scripts), and is off
for people who ask their system for less motion. Run again after adding,
renaming or removing an agent (names, colours and places are under "scene"):

    python tool/draw_agents_office.py
"""
import math
import sys

K, Z = 28.0, 32.0            # px per floor unit (half width), px per height unit
OX, OY = 532.0, 142.0        # screen position of the back corner
W, H = 1258, 784
XM, YM, WALL = 25.0, 18.0, 3.5
GOLD, BLUE, NAVY, INK = '#ffd700', '#0a47a2', '#041c41', '#1b2430'
BEAT = 1 / 15                # everything moves on this beat: the browser redraws the
                             # whole picture for any change, so 60 a second is heavy
out, css = [], []


def on_beat(seconds):
    return max(1, round(seconds / BEAT)) * BEAT


def steps_for(seconds):
    return f'animation-timing-function:steps({max(1, round(seconds / BEAT))},end)'


def P(x, y, z=0.0):
    return OX + (x - y) * K, OY + (x + y) * K / 2 - z * Z


def f(v):
    return f'{v:.1f}'.rstrip('0').rstrip('.')


def add(s):
    out.append(s)


def poly(pts, fill, extra=''):
    d = ' '.join(f'{f(a)},{f(b)}' for a, b in pts)
    add(f'<polygon points="{d}" fill="{fill}"{(" " + extra) if extra else ""}/>')


def shade(c, m):
    c = c.lstrip('#')
    rgb = [int(c[i:i + 2], 16) for i in (0, 2, 4)]
    rgb = [round(v + (255 - v) * (m - 1)) if m > 1 else round(v * m) for v in rgb]
    return '#%02x%02x%02x' % tuple(min(255, max(0, v)) for v in rgb)


# ---------------------------------------------------------------- solids
def floor(x0, y0, x1, y1, c, z=0.0, extra=''):
    poly([P(x0, y0, z), P(x1, y0, z), P(x1, y1, z), P(x0, y1, z)], c, extra)


def face_x(x, y0, y1, z0, z1, c, extra=''):       # faces right (+x)
    poly([P(x, y0, z1), P(x, y1, z1), P(x, y1, z0), P(x, y0, z0)], c, extra)


def face_y(y, x0, x1, z0, z1, c, extra=''):       # faces left (+y)
    poly([P(x0, y, z1), P(x1, y, z1), P(x1, y, z0), P(x0, y, z0)], c, extra)


def box(x, y, z, dx, dy, dz, c, top=1.18, left=0.93, right=0.8):
    face_x(x + dx, y, y + dy, z, z + dz, shade(c, right))
    face_y(y + dy, x, x + dx, z, z + dz, shade(c, left))
    floor(x, y, x + dx, y + dy, shade(c, top), z + dz)


def cyl(x, y, z, r, h, c, top=1.2):
    sx, sy = P(x, y, z)
    rx, ry, hp = r * K * 1.414, r * K * 0.707, h * Z
    add(f'<path d="M{f(sx-rx)} {f(sy-hp)}V{f(sy)}A{f(rx)} {f(ry)} 0 0 0 {f(sx+rx)} {f(sy)}V{f(sy-hp)}Z" fill="{shade(c, .84)}"/>'
        f'<ellipse cx="{f(sx)}" cy="{f(sy-hp)}" rx="{f(rx)}" ry="{f(ry)}" fill="{shade(c, top)}"/>')


def shadow(x, y, r=0.55):
    sx, sy = P(x, y)
    add(f'<ellipse cx="{f(sx)}" cy="{f(sy)}" rx="{f(r*K*1.414)}" ry="{f(r*K*.707)}" fill="#0b1626" fill-opacity=".14"/>')


def round_rect(x0, y0, x1, y1, r, n=7):
    pts = []
    for cx, cy, a in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for i in range(n + 1):
            t = math.radians(a + 90 * i / n)
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    return pts


def carpet(x0, y0, x1, y1, c, r=.55, extra=''):
    poly([P(*p) for p in round_rect(x0, y0, x1, y1, r)], c, extra)


def ring(outer, inner, c, extra=''):
    d = ''.join('M' + 'L'.join(f'{f(a)} {f(b)}' for a, b in (P(*p) for p in pts)) + 'Z' for pts in (outer, inner))
    add(f'<path d="{d}" fill="{c}" fill-rule="evenodd" {extra}/>')


def floor_text(x, y, s, along='x', size=19, c='#5b6779'):
    sx, sy = P(x, y)
    m = '1 .5 -1 .5' if along == 'x' else '1 -.5 1 .5'
    add(f'<text transform="matrix({m} {f(sx)} {f(sy)})" font-size="{size}" font-weight="700" letter-spacing="1.500" fill="{c}">{s}</text>')


class At:
    """Local axes for a figure: u = the way it looks, v = sideways."""

    def __init__(self, x, y, look):
        self.x, self.y, self.look = x, y, look

    def w(self, u, v):
        return {'+x': (self.x + u, self.y + v), '-x': (self.x - u, self.y + v),
                '+y': (self.x + v, self.y + u), '-y': (self.x + v, self.y - u)}[self.look]

    def box(self, u, v, z, du, dv, dz, c, **k):
        a, b = self.w(u, v), self.w(u + du, v + dv)
        x0, y0 = min(a[0], b[0]), min(a[1], b[1])
        box(x0, y0, z, abs(a[0] - b[0]), abs(a[1] - b[1]), dz, c, **k)

    def front(self, u, v0, v1, z0, z1, c):
        if self.look == '+x':
            face_x(self.x + u, self.y + v0, self.y + v1, z0, z1, c)
        elif self.look == '+y':
            face_y(self.y + u, self.x + v0, self.x + v1, z0, z1, c)


# ---------------------------------------------------------------- figures
blink = 0


def head(a, z=1.42, c='#f2f4f8'):
    global blink
    a.box(-.13, -.13, z - .08, .26, .26, .1, '#98a1b1')
    a.box(-.33, -.37, z, .66, .74, .62, c, top=1.5, left=.95, right=.86)
    a.front(.335, -.28, .28, z + .15, z + .47, INK)
    if a.look in ('+x', '+y'):
        blink += 1
        add(f'<g class="eyes" style="animation-delay:-{on_beat((blink * 1.7) % 6):.3f}s">')
        for v in (-.14, .14):
            sx, sy = P(*a.w(.34, v), z + .31)
            add(f'<circle cx="{f(sx)}" cy="{f(sy)}" r="2.600" fill="#7de3ff"/>')
        add('</g>')


def seated(x, y, look, c, person=False, headset=False):
    a = At(x, y, look)
    a.box(-.62, -.38, .5, .14, .76, .95, '#3a4252')
    a.box(-.5, -.38, .42, .72, .76, .12, '#3a4252')
    cyl(x, y, 0, .3, .07, '#3a4252')
    a.box(-.29, -.34, .54, .58, .68, .82, c)
    skin = c if person else '#dfe4ec'
    add(f'<g class="type" style="animation-delay:-{on_beat(.4 * (blink % 2) + .8):.3f}s">')
    a.box(.2, -.5, .98, .62, .17, .17, skin)
    a.box(.2, .33, .98, .62, .17, .17, skin)
    add('</g>')
    if person:
        helmet(x, y)
    else:
        head(a)
        if headset:
            a.box(-.06, -.4, 2.04, .12, .8, .05, GOLD)
            a.box(-.1, .37, 1.62, .2, .08, .24, GOLD)


def helmet(x, y):                                   # you: race suit and helmet
    hx, hy = P(x, y, 1.74)
    add(f'<g transform="translate({f(hx)} {f(hy)}) scale(-1 1)">'
        '<path d="M-19 7C-21-15-9-21 1-21 13-21 20-12 19 2 19 11 14 16 6 17L-8 16C-15 15-18 12-19 7Z" fill="#ffd700"/>'
        '<path d="M-19 7C-21-15-9-21 1-21L3-21C-6-17-10-9-10 4L-8 16C-15 15-18 12-19 7Z" fill="#e3bd00"/>'
        '<path d="M-3-21C-1-14-1-10-2-5L6-2C7-9 6-16 4-21Z" fill="#0a47a2"/>'
        '<path d="M0-6 18-3C19.500 1 19 5 17 8L1 6C-2 3-2-3 0-6Z" fill="#141a26"/>'
        '<path d="M4-3 12-1.800 9 3 3 2Z" fill="#7de3ff" fill-opacity=".75"/></g>')


def desk(x, y, look, w=1.25):
    a = At(x, y, look)
    a.box(.62, -w + .1, 0, 1.0, .14, .95, '#cfd6e1')
    a.box(.62, w - .24, 0, 1.0, .14, .95, '#cfd6e1')
    a.box(.55, -w, .95, 1.15, 2 * w, .1, '#ffffff', left=.9, right=.82)


def laptop(x, y, look):
    a = At(x, y, look)
    a.box(.72, -.36, 1.05, .46, .72, .03, '#8b95a7')
    a.box(1.18, -.38, 1.05, .06, .76, .5, '#2b3342')


def rolling(look, c, load=None):
    """A robot on a wheel, drawn at floor point (0, 0) for the moving ones."""
    a = At(0, 0, look)
    shadow(0, 0, .48)
    cyl(0, 0, 0, .27, .2, '#3a4252', top=1.05)
    cyl(0, 0, .2, .12, .3, '#98a1b1')
    front = look in ('+x', '+y')

    def cargo():
        a.box(.42, -.3, .95, .1, .6, .42, load)
        a.front(.525, -.2, .2, 1.2, 1.27, '#ffffff')
        a.front(.525, -.2, .08, 1.07, 1.14, '#ffffff')
        for v in (-.5, .33):
            a.box(.12, v, .98, .42, .17, .17, '#dfe4ec')

    def plain_arms():
        for v in (-.48, .34):
            a.box(-.1, v, .62, .2, .14, .66, '#dfe4ec')

    if load and not front:
        cargo()
    if not load:
        plain_arms()
    a.box(-.29, -.34, .46, .58, .68, .88, c)
    if load and front:
        cargo()
    head(a, 1.4)


def kart(x, y):
    box(x - .4, y - .35, 0, 3.9, 2.5, .12, '#aab4c4', top=1.25)

    def disc(cx, yy, cz, r, c, n=22):
        poly([P(cx + r * math.cos(t), yy, cz + r * math.sin(t) * K * 1.118 / Z)
              for t in (2 * math.pi * i / n for i in range(n))], c)

    def wheel(cx, yy, r, w):
        for i in range(6):
            disc(cx, yy + w * i / 6, r, r, '#1a1e27')
        disc(cx, yy + w, r, r, '#2b3140')
        disc(cx, yy + w, r, r * .5, '#d6dbe5')

    add(f'<g transform="translate(0 {-.12*Z:.1f})">')
    wheel(x + .45, y - .1, .36, .34)
    wheel(x + 2.6, y - .05, .32, .3)
    box(x + .1, y + .35, .16, 2.85, 1.1, .16, '#3a4252')
    box(x + 2.25, y + .3, .26, .9, 1.2, .24, GOLD)
    box(x + .85, y + .05, .22, 1.3, .28, .28, BLUE)
    box(x + .95, y + .6, .3, .12, .65, .8, INK)
    box(x + 1.0, y + .6, .3, .6, .65, .16, INK)
    a, b = P(x + 2.2, y + .93, .45), P(x + 1.9, y + .93, .95)
    add(f'<path d="M{f(a[0])} {f(a[1])}L{f(b[0])} {f(b[1])}" stroke="{INK}" stroke-width="3"/><ellipse cx="{f(b[0])}" cy="{f(b[1])}" rx="6.500" ry="8" fill="none" stroke="{INK}" stroke-width="3"/>')
    box(x + .85, y + 1.47, .22, 1.3, .28, .28, BLUE)
    wheel(x + .45, y + 1.5, .36, .34)
    wheel(x + 2.6, y + 1.5, .32, .3)
    add('</g>')


def plant(x, y):
    shadow(x, y, .42)
    cyl(x, y, 0, .27, .5, '#e8ebf1')
    sx, sy = P(x, y, .55)
    for a in (-55, -25, 5, 35, 62):
        add(f'<path d="M0 0C-9-14-6-30 0-38 6-30 9-14 0 0Z" transform="translate({f(sx)} {f(sy)}) rotate({a})" fill="{"#2f7d3b" if a % 2 else "#3d9a4b"}"/>')


def tag(sx, sy, title, sub, c, pointer=None):
    """White name plate centred on (sx, sy)."""
    w = max(len(title) * 8.1, len(sub) * 6.7) + 30
    x, y = sx - w / 2, sy - 20
    if pointer:
        add(f'<path d="M{f(sx)} {f(sy+18)}V{f(pointer)}" stroke="{c}" stroke-width="2.500"/><circle cx="{f(sx)}" cy="{f(pointer)}" r="3.500" fill="{c}"/>')
    add(f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="40" rx="9" fill="#fff" stroke="#c3ccd9"/>'
        f'<rect x="{f(x+7)}" y="{f(y+8)}" width="5" height="24" rx="2.500" fill="{c}"/>'
        f'<text x="{f(x+19)}" y="{f(y+17.5)}" font-size="15" font-weight="700" fill="{INK}">{title}</text>'
        f'<text x="{f(x+19)}" y="{f(y+32.5)}" font-size="12.500" fill="#4b5668">{sub}</text>')


def tag_above(x, y, z, *t):
    sx, sy = P(x, y, z)
    tag(sx, sy - 34, *t, pointer=sy)


# ---------------------------------------------------------------- the lap
LX0, LX1, LY0, LY1 = 5.6, 18.9, 5.6, 12.4          # middle of the lane
YOU, SPEED = 14.5, 3.3
# (x, y, step shown while waiting there, seconds)
lap = [(YOU, LY1, 1, 2.4), (LX0, LY1, 0, 0), (LX0, 7.4, 2, 2.6), (LX0, LY0, 0, 0), (10.0, LY0, 3, 2.6),
       (LX1, LY0, 0, 0), (LX1, 9.0, 4, 2.6), (LX1, LY1, 0, 0), (YOU, LY1, 5, 2.4), (3.3, LY1, 0, 0), (3.3, 13.8, 6, 2.4),
       (3.3, LY1, 0, 0), (YOU, LY1, 0, 0)]
stops, legs, t = [], [], 0.0                       # (t0, t1, step) / (t0, t1, look, layer)
frames = []
for i, (x, y, step, wait) in enumerate(lap):
    if i:
        px, py = lap[i - 1][:2]
        dt = on_beat((abs(x - px) + abs(y - py)) / SPEED)
        look = ('+x' if x > px else '-x') if y == py else ('+y' if y > py else '-y')
        behind = (x == px == LX0) or (y == py == LY0)   # behind race control
        legs.append([t, t + dt, look, 'back' if behind else 'front'])
        t += dt
    frames.append((t, x, y))
    wait = on_beat(wait) if wait else 0
    if wait:
        stops.append((t, t + wait, step))
        if legs:
            legs[-1][1] = t + wait                 # keeps looking the same way
        t += wait
        frames.append((t, x, y))
LAP = t
legs[0][0] = 0.0


def pc(v):
    return f'{max(0.0, min(100.0, v / LAP * 100)):.3f}%'


def on_off(name, spans, fade=0):
    on, off = ('opacity:1', 'opacity:0') if fade else ('visibility:visible', 'visibility:hidden')
    joined = []
    for a, b in sorted(spans):                     # one span per unbroken stretch
        if joined and a - joined[-1][1] < .001:
            joined[-1][1] = b
        else:
            joined.append([a, b])
    spans = joined
    k = [(0.0, on if any(a <= 0 for a, _ in spans) else off, 0)]
    for a, b in spans:
        if a > 0:
            k += [(a - fade, off, fade), (a, on, 0)] if fade else [(a, on, 0)]
        if b < LAP - .001:
            k += [(b - fade, on, fade), (b, off, 0)] if fade else [(b, off, 0)]
    k.append((LAP, on if any(b >= LAP - .001 for _, b in spans) else off, 0))
    css.append(f'@keyframes {name}{{' + ''.join(
        f'{pc(a)}{{{s}{";" + steps_for(d) if d else ""}}}' for a, s, d in k) + '}')
    css.append(f'.{name}{{animation:{name} {LAP:.3f}s step-end infinite}}')


def delta(x, y):
    sx, sy = P(x, y)
    return f'transform:translate({f(sx-OX)}px,{f(sy-OY)}px)'


css.append('@keyframes lap{' + ''.join(
    f'{pc(a)}{{{delta(x, y)};{steps_for(nxt[0] - a)}}}' for (a, x, y), nxt in zip(frames, frames[1:] + [(LAP, 0, 0)])) + '}')
css.append(f'.lap{{animation:lap {LAP:.3f}s infinite}}')
for n in range(1, 7):
    on_off(f's{n}', [(a, b) for a, b, s in stops if s == n], fade=5 * BEAT)


def courier(layer):
    looks = sorted({l[2] for l in legs if l[3] == layer})
    add(f'<g class="lap" style="{delta(YOU, LY1)}">')
    for look in looks:
        name = f'c{layer[0]}{"xy".index(look[1])}{"p" if look[0] == "+" else "m"}'
        on_off(name, [(a, b) for a, b, d, la in legs if la == layer and d == look])
        first = layer == 'front' and look == '-x'
        add(f'<g class="{name}" visibility="{"visible" if first else "hidden"}">')
        rolling(look, GOLD, load=BLUE)
        add('</g>')
    # the plate over its head
    on_off(f'plate{layer[0]}', [(a, b) for a, b, d, la in legs if la == layer])
    hx, hy = P(0, 0, 2.05)
    add(f'<g class="plate{layer[0]}" visibility="{"visible" if layer == "front" else "hidden"}"><path d="M{f(hx)} {f(hy)}v-12" stroke="{INK}" stroke-width="2"/>'
        f'<rect x="{f(hx-24)}" y="{f(hy-32)}" width="48" height="22" rx="11" fill="{INK}"/><text x="{f(hx)}" y="{f(hy-16.500)}" font-size="13" font-weight="700" fill="{GOLD}" text-anchor="middle">Task</text></g></g>')


def shuttle(name, x0, y0, x1, y1, secs, looks, c, wait=.2):
    """A robot that rolls between two points."""
    d = (delta(x0, y0), delta(x1, y1))
    rest = on_beat(wait * secs / 2)
    secs = 2 * (rest + on_beat(secs / 2 - rest))
    h, go = rest / secs * 100, steps_for(secs / 2 - rest)
    css.append(f'@keyframes {name}{{0%{{{d[0]}}}{h:.3f}%{{{d[0]};{go}}}50%{{{d[1]}}}{50+h:.3f}%{{{d[1]};{go}}}100%{{{d[0]}}}}}')
    css.append(f'.{name}{{animation:{name} {secs:.3f}s step-end infinite}}')
    add(f'<g class="{name}" style="{d[0]}">')
    if len(looks) == 1:
        rolling(looks[0], c)
    else:
        shown = ('visible', 'hidden')
        for i, look in enumerate(looks):
            css.append(f'@keyframes {name}{i}{{0%{{visibility:{shown[i]}}}50%{{visibility:{shown[1-i]}}}}}')
            css.append(f'.{name}{i}{{animation:{name}{i} {secs:.3f}s step-end infinite}}')
            add(f'<g class="{name}{i}" visibility="{shown[i]}">')
            rolling(look, c)
            add('</g>')
    add('</g>')


def glow(n, x0, y0, x1, y1):
    carpet(x0, y0, x1, y1, '#ffe88a', extra=f'class="s{n}" opacity="0"')


# ---------------------------------------------------------------- scene
C = dict(meco='#4d7c0f', iame='#0b7a65', jk='#c2410c', ui='#b83280', dev=BLUE, data='#1f7a37',
         rel='#6547b8', qa='#b3161b', scr='#8a6100', orc=NAVY, mem='#5b3f96')

# building
face_y(YM, 0, XM, -.45, 0, '#9aa3b2')
face_x(XM, 0, YM, -.45, 0, '#7f8999')
floor(0, 0, XM, YM, '#eef1f6')
face_x(0, 0, YM, 0, WALL, '#f7f5f0')
face_y(0, 0, XM, 0, WALL, '#e9ebef')
face_x(0, 0, YM, 0, .16, BLUE)
face_y(0, 0, XM, 0, .16, shade(BLUE, .85))
poly([P(0, 0, WALL), P(0, YM, WALL), P(-.2, YM, WALL), P(-.2, -.2, WALL), P(XM, -.2, WALL), P(XM, 0, WALL)], '#ffffff', 'stroke="#c3ccd9" stroke-width=".8"')
face_y(YM, -.2, 0, -.45, WALL, '#d5d2ca')
face_x(XM, -.2, 0, -.45, WALL, '#c6cad2')

# floor zones
ZONE = '#dde6f4'
zones = {2: [(.5, 1.9, 4.2, 12.0)], 3: [(5.7, .5, 21.3, 4.2)], 4: [(20.4, 6.5, 24.6, 12.2)], 6: [(.4, 12.6, 2.0, 17.0)]}
scrutiny = (8.7, 13.55, 14.4, 17.65)
for z in [z for zs in zones.values() for z in zs] + [scrutiny]:
    carpet(*z, ZONE)
carpet(7.5, 6.75, 16.5, 11.1, ZONE)
glow(1, 12.4, 6.75, 16.5, 11.1)
glow(5, 12.4, 6.75, 16.5, 11.1)
for n, zs in zones.items():
    for z in zs:
        glow(n, *z)
glow(2, *scrutiny)

# track
h = .82
ring(round_rect(LX0 - h, LY0 - h, LX1 + h, LY1 + h, 1.7), round_rect(LX0 + h, LY0 + h, LX1 - h, LY1 - h, .7), '#ffffff')
h = .74
ring(round_rect(LX0 - h, LY0 - h, LX1 + h, LY1 + h, 1.6), round_rect(LX0 + h, LY0 + h, LX1 - h, LY1 - h, .75), '#5a6476')
s = 2 * h / 6
for i in range(3):
    for j in range(6):
        floor(16.0 + i * s, LY1 - h + j * s, 16.0 + (i + 1) * s, LY1 - h + (j + 1) * s, '#ffffff' if (i + j) % 2 else INK)

floor_text(6.1, 4.02, 'GARAGE')
floor_text(4.02, 11.6, 'CHAMPIONSHIPS', along='y')
floor_text(9.0, 17.45, 'SCRUTINY BAY')
floor_text(20.7, 12.0, 'TEST LAB')

# the name on the wall
face_y(.02, 21.35, 24.6, .95, 2.75, NAVY)
for text, x, z in (('RACE', 21.65, 1.98), ('CENTRAL', 21.65, 1.3)):
    a, b = P(x, .03, z)
    add(f'<text transform="matrix(1 .5 0 1 {f(a)} {f(b)})" font-size="17" font-weight="700" font-style="italic" letter-spacing=".5" fill="{GOLD}">{text}</text>')

# along the walls
plant(1.9, .8)
garage = [(7.7, 'ui', 'UI designer', 'ui-designer'), (11.5, 'dev', 'Flutter developer', 'flutter-dev'),
          (15.3, 'data', 'Database specialist', 'supabase-data'), (19.1, 'rel', 'Release engineer', 'release-platform')]
reps = [(3.7, 'meco', 'MECO rep', 'meco-championship'), (7.0, 'iame', 'IAME rep', 'iame-championship'),
        (10.3, 'jk', 'JK Tyre rep', 'jk-championship')]
for x, c, *_ in garage:
    seated(x, 1.35, '+y', C[c])
    desk(x, 1.35, '+y')
    laptop(x, 1.35, '+y')
for y, c, *_ in reps:
    seated(1.35, y, '+x', C[c])
    desk(1.35, y, '+x')
    laptop(1.35, y, '+x')
for y in (12.95, 14.25, 15.55):
    box(.12, y, 0, 1.1, 1.2, 1.55, '#b9c3d4', top=1.4)
    for z in (.1, .58, 1.06):
        face_x(1.225, y + .1, y + 1.1, z, z + .4, '#dfe5ee')
        face_x(1.23, y + .45, y + .75, z + .2, z + .27, C['mem'])

courier('back')

# race control
for x, person in ((9.5, False), (14.6, True)):
    seated(x, 7.6, '+y', BLUE if person else C['orc'], person=person, headset=not person)
    desk(x, 7.6, '+y', 1.4)
    laptop(x, 7.6, '+y')

for x, *t_ in ((9.1, 'Orchestrator', '/orchestrate', C['orc']), (15.1, 'You', 'Owner, decides', GOLD)):
    tag(*P(x, 9.95), *t_)

courier('front')      # passes in front of those two plates

# test lab: one robot, three screens (web, Android, iPhone)
shuttle('qa', 21.5, 7.75, 23.5, 7.75, 9, ['+y'], C['qa'])
desk(22.5, 7.75, '+y', 1.85)
b_ = At(22.5, 7.75, '+y')
b_.box(1.15, -1.5, 1.05, .06, .95, .62, '#2b3342')
b_.box(1.15, -.05, 1.05, .06, .38, .62, '#2b3342')
b_.box(1.15, .9, 1.05, .06, .38, .62, '#2b3342')
plant(24.2, 16.5)

# scrutiny bay
kart(9.7, 14.0)
shuttle('scr', 9.3, 16.55, 13.4, 16.55, 11, ['+x', '-x'], C['scr'])

# names, over everything
for x, c, t_, s_ in garage:
    tag_above(x, 1.35, 2.1, t_, s_, C[c])
for y, c, t_, s_ in reps:
    tag_above(1.35, y, 2.1, t_, s_, C[c])
tag_above(.6, 14.8, 1.6, 'Project memory', 'tasks, decisions, log', C['mem'])
for x, y, *t_ in ((24.1, 9.75, 'QA reviewer', 'qa-reviewer', C['qa']), (5.6, 16.3, 'Scrutineer rep', 'scrutineer', C['scr'])):
    tag(*P(x, y), *t_)

# steps
steps = ['You ask for something', 'The reps say what must not break', 'The builders make the change',
         'QA tests it, the reps confirm', 'You get the report and decide', 'Decisions and tasks are saved']
x0, y0 = 22, 584
add(f'<rect x="{x0}" y="{y0}" width="304" height="182" rx="14" fill="{NAVY}"/>')
for i, s in enumerate(steps):
    y = y0 + 26 + i * 26
    add(f'<rect class="s{i+1}" opacity="0" x="{x0+8}" y="{y-12.500}" width="288" height="25" rx="8" fill="{GOLD}" fill-opacity=".28"/>'
        f'<circle cx="{x0+26}" cy="{y}" r="9.500" fill="{GOLD}"/><text x="{x0+26}" y="{y+4.5}" font-size="12.500" font-weight="700" fill="#000" text-anchor="middle">{i+1}</text>'
        f'<text x="{x0+45}" y="{y+5}" font-size="15" fill="#fff">{s}</text>')

css += ['@keyframes blink{0%{visibility:inherit}96.667%{visibility:hidden}98.889%{visibility:inherit}}', '.eyes{animation:blink 6s step-end infinite}',
        '@keyframes type{0%{transform:translateY(0)}50%{transform:translateY(-1.600px)}}', '.type{animation:type .8s step-end infinite}',
        '@media (prefers-reduced-motion:reduce){*{animation:none!important}}']
head_ = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" role="img" aria-labelledby="t d" font-family="'Segoe UI',system-ui,-apple-system,Roboto,Helvetica,Arial,sans-serif">
<title id="t">Race Central's AI agents in their race office</title>
<desc id="d">Championship reps along the left wall: MECO, IAME and JK Tyre. Garage along the right wall: UI designer, Flutter developer, database specialist, release engineer. Race control in the middle: the owner and the orchestrator. Around it a track, where a robot carries a task from the owner to the reps, the garage, the QA reviewer in the test lab, back to the owner, and to the project memory. The scrutineer rep checks a kart in the scrutiny bay.</desc>
<style>{"".join(css)}</style>
'''
svg = head_ + '\n'.join(out) + '\n</svg>\n'
target = sys.argv[1] if len(sys.argv) > 1 else 'docs/agents-office.svg'
open(target, 'w', encoding='utf-8', newline='\n').write(svg)
print(target, len(svg), 'bytes, lap', round(LAP, 1), 's; stops', [(round(a, 1), s) for a, _, s in stops])
