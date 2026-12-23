"""Paints the backgrounds. Needs: pip install cairocffi opencv-python numpy"""
import os
import cairocffi as C, numpy as np, cv2, math, random
S=1.5; W,H=1920,1080; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','art','')
rng=np.random.default_rng(5); random.seed(5)
def surf():
    s=C.ImageSurface(C.FORMAT_ARGB32,W,H); c=C.Context(s); c.scale(S,S); return s,c
def arr(s): return np.frombuffer(s.get_data(),np.uint8).reshape(H,W,4).astype(np.float32)/255
def fbm(scale,oct=5,seed=0):
    r=np.random.default_rng(seed); o=np.zeros((H,W),np.float32); a=1;t=0
    for i in range(oct):
        n=max(2,int(scale*2**i)); g=r.random((max(2,n*9//16)+1,n+1)).astype(np.float32)
        o+=a*cv2.resize(g,(W,H),interpolation=cv2.INTER_CUBIC); t+=a; a*=.55
    return o/t
FX,FY,FW,FH=48,150,1184,530
def poly(c,p): c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.close_path()
# --- height + colour maps for the floor, lit afterwards like a relief
hs,hc=surf(); hc.set_source_rgb(0,0,0); hc.paint()
cs,cc=surf(); cc.set_source_rgb(.10,.08,.075); cc.paint()
def stone(x,y,w,h,base):
    j=lambda:random.uniform(-1.3,1.3); g=1.6
    p=[(x+g+j(),y+g+j()),(x+w-g+j(),y+g+j()),(x+w-g+j(),y+h-g+j()),(x+g+j(),y+h-g+j())]
    v=random.uniform(.80,1.14); t=random.uniform(-.018,.018)
    poly(cc,p); cc.set_source_rgb(max(0,base[0]*v+t),base[1]*v,max(0,base[2]*v-t)); cc.fill()
    poly(hc,p); k=random.uniform(.55,.75); hc.set_source_rgb(k,k,k); hc.fill_preserve(); hc.set_line_width(2.2); hc.set_source_rgb(k*.72,k*.72,k*.72); hc.stroke()
def split(x,y,w,h):
    if w<58 and h<52 or (w<96 and h<80 and random.random()<.30): return stone(x,y,w,h,(.26,.215,.195))
    if w/h>random.uniform(.9,1.5): k=random.uniform(.36,.64)*w; split(x,y,k,h); split(x+k,y,w-k,h)
    else: k=random.uniform(.36,.64)*h; split(x,y,w,k); split(x,y+k,w,h-k)
for gy in range(3):
    for gx_ in range(5): split(-20+gx_*264,FY-10+gy*190,264,190)
# cracks
for c0,col in((cc,(.09,.07,.065)),(hc,(.1,.1,.1))): pass
for _ in range(46):
    x,y=random.uniform(60,1220),random.uniform(160,670); a=random.uniform(0,6.28); pts=[(x,y)]
    for i in range(random.randint(4,9)): a+=random.uniform(-.7,.7); x+=math.cos(a)*random.uniform(6,15); y+=math.sin(a)*random.uniform(4,10); pts.append((x,y))
    for c0,k in((cc,.10),(hc,.15)):
        c0.move_to(*pts[0]); [c0.line_to(*q) for q in pts[1:]]; c0.set_line_width(random.uniform(.7,1.6)); c0.set_source_rgb(k,k*.8,k*.75); c0.stroke()
# --- medallion: a staring mask ringed by rays, inlaid metal
CX,CY=640,415; SQ=.80
gold=(.40,.31,.155); dark=(.135,.105,.105); red=(.165,.075,.08)
def ell(c,r,lw=None,col=None,h=None):
    c.save(); c.translate(CX,CY); c.scale(1,SQ); c.new_path(); c.arc(0,0,r,0,2*math.pi); c.restore()
    c.set_source_rgb(*col)
    if lw: c.set_line_width(lw); c.stroke()
    else: c.fill()
def both(f):
    f(cc,False); f(hc,True)
def hv(v): return (v,v,v)
for r,lw,col,h in((236,None,dark,.52),(236,5,gold,.86),(224,1.6,gold,.8),(172,None,(.20,.15,.14),.6),(172,3.5,gold,.86),(104,None,red,.55),(104,3.5,gold,.86),(96,1.2,gold,.8)):
    ell(cc,r,lw,col); ell(hc,r,lw,hv(h))
def P(a,r): return (CX+math.cos(a)*r,CY+math.sin(a)*r*SQ)
for i in range(32):
    a=2*math.pi*i/32
    big=i%2==0
    p=[P(a-.045,176),P(a,220 if big else 202),P(a+.045,176)]
    for c0,col in((cc,gold if big else (.29,.225,.125)),(hc,hv(.84))): poly(c0,p); c0.set_source_rgb(*col); c0.fill()
for i in range(16):
    a=2*math.pi*(i+.5)/16
    p=[P(a,108),P(a+.10,138),P(a,168),P(a-.10,138)]
    for c0,col in((cc,(.20,.085,.085) if i%2 else (.20,.165,.15)),(hc,hv(.7))): poly(c0,p); c0.set_source_rgb(*col); c0.fill_preserve(); c0.set_source_rgb(*(gold if c0 is cc else hv(.86))); c0.set_line_width(1.6); c0.stroke()
def mask(c0,isH):
    c0.save(); c0.translate(CX,CY-2); c0.scale(.62,.62*SQ)
    c0.move_to(0,-112); c0.curve_to(60,-108,96,-70,86,-20); c0.curve_to(80,50,40,110,0,128); c0.curve_to(-40,110,-80,50,-86,-20); c0.curve_to(-96,-70,-60,-108,0,-112); c0.close_path()
    c0.set_source_rgb(*(hv(.8) if isH else (.27,.235,.20))); c0.fill_preserve(); c0.set_source_rgb(*(hv(.9) if isH else gold)); c0.set_line_width(6); c0.stroke()
    for s in(-1,1):
        c0.save(); c0.translate(s*36,-10); c0.rotate(s*.16); c0.scale(1,.62); c0.arc(0,0,23,0,6.283); c0.restore(); c0.set_source_rgb(*(hv(.35) if isH else (.07,.05,.05))); c0.fill()
    c0.move_to(-24,74); c0.line_to(24,74); c0.set_line_width(7); c0.stroke()
    c0.move_to(30,-108); c0.line_to(12,-76); c0.line_to(34,-52); c0.line_to(20,-30); c0.set_line_width(5); c0.stroke(); c0.restore()
both(mask)
# --- worn carpet from left gate to right gate, broken by the medallion
def carpet(x0,x1):
    for c0,isH in((cc,0),(hc,1)):
        n=60; top=[(x0+(x1-x0)*i/n,CY-47+random.uniform(-1,1)) for i in range(n+1)]; bot=[(x0+(x1-x0)*i/n,CY+47+random.uniform(-1,1)) for i in range(n,-1,-1)]
        poly(c0,top+bot); c0.set_source_rgb(*(hv(.68) if isH else (.165,.062,.07))); c0.fill()
        for off,lw,col in((38,3.2,gold),(32,1.2,gold)):
            for s in(-1,1): c0.move_to(x0,CY+s*off); c0.line_to(x1,CY+s*off); c0.set_line_width(lw); c0.set_source_rgb(*(hv(.75) if isH else tuple(v*.8 for v in col))); c0.stroke()
        x=x0+22
        while x<x1-8:
            poly(c0,[(x,CY-15),(x+10,CY),(x,CY+15),(x-10,CY)]); c0.set_source_rgb(*(hv(.73) if isH else (.27,.20,.11))); c0.set_line_width(1.6); c0.stroke(); x+=34
carpet(10,402); carpet(878,1270)
col=arr(cs)[:,:,2::-1].copy(); hgt=arr(hs)[:,:,0].copy()
n1=fbm(10,6,1); n2=fbm(60,4,2); n3=fbm(4,4,3); fine=rng.random((H,W)).astype(np.float32)
hgt+= (n2-.5)*.16+(cv2.GaussianBlur(fine,(0,0),1.1)-.5)*.16
hgt=cv2.GaussianBlur(hgt,(0,0),.9)
gx=cv2.Sobel(hgt,cv2.CV_32F,1,0,ksize=3); gy=cv2.Sobel(hgt,cv2.CV_32F,0,1,ksize=3)
light=np.clip(1-(gx*.35+gy*.55)*.62,.45,1.6)
col*=light[...,None]
col*=(.80+.42*n1)[...,None]
# grime, damp patches, moss near the walls
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); ux=xx/S; uy=yy/S
edge=np.minimum.reduce([ux-FX,FX+FW-ux,uy-FY,FY+FH-uy]); near=np.clip(1-edge/110,0,1)
m=np.clip((n3-.52)*6,0,1)*np.clip(near*1.3,0,1)*.55; moss=np.array([.13,.165,.095]); col=col*(1-m[...,None])+moss*light[...,None]*m[...,None]
wear=np.clip((fbm(14,5,9)-.5)*5,0,1)*.55; g=col.mean(2,keepdims=True); col=col*(1-wear[...,None])+(g*np.array([1.05,.97,.9]))*wear[...,None]
# occlusion at the walls, darker overall falloff
ao=np.clip(edge/46,0,1)**.6; top=np.clip((uy-FY)/64,0,1)**.7
col*=(.42+.58*ao)[...,None]*(.45+.55*top)[...,None]
# --- walls
ws,wc=surf()
def wall(p,g): poly(wc,p); wc.set_source_rgb(*g); wc.fill()
wall([(0,0),(1280,0),(1280,150),(0,150)],(.115,.09,.095))
for ry in range(80,150,18):
    x=-random.uniform(0,40)
    while x<1280:
        w=random.uniform(30,54); v=random.uniform(.8,1.25); wall([(x+1,ry+1),(x+w-1,ry+1),(x+w-1,ry+17),(x+1,ry+17)],(.135*v,.105*v,.108*v)); x+=w
def lin(x0,y0,x1,y1,st):
    g=C.LinearGradient(x0,y0,x1,y1); [g.add_color_stop_rgba(a,*c) for a,c in st]; return g
for px in(20,144,268,392,516-24,722+24,846,970,1094,1218):
    if abs(px+21-640)<84: continue
    w=44
    wc.rectangle(px,60,w,90); wc.set_source(lin(px,0,px+w,0,[(0,(.13,.10,.10,1)),(.3,(.36,.28,.255,1)),(.55,(.25,.19,.18,1)),(1,(.07,.055,.06,1))])); wc.fill()
    for i in range(1,4): wc.move_to(px+w*i/4,60); wc.line_to(px+w*i/4,134); wc.set_line_width(1.6); wc.set_source_rgba(.05,.035,.04,.75); wc.stroke()
    for (bx,by,bw,bh) in((px-5,132,w+10,8),(px-9,140,w+18,12)):
        wc.rectangle(bx,by,bw,bh); wc.set_source(lin(bx,0,bx+bw,0,[(0,(.18,.14,.13,1)),(.35,(.42,.33,.29,1)),(1,(.10,.08,.08,1))])); wc.fill()
        wc.move_to(bx,by+.7); wc.line_to(bx+bw,by+.7); wc.set_line_width(1.2); wc.set_source_rgba(.62,.50,.40,.6); wc.stroke()
# side and bottom walls: thick tops with a lit lip
for r in((0,150,FX,680-150+40),(FX+FW,150,48,570),(0,680,1280,40)):
    x,y0,w,h=r; wc.rectangle(*r); wc.set_source_rgb(.088,.068,.072); wc.fill()
def blocks(x0,y0,w,h,vert):
    p=0; L=h if vert else w
    while p<L:
        d=random.uniform(34,66); v=random.uniform(.85,1.3); a=(x0+2,y0+p+1,w-4,d-2) if vert else (x0+p+1,y0+2,d-2,h-4)
        wc.rectangle(*a); wc.set_source_rgb(.125*v,.098*v,.10*v); wc.fill_preserve(); wc.set_line_width(1); wc.set_source_rgba(.32,.25,.22,.35); wc.stroke(); p+=d
blocks(4,150,20,570,1); blocks(25,150,22,570,1); blocks(1233,150,22,570,1); blocks(1256,150,20,570,1); blocks(0,681,1280,19,0); blocks(0,700,1280,20,0)
for a,b in(((FX,150),(FX,680)),((FX+FW,150),(FX+FW,680)),((FX,680),(FX+FW,680))): wc.move_to(*a); wc.line_to(*b); wc.set_line_width(3); wc.set_source_rgb(.40,.30,.20); wc.stroke()
# gates: black mouths with carved posts and steps
def gate(x,y,dx,dy):
    ax,ay=-dy,dx; hw=58
    e=(x,y); q=lambda a,b:(e[0]+ax*a+dx*b,e[1]+ay*a+dy*b)
    wall([q(-hw,0),q(hw,0),q(hw,-90),q(-hw,-90)],(.02,.014,.016))
    for i in range(4): wall([q(-hw,-i*9),q(hw,-i*9),q(hw,-i*9-8),q(-hw,-i*9-8)],tuple(v*(1-i*.24) for v in(.20,.155,.14)))
    for s in(-1,1):
        for r0,cg in((13,(.09,.07,.07)),(11,(.40,.31,.20)),(7,(.62,.48,.24)),(3,(.85,.70,.40))): wc.arc(*q(s*(hw+4),0),r0,0,6.283); wc.set_source_rgb(*cg); wc.fill()
gate(640,150,0,1); gate(640,680,0,-1); gate(48,415,1,0); gate(1232,415,-1,0)
wa=arr(ws); a=wa[...,3:4]; wcol=wa[:,:,2::-1]*(.72+.55*n2)[...,None]*(.9+.25*(fine-.5))[...,None]
col=col*(1-a)+wcol
# rubble and candles along the edges
rs,rc=surf()
def rock(x,y,r):
    n=7; p=[(x+math.cos(k*6.283/n)*r*random.uniform(.75,1.15),y+math.sin(k*6.283/n)*r*.7*random.uniform(.75,1.15)) for k in range(n)]
    rc.save(); rc.translate(2,3); poly(rc,p); rc.set_source_rgba(0,0,0,.5); rc.fill(); rc.restore()
    v=random.uniform(.8,1.2); poly(rc,p); rc.set_source_rgb(.23*v,.185*v,.165*v); rc.fill()
    poly(rc,[(a_*.62+x*.38-r*.12,b_*.62+y*.38-r*.16) for a_,b_ in p]); rc.set_source_rgb(.35*v,.285*v,.25*v); rc.fill()
for cx,cy in((78,186),(1200,190),(84,652),(1196,648),(330,664),(1010,664)):
    for _ in range(11): rock(cx+random.gauss(0,24),min(max(cy+random.gauss(0,9),168),668),random.uniform(2.5,9))
ra=arr(rs); a=ra[...,3:4]; col=col*(1-a)+ra[:,:,2::-1]
col=np.clip(col*1.10,0,1)**.95
cv2.imwrite(OUT+'hall.png',(np.clip(col,0,1)[:,:,::-1]*255).astype(np.uint8))
# --- light through tall windows, white; coloured per act in the engine
ls,lc=surf()
for wx in(150,395,835,1080):
    lc.save(); lc.transform(C.Matrix(1,0,-.55,1,wx+210,176)); 
    w,h=112,300
    for i in range(3):
        x=i*(w/3)+3; ww=w/3-6; top=34 if i==1 else 52
        lc.new_path(); lc.move_to(x,h); lc.line_to(x,top); lc.curve_to(x,top-16,x+ww/2,top-34,x+ww/2,top-34); lc.curve_to(x+ww/2,top-34,x+ww,top-16,x+ww,top); lc.line_to(x+ww,h); lc.close_path(); lc.set_source_rgba(1,1,1,1); lc.fill()
        for yy_ in range(90,h,58): lc.rectangle(x-1,yy_,ww+2,5); lc.set_operator(C.OPERATOR_CLEAR); lc.fill(); lc.set_operator(C.OPERATOR_OVER)
    lc.restore()
L=arr(ls)[...,3]; soft=cv2.GaussianBlur(L,(0,0),3.2)*.75+cv2.GaussianBlur(L,(0,0),22)*.5
fade=np.clip(1-(uy-165)/330,0,1)**.8*np.clip((uy-150)/22,0,1)*np.clip((ux-FX)/8,0,1)*np.clip((FX+FW-ux)/8,0,1)
L=np.clip(soft*fade*(.72+.5*n1)*light**1.5,0,1)
im=np.dstack([L*255]*3).astype(np.uint8); cv2.imwrite(OUT+'windows.png',im)
