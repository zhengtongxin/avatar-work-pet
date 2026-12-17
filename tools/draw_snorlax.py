"""Draw the Snorlax animation frames using macOS sips (no downloaded artwork)."""

import math
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

OUT = Path(__file__).resolve().parents[1] / 'Resources/Frames/snorlax'
COUNTS = dict(idle=1, hello=5, jump=5, run=8, shake=5, drink=5, sleep=5,
              stretch=4, toilet=10, offwork=8)
INK, FUR, SHADE = '#294248', '#39636a', '#2f535b'
CREAM, CREAM_SHADOW, CLAW = '#fff1cc', '#ead5a7', '#fff8e8'


def path(d, fill, stroke=None, width=2.3):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke or "none"}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'


def oval(x, y, rx, ry, fill, stroke='none', width=2.1):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{stroke}" stroke-width="{width}"/>'


def group(transform, body):
    return f'<g transform="{transform}">{body}</g>'


def arm(side, angle):
    # Shoulder origin, with wrist swept out from the belly.
    body = path('M-3 -5 C-12 -8 -25 6 -30 20 Q-34 33 -25 36 Q-16 40 -5 26 C3 17 7 2 -3 -5Z', FUR, INK)
    for x, y in [(-29, 29), (-27, 33), (-24, 34)]:
        body += path(f'M{x} {y} q-5 4 -4 6 q4 -1 6 -5', CLAW, INK, .9)
    return group(f'translate({80 if side == 1 else 176} 138) scale({side} 1) rotate({angle})', body)


def foot(side, dx, dy, pitch):
    body = oval(0, 0, 18, 17, CREAM, INK) + oval(0, 2, 10.6, 9, '#b68b67')
    for x, y in [(-10,-11),(-3,-14),(4,-14)]:
        body += path(f'M{x-2} {y+2} q0 -7 2 -8 q3 1 4 7Z', CLAW, INK, 1.1)
    return group(f'translate({128-side*44+dx} {194+dy}) scale({side} 1) rotate({-21+pitch})', body)


def sparkle(x,y,r, color='#f9bf50'):
    return group(f'translate({x} {y}) scale({r/10})', path('M0 -10 Q1 -2 8 0 Q1 2 0 10 Q-2 2 -8 0 Q-2 -2 0 -10Z', color,'#c39249',1))


