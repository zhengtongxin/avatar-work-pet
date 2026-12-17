"""Render the hand-drawn Cinnamoroll poses (Python 3 + Pillow)."""
from math import sin, cos, pi, radians
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'Resources/Frames/cinnamoroll'
ACTIONS = {'idle':1, 'hello':5, 'drink':5, 'jump':5, 'run':8, 'shake':5,
           'sleep':5, 'stretch':4, 'toilet':10, 'offwork':8}
S = 4
INK, BLUE, WHITE, SHADE = '#666b86', '#399bc5', '#fffefd', '#e4f0fa'
PINK, LIGHT, MINT = '#ffbdce', '#fff6f9', '#a9e4e4'


def draw(action, i, count):
    im = Image.new('RGBA', (256*S, 256*S)); d = ImageDraw.Draw(im)
    t = 2*pi*i/count; a = sin(t); b = cos(t)
    x = y = angle = 0; sx = sy = 1
    def tr(p):
        X,Y = (p[0]-128)*sx,(p[1]-210)*sy; r = radians(angle)
        return (S*(128+x+X*cos(r)-Y*sin(r)), S*(210+y+X*sin(r)+Y*cos(r)))
    def line(pts, color=INK, w=2):
        pp = [tr(p) for p in pts]; W = max(1,round(w*S)); d.line(pp,fill=color,width=W,joint='curve')
        for X,Y in (pp[0],pp[-1]): d.ellipse((X-W/2,Y-W/2,X+W/2,Y+W/2),fill=color)
    def poly(pts, fill, edge=INK, w=2.3):
        d.polygon([tr(p) for p in pts],fill=fill)
        if edge: line(pts+[pts[0]],edge,w)
    def path(start, segments, fill=None, edge=INK,w=2.3):
        pp=[start]; last=start
        for x1,y1,x2,y2,x3,y3 in segments:
            for j in range(1,17):
                k=j/16; h=1-k; pp.append((h**3*last[0]+3*h*h*k*x1+3*h*k*k*x2+k**3*x3,h**3*last[1]+3*h*h*k*y1+3*h*k*k*y2+k**3*y3))
            last=(x3,y3)
        if fill: poly(pp,fill,edge,w)
        elif edge: line(pp,edge,w)
    def oval(cx,cy,rx,ry,fill,edge=None,w=2.3,rot=0):
        rr=radians(rot); pp=[]
        for j in range(72):
            q=2*pi*j/72; X=rx*cos(q); Y=ry*sin(q); pp.append((cx+X*cos(rr)-Y*sin(rr),cy+X*sin(rr)+Y*cos(rr)))
        poly(pp,fill,edge,w)
    def star(cx,cy,r,col):
        poly([(cx+sin(j*pi/4)*r*(.28 if j%2 else 1),cy-cos(j*pi/4)*r*(.28 if j%2 else 1)) for j in range(8)],col,None)
    def limb(cx,cy,rx,ry,rot): oval(cx,cy,rx,ry,WHITE,INK,2.2,rot)

    jump = [0,0,35,18,0][i%5] if action=='jump' else 0
    oval(128,211,35-jump*.34,4.0-jump*.038,(96,85,117,48))
    if action=='sleep':
        path((66,197),[(75,180,166,177,181,188),(203,201,182,214,149,214),(110,218,57,216,66,197)],'#c6ddf4','#93aac7',2)
        path((73,205),[(95,213,153,215,178,204)],edge='#eff6ff',w=2)
    if action=='toilet':
        # A powder-blue porcelain potty, with a raised back and a flared foot.
        path((83,164),[(81,152,85,145,91,145),(104,144,98,166,109,169),(133,171,151,167,165,170),(175,188,161,197,150,199),(147,203,150,205,157,208),(159,212,107,214,105,210),(110,204,114,203,112,198),(91,195,82,182,83,164)],'#b6dfed','#6389a6')
        path((93,181),[(110,188,146,188,163,179)],edge='white',w=2.7)
    if action=='jump': sy=[1,.79,1.06,1,.86][i]; sx=[1,1.09,.95,.98,1.06][i]; y=-jump
    elif action=='run': angle=6+2*a; x=4*a+2*b; y=-6*abs(a); sx=.93
    elif action=='stretch': sy=[.96,1.06,1.13,1.01][i]; angle=[-2,-6,-4,2][i]
    elif action=='sleep': sy=.71+.018*b; angle=-11; x=-2; y=-4
    elif action=='toilet': sy=.86+.018*a; y=-23; angle=2*a
    elif action=='offwork': angle=3.5*a; x=2*b; y=-3*abs(a)
    elif action=='drink': angle=[-1,-3,-6,-4,1][i]; sy=1-.025*(1-b)
    elif action=='hello': angle=[-2,0,-3,-1,1][i]
    elif action=='shake': angle=7*a; x=3*a; sx=.95
    # Cinnamon roll tail: an outside curl and an unbroken inward spiral.
    path((144,183),[(153,182,154,169,168,166),(185,162,191,179,184,190),(178,201,162,202,149,197),(145,194,143,189,144,183)],WHITE)
    path((158,189),[(169,195,182,187,180,179),(178,171,166,172,165,180),(165,184,171,186,173,181)],edge='#a1acc2',w=2.2)
    path((110,149),[(116,143,142,144,148,153),(155,163,154,175,159,186),(164,202,148,208,130,207),(109,210,94,200,98,187),(103,176,99,161,110,149)],WHITE)
    path((104,194),[(119,200,141,202,156,191),(152,205,112,211,104,194)],SHADE,None)
    step = 8*a if action in ('run','offwork') else 0
    limb(109-step*.7,201-step*.65,13,8,-11+step*2); limb(146+step*.7,201+step*.65,13,8,11-step*2)
    # Ears are independent, soft tapered shapes rather than two rigid ovals.
    flip = 16*a if action in ('shake','run','hello') else 0
    for side in [-1,1]:
        fl=flip*side + (jump*.65 if action=='jump' else (13 if action=='stretch' else 0));
        def earpoint(u,v): return (128+side*u,v-fl*(max(u-44,0)/60))
        def earpath(start,segments,fill,edge,w):
            altered=[sum((earpoint(*seg[k:k+2]) for k in (0,2,4)),()) for seg in segments];path(earpoint(*start),altered,fill,edge,w)
        earpath((42,96),[(62,87,72,99,82,111),(88,118,95,126,101,132),(114,147,104,160,91,160),(72,161,61,146,54,128),(50,119,47,113,40,110)],WHITE,INK,2.4)
        earpath((68,138),[(81,152,96,160,103,144),(102,164,80,161,68,138)],SHADE,None,0)
    # Broad, slightly pear-shaped white head, blue eyes, cheek ovals and tiny W smile.
    path((71,115),[(71,90,92,75,116,74),(135,70,157,74,170,84),(183,93,188,104,188,118),(192,135,181,147,166,153),(149,159,106,161,88,151),(75,146,65,134,71,115)],WHITE)
    path((80,143),[(102,157,153,160,179,144),(167,159,103,167,80,143)],SHADE,None)
    closed=action=='sleep' or (action=='stretch' and i in (1,2)) or (action=='drink' and i==2)
    for side in [-1,1]:
        cx=128+side*27; cy=121
        if closed: path((cx-5,cy),[(cx-3,cy+5,cx+3,cy+5,cx+5,cy)],edge=BLUE,w=2.8)
        else:
            oval(cx,cy,4.2,5.1,BLUE);oval(cx-.9,cy-1.8,1.1,1.35,'#e9fbff')
        oval(128+side*40,134,8.6,4.5,PINK,None,2,-side*5)
        line([(128+side*40-3,134.3),(128+side*40-.8,132.5)],'#ffe9ef',1.5)
    if action=='stretch' and i==2: oval(128,136,3.5,4.5,PINK,INK,1.5)
    else: path((121,132),[(121,137,126,138,128,133),(130,138,135,137,135,132)],edge=BLUE,w=2.2)
    # Arms overlap the face edge on raised poses and meet the props.
    if action=='hello':
        limb(103,177,8,11,-23); limb(154+2*b,161-4*a,8,14,28+20*a)
        star(179,163-6*a,4.5,'#eca757');star(185,155-4*a,2.6,'#ffcf7f')
    elif action=='stretch' or action=='jump':
        h = ([171,154,148,165][i] if action=='stretch' else [174,179,151,154,177][i]);limb(100,h,8,13,-42);limb(155,h,8,13,42)
    elif action=='drink':
        h=[0,13,34,23,4][i]; H=171-h
        oval(150,H+8,8,7,MINT,INK,2);oval(150,H+8,4,3.5,WHITE)
        path((118,H),[(126,H-3,137,H-3,146,H),(148,H+18,141,H+22,133,H+22),(123,H+21,117,H+15,118,H)],MINT)
        oval(132,H,14,3,'#c8edf0',INK,1.7);oval(132,H,10.5,1.5,'#bc8e72');star(133,H+10,4,'white')
        limb(115,H+10,8,6,-20); limb(149,H+12,7,5,25)
    elif action=='offwork':
        # A café satchel with a brass clasp swings with each step.
        line([(102,154),(147,185)],'#97765f',4.2);limb(101,172,8,11,-30);limb(151,175,8,11,18)
        path((139,183),[(139,178,160,176,164,181),(168,186,166,198,162,200),(154,203,142,202,138,197),(137,193,136,187,139,183)],'#edb981','#916f66',2)
        path((139,184),[(145,192,155,192,165,182)],edge='#916f66',w=1.7);oval(152,190,2,2.2,'#ffe398')
    elif action=='run': limb(108+5*a,175+4*a,8,12,-32-18*a);limb(148-5*a,173-4*a,8,12,32-18*a)
    elif action=='sleep': limb(114,178,11,7,-11);limb(137,178,11,7,11)
    else: limb(102,174,8,11,-26);limb(151,174,8,11,26)
    # Screen-space cues stay upright while the puppy leans or dozes.
    angle=x=y=0; sx=sy=1
    if action=='sleep':
        for j in range(2):
            X=167+j*13; Y=114-j*13-3*a; sz=6+j*2; line([(X,Y),(X+sz,Y),(X,Y+sz),(X+sz,Y+sz)],'#83a5cb',2.2)
    if action=='toilet':
        for k in range(2):
            r=3+k; X=189+10*k+2*a; Y=166-11*k-4*b; oval(X,Y,r,r,'#f1feff','#95c9d6',1.3)
    return im.resize((256,256), Image.Resampling.LANCZOS)


if __name__ == '__main__':
    for action,count in ACTIONS.items():
        (OUT/action).mkdir(parents=True,exist_ok=True)
        for i in range(count): draw(action,i,count).save(OUT/action/f'{i:02d}.png',optimize=True)
