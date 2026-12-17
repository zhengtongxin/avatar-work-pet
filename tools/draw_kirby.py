"""Render the original Kirby sprites; requires Python 3 and Pillow only.

Run python3 tools/draw_kirby.py from any directory. No external artwork,
fonts or temporary files. Writes only Resources/Frames/kirby/<action>/NN.png.
"""
from math import cos, sin, pi, radians
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'Resources/Frames/kirby'
COUNTS = dict(idle=1, hello=5, jump=5, run=8, shake=5, drink=5,
              sleep=5, stretch=4, toilet=10, offwork=8)
S = 4  # Supersampling preserves fine outlines at desktop-pet sizes.
INK, PINK, SHADE = '#733857', '#ffabc9', '#ef83b0'
RED, SOLE, EYE = '#e24565', '#aa3056', '#292340'


def cubic(a, b, c, d, steps=24):
    pts = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        pts.append(tuple(u**3*w + 3*u*u*t*x + 3*u*t*t*y + t**3*z
                         for w, x, y, z in zip(a, b, c, d)))
    return pts


class Pen:
    def __init__(self, draw, transform=lambda x, y: (x, y)):
        self.draw, self.transform = draw, transform

    def place(self, x, y, angle=0, sx=1, sy=1):
        a = radians(angle)
        return Pen(self.draw, lambda u, v: self.transform(
            x + u*sx*cos(a) - v*sy*sin(a), y + u*sx*sin(a) + v*sy*cos(a)))

    def coords(self, points):
        return [tuple(round(k*S) for k in self.transform(x,y)) for x,y in points]

    def line(self, points, color=INK, width=2.4):
        p = self.coords(points)
        w = max(1, round(width*S))
        self.draw.line(p, fill=color, width=w, joint='curve')
        for x, y in [p[0], p[-1]]:
            self.draw.ellipse((x-w//2,y-w//2,x+w//2,y+w//2), fill=color)

    def shape(self, points, fill, edge=None, width=2.4):
        self.draw.polygon(self.coords(points), fill=fill)
        if edge:
            self.line(points + points[:1], edge, width)

    def oval(self, x, y, rx, ry, fill, edge=None, width=2.4):
        self.shape([(x + rx*cos(i*pi/64), y + ry*sin(i*pi/64))
                    for i in range(128)], fill, edge, width)


def star(p, x, y, r, spin=0):
    q = p.place(x,y,spin)
    q.shape([(cos((i/5-.5)*pi)*k, sin((i/5-.5)*pi)*k)
             for i,k in enumerate([r,r*.52]*5)], '#ffe589', '#bd883c', 1.5)


def shoe(p, x, y, angle):
    q = p.place(x,y,angle)
    q.oval(0,0,27,15,SOLE,INK,2.8)
    q.oval(-1,-2.3,24.8,11.4,RED)
    q.oval(-9,-7,7.5,2.1,'#ff92a1')


def arm(p, side, angle):
    q = p.place(side*48,3,side*angle,side,1)
    outline = (cubic((-5,-12),(3,-16),(31,-12),(32,0)) +
               cubic((32,0),(32,12),(12,20),(-5,11)))
    q.shape(outline,PINK)
    q.line(outline,INK,2.7)


def eye(p, x, y, closed, happy):
    if closed:
        v = -5 if happy else 4
        p.line(cubic((x-6,y+3),(x-3,y+3+v),(x+3,y+3+v),(x+6,y+3)),EYE,2.8)
    else:
        p.oval(x,y,7,15,EYE)
        p.oval(x,y+6,4.6,6,'#497bd8')
        p.oval(x,y+8.5,3.5,2.7,'#8edff1')
        p.oval(x-.7,y-7,3.9,5.3,'#fff9fa')


def mug(p, lift):
    q = p.place(27-12*lift,30-23*lift,-9*lift)
    q.oval(13,1,9,8,'#bdece5','#3e676e')
    q.oval(14,1,4.4,3.4,PINK,'#3e676e',1.5)
    q.shape([(-13,-8),(13,-8),(12,9),(8,13),(-7,13),(-12,9)],'#9dddd8','#3e676e')
    q.oval(0,-8,13,3.3,'#865955','#3e676e',1.7)
    star(q,0,2,4.8)
    q.oval(14,7,7,5.6,PINK,INK,1.8)


def toilet(p):
    q = p.place(138,185)
    edge = '#60889c'
    q.shape([(16,-35),(44,-35),(44,-1),(36,5),(17,3)],'#d1ecee',edge)
    q.line([(16,-32),(44,-32)],edge,2)
    q.line([(31,-25),(38,-25)],edge,2)
    q.shape([(-33,-2),(32,-2),(27,8),(13,15),(16,26),(-15,26),(-10,15),(-24,10)],'#e9f7f7',edge)
    q.oval(0,-2,33,5,'#d1ecee',edge)


def render(action, i):
    image = Image.new('RGBA',(256*S,256*S))
    screen = Pen(ImageDraw.Draw(image))
    t = 2*pi*i/COUNTS[action]; s,c = sin(t),cos(t); ease = (1-c)/2
    x,y,angle,sx,sy = 128,146,0,1,1
    left,right = 23,22
    dx = dy = pitch = face = 0
    expression = 'smile'
    if action == 'hello':
        angle = -5+2*s; right = -54-27*s; left = 30+5*c; expression = 'happy'
        star(screen,202+4*c,96-5*s,6+c,14*s)
    elif action == 'jump':
        y += [5,-10,-37,-23,7][i]; sy = [.84,1.09,1.02,1.06,.80][i]; sx = 2-sy
        left = right = [33,-27,-58,-34,27][i]; dy = [0,-2,-6,2,0][i]
        expression = 'happy'
    elif action == 'run':
        x += 5*s; y -= 3+7*abs(s); angle = 10+3*c; left=35+32*s; right=20-35*s
        dx=12*s; dy=10*c; pitch=27*s; face=9; expression='happy'
        for u,v,l in [(38,161,12),(44,173,8)]:
            screen.line([(u+3*c,v),(u+l+3*c,v)],'#ca8098',2.1)
    elif action == 'shake':
        x += 5*s; angle = 13*s; face=12*s; left=12+14*c; right=12-14*c
        for side in [-1,1]:
            q = screen.place(128+87*side,134,0,side,1)
            q.line(cubic((0,-6),(4,-3),(4,4),(2,8)),'#c286a4',2.2)
    elif action == 'drink':
        face=3; right=55; left=32+6*s; angle=1-3*ease+1.5*s; expression='sip'
    elif action == 'sleep':
        sy=.70+.025*c; sx=1.05; y=165; angle=-8+s; left=right=33; expression='sleep'
        for j in range(2):
            q=screen.place(171+13*j+2*s,107-12*j-3*ease,-9,.72+.25*j,.72+.25*j)
            q.line([(0,0),(9,0),(0,9),(10,9)],'#7599b6',2.6)
    elif action == 'stretch':
        left=-32-46*ease; right=-38-45*ease; angle=7*s; sy=1+.11*ease; sx=1-.07*ease
        y-=5*ease; expression='yawn'
    elif action == 'toilet':
        toilet(screen); x=117; y=143+2*c; sx=.86; sy=.73; angle=2*s
        left=45-5*s; right=42+5*s; face=-3; expression='sip'
        q=screen.place(158+1.5*s,108+4*c,-8)
        q.shape(cubic((0,-7),(-1,-3),(-6,2),(-4,5))+cubic((-4,5),(4,11),(8,3),(0,-7)),
                '#a9e0ee','#5385a2',1.3)
    elif action == 'offwork':
        y-=12*ease; angle=8*s; left=-45-21*s; right=-48+20*s; dy=6*s; expression='glee'
        for j,(u,v,r) in enumerate([(46,104,7),(193,76,10),(151,62,5)]):
            star(screen,u+4*sin(t+j),v+4*cos(t+j),r,22*sin(t+j))
    screen.oval(128,211,37+(y-146)*.35,3,(122,72,100,60))
    p = screen.place(x,y,angle,sx,sy)
    shoe(p,-34-dx,47+dy,-21+pitch)
    shoe(p,34+dx,47-dy,21-pitch)
    p.oval(0,0,62,60,SHADE,INK,3)
    p.oval(-1.5,-3,59.9,56.2,PINK)
    p.line(cubic((-40,-36),(-36,-41),(-30,-44),(-25,-45)),'#ffd5e3',3.4)
    arm(p,-1,left); arm(p,1,right)
    f=p.place(face,-3)
    for side in [-1,1]:
        eye(f,side*14,-7,expression in ('sleep','yawn','glee'),expression=='glee')
        f.oval(side*31,9.5,9,4.8,'#f57e9e')
    if expression in ('happy','glee'):
        f.shape(cubic((-9,13),(-5,15),(5,15),(9,13))+
                cubic((9,13),(8,31),(-7,31),(-9,13)), '#943b5d',INK,1.8)
        f.oval(.4,22,4.8,2.7,'#ff92ab')
    elif expression in ('sleep','sip','yawn'):
        f.oval(0,15,3.5 if expression!='yawn' else 6,3 if expression!='yawn' else 8,'#913f60',INK,1.7)
    else:
        f.line(cubic((-7,13),(-5,21),(4,21),(8,13)),EYE,2.5)
    if action == 'drink':
        mug(p,ease)
    return image.resize((256,256),Image.Resampling.LANCZOS)


if __name__ == '__main__':
    for action, count in COUNTS.items():
        dest = OUT / action
        dest.mkdir(parents=True, exist_ok=True)
        for i in range(count):
            render(action,i).save(dest / f'{i:02d}.png')