def frame(action, i):
    n = COUNTS[action]; phase = 2*math.pi*i/n
    s, c = math.sin(phase), math.cos(phase)
    ease = (1-c)/2
    dx=dy=tilt=0; sx=sy=1; left=right=0; fdx=fdy=pitch=0; face=0
    back=''; fore=''; mouth='smile'; mug=False
    if action=='hello':
        right=70+28*s; tilt=-4+2*c; face=-3
        fore=sparkle(192+3*c,88-4*s,6)+sparkle(201,96+s,3)
    elif action=='jump':
        dy=[0,-11,-31,-17,1][i]; sy=[.93,1.03,1.02,.97,.90][i]; sx=2-sy
        left=right=[-10,25,67,42,-6][i]; fdy=[0,-2,-6,-1,0][i]; pitch=left/6
        mouth='cheer'
    elif action=='run':
        dx=9*s; dy=-7*abs(s); tilt=6+2*c; left=25*s; right=-left
        fdx=7*s; fdy=7*c; pitch=27*s; face=5
        for x,y,w in [(36,165,14),(44,174,11)]:
            back+=path(f'M{x+4*s} {y}h{w}', 'none','#83a4a7',2.8)
    elif action=='shake':
        tilt=9*s; dx=4*s; face=6*s; left=8+7*c; right=8-7*c
        fore=path('M48 116q-5 7 -2 13 M207 114q5 6 3 12','none','#87a8a8',2)
    elif action=='stretch':
        left=right=25+80*ease; sy=1+.06*ease; sx=1-.04*ease; mouth='yawn'; tilt=3*s
    elif action=='sleep':
        sy=.72+.026*c; sx=1.05; tilt=-8; left=-19; right=-24; mouth='yawn'
        for j,(x,y,k) in enumerate([(166,91,.65),(180,77,1)]):
            fore+=group(f'translate({x+2*s} {y-3*ease}) scale({k})',path('M0 0h10L0 10h11','none','#6997a9',2.8))
    elif action=='drink':
        right=-43; left=-19+5*s; mug=True; face=4; tilt=-2*ease+2*s; mouth='sip'
    elif action=='toilet':
        # White ceramic tank, seat and pedestal behind a compact sitting pose.
        back+=path('M158 146h40q5 0 5 6v33q0 7 -7 7h-31Z','#d7eeeb','#658c91',2.8)
        back+=path('M153 185h46q-2 13 -16 16l2 7h-42l5-13Z','#eef8f4','#658c91',2.5)
        back+=path('M158 148h44 M191 154h6','none','#658c91',2.4)
        sy=.82+.025*c; sx=.95; dx=-5; dy=-6; left=-12; right=-20; tilt=2*s
        fore+=group(f'translate(0 {2*s})',path('M176 120q-4 7 -3 9q2 4 5 0q2 -3 -2 -9Z','#91cadb','#608f9f',1.3))
    elif action=='offwork':
        dy=-9*ease; tilt=5*s; left=65+15*s; right=65-15*s; mouth='cheer'
        for x,y,r in [(49,105,5),(199,92,8),(182,56,4)]:
            back+=sparkle(x+3*s,y+4*c,r*(1+.16*s))
        for x,y,col,a in [(62,79,'#da8982',24),(196,118,'#7fb4a9',-30),(154,50,'#d69ca9',38)]:
            back+=group(f'translate({x+2*s} {y-7*ease}) rotate({a+15*c})',path('M0 0v5','none',col,3))

    body=arm(1,left)+arm(-1,right)
    # Continuous pear silhouette and short pointed ears; the belly meets the bib.
    body+=path('M77 127 C74 115 73 98 79 89 L78 64 Q78 58 83 61 L101 73 Q127 61 152 73 L171 60 Q176 57 176 63 L176 88 Q187 103 180 126 C193 141 203 164 199 180 Q195 206 162 207 L96 207 Q61 205 57 182 C53 163 62 141 77 127Z', FUR, INK,3)
    body+=path('M60 178 Q62 202 97 201 L162 201 Q190 200 198 177 Q197 201 171 205 Q147 212 94 205 Q65 206 60 186Z',SHADE)
    body+=path('M85 118 Q83 104 97 94 Q107 86 118 88 L128 98 L139 88 Q151 85 161 96 Q174 105 171 118 Q169 127 162 132 C181 142 189 159 187 177 C185 195 160 201 129 201 C94 200 72 193 69 177 C66 159 76 142 94 132 Q87 126 85 118Z',CREAM)
    body+=path('M70 177 C80 199 156 207 184 181 Q178 200 134 201 Q78 203 70 180Z',CREAM_SHADOW)
    features=path('M96 107 Q103 106 111 110 M145 110 Q153 106 160 107','none',INK,3.4)
    if mouth=='smile':
        features+=path('M116 122 Q127 127 140 121','none',INK,2.5)
        features+=path('M118 122l2 -6 3 7 M134 123l3 -7 2 6',CLAW,INK,1.2)
    elif mouth=='cheer':
        features+=path('M116 119Q129 123 141 118Q141 132 129 132Q119 131 116 119Z','#81545a',INK,2)
        features+=path('M119 120l3 6 2-5 M134 121l3 4 2-6',CLAW,INK,1)
    else:
        features+=oval(129,122,4.4 if mouth=='sip' else 6,5 if mouth=='sip' else 7,'#845b5f',INK,2)
        features+=path('M122 118l2 -5 2 5',CLAW,INK,1.2)
    body+=group(f'translate({face*.45} 0)', features)
    if mug:
        body+=group(f'translate({-7*ease} {-20*ease}) rotate({-12*ease} 152 148)',
                    path('M161 140q14 -4 12 5q-1 7 -11 7','none','#486e80',4)+
                    path('M138 137h25v18q0 5 -6 5h-13q-5 -1 -5 -6Z','#aad7df','#486e80',2)+
                    oval(150.5,137.5,12.5,3.5,'#8a6454','#486e80',1.7)+
                    path('M162 155q5 -7 11 -6q6 2 4 7q-4 5 -12 6Z',FUR,INK,1.8))
    body+=foot(1,fdx,fdy,pitch)+foot(-1,-fdx,-fdy,-pitch)
    body=group(f'translate({128+dx} {209+dy}) rotate({tilt}) scale({sx} {sy}) translate(-128 -209)',body)
    shadow=oval(128,211,41-5*ease if action=='jump' else 41,3.5,'#997b5f')
    return '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'+shadow+back+body+fore+'</svg>'


if __name__=='__main__':
    with TemporaryDirectory() as tmp:
        src=Path(tmp)/'frame.svg'
        for action, count in COUNTS.items():
            dest=OUT/action; dest.mkdir(exist_ok=True,parents=True)
            for i in range(count):
                src.write_text(frame(action,i),encoding='utf8')
                subprocess.run(['sips','-s','format','png',str(src),'--out',str(dest/f'{i:02}.png')],check=True,stdout=subprocess.DEVNULL)
