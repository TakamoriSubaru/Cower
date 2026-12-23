"""Paints the backgrounds. Needs: pip install cairocffi opencv-python numpy"""
import os
import cairocffi as C, numpy as np, cv2, math, random
W,H=1920,1080; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','art',''); random.seed(11)
def arr(s): return np.frombuffer(s.get_data(),np.uint8).reshape(-1,s.get_width(),4).astype(np.float32)/255
def new(w=W): s=C.ImageSurface(C.FORMAT_ARGB32,w,H); return s,C.Context(s)
def fbm(scale,oct=5,seed=0,w=W):
    r=np.random.default_rng(seed); o=0;a=1;t=0
    for i in range(oct):
        n=int(scale*2**i); g=r.random((n*9//16+2,n+1)).astype(np.float32); o=o+a*cv2.resize(g,(w,H),interpolation=cv2.INTER_CUBIC); t+=a; a*=.55
    return o/t
# back: a nave of tall windows and columns in fog
s,c=new()
g=C.LinearGradient(0,0,0,H); [g.add_color_stop_rgb(*v) for v in((0,.030,.026,.034),(.55,.105,.078,.088),(1,.035,.026,.028))]; c.set_source(g); c.paint()
def window(x,y,w,h,b):
    for i in range(3):
        ww=w/3-w*.05; xx=x-w/2+i*w/3+w*.025; top=y-(w*.32 if i==1 else 0)
        c.move_to(xx,y+h); c.line_to(xx,top); c.curve_to(xx,top-ww*.8,xx+ww/2,top-ww*1.5,xx+ww/2,top-ww*1.5); c.curve_to(xx+ww/2,top-ww*1.5,xx+ww,top-ww*.8,xx+ww,top); c.line_to(xx+ww,y+h); c.close_path()
        g=C.LinearGradient(0,top-ww,0,y+h); g.add_color_stop_rgb(0,.50*b,.60*b,.72*b); g.add_color_stop_rgb(1,.62*b,.36*b,.30*b); c.set_source(g); c.fill()
        c.set_source_rgb(.05,.04,.05); c.set_line_width(w*.018)
        for k in range(1,7): c.move_to(xx,top+(y+h-top)*k/7); c.line_to(xx+ww,top+(y+h-top)*k/7); c.stroke()
        c.move_to(xx+ww/2,top-ww); c.line_to(xx+ww/2,y+h); c.stroke()
for x,w,b in((960,210,.62),(610,170,.50),(1310,170,.50),(300,150,.36),(1620,150,.36),(40,130,.24),(1880,130,.24)): window(x,300-w*.4,w,330+w*.4,b)
for x,w in((785,64),(1135,64),(455,88),(1465,88),(160,120),(1760,120)):
    g=C.LinearGradient(x-w/2,0,x+w/2,0); [g.add_color_stop_rgb(*v) for v in((0,.035,.028,.034),(.35,.150,.115,.120),(1,.022,.018,.022))]; c.set_source(g); c.rectangle(x-w/2,0,w,H); c.fill()
    for k in(-.22,.05,.28): c.move_to(x+w*k,0); c.line_to(x+w*k,H); c.set_source_rgba(0,0,0,.35); c.set_line_width(w*.05); c.stroke()
im=arr(s)[:,:,:3].copy(); im=cv2.GaussianBlur(im,(0,0),2.2); glow=cv2.GaussianBlur(np.clip(im-.16,0,1),(0,0),60)*2.6
im+=glow; yy=np.linspace(0,1,H)[:,None,None]; fog=fbm(5,5,3)[...,None]
im=im*(1-.5*np.clip((yy-.35)*2,0,1))+np.array([.105,.080,.112])*fog*np.clip((yy-.3)*2.2,0,1)
im*=(.86+.28*fbm(80,3,8))[...,None]
cv2.imwrite(OUT+'title_back.png',(np.clip(im,0,1)*255).astype(np.uint8))
# hooded crowd, drawn once per row
def hooded(c,x,y,k,cl,mask,eye):
    c.save(); c.translate(x,y); c.scale(k,k)
    def body(): 
        c.move_to(-58,-150); c.curve_to(-120,-120,-150,-20,-165,260); c.line_to(165,260); c.curve_to(150,-20,120,-120,58,-150); c.close_path()
    body(); g=C.LinearGradient(-150,-150,120,200); g.add_color_stop_rgb(0,*[v*1.75 for v in cl]); g.add_color_stop_rgb(.5,*cl); g.add_color_stop_rgb(1,*[v*.35 for v in cl]); c.set_source(g); c.fill()
    for f in(-70,-25,35,85): c.move_to(f*.5,-110); c.curve_to(f*.8,-30,f*1.2,90,f*1.5,260); c.set_source_rgba(0,0,0,.35); c.set_line_width(9); c.stroke()
    def hood(): c.move_to(0,-330); c.curve_to(70,-318,104,-250,100,-190); c.curve_to(98,-140,60,-112,0,-104); c.curve_to(-60,-112,-98,-140,-100,-190); c.curve_to(-104,-250,-70,-318,0,-330); c.close_path()
    hood(); g=C.LinearGradient(-100,-320,90,-110); g.add_color_stop_rgb(0,*[v*2.1 for v in cl]); g.add_color_stop_rgb(1,*[v*.6 for v in cl]); c.set_source(g); c.fill()
    c.save(); c.translate(4,-206); c.scale(.74,.80); c.arc(0,0,96,0,6.283); c.restore(); c.set_source_rgb(.012,.01,.012); c.fill()
    c.save(); c.translate(6,-202); c.rotate(random.uniform(-.10,.10)); c.scale(.56,.56)
    c.move_to(0,-112); c.curve_to(60,-108,96,-70,86,-20); c.curve_to(80,50,40,110,0,128); c.curve_to(-40,110,-80,50,-86,-20); c.curve_to(-96,-70,-60,-108,0,-112); c.close_path()
    g=C.LinearGradient(-80,-60,80,60); g.add_color_stop_rgb(0,*mask); g.add_color_stop_rgb(1,*[v*.42 for v in mask]); c.set_source(g); c.fill()
    for sd in(-1,1):
        c.save(); c.translate(sd*36,-8); c.rotate(sd*-.22); c.scale(1,.55); c.arc(0,0,23,0,6.283); c.restore(); c.set_source_rgb(.02,.015,.02); c.fill()
        if eye: c.arc(sd*36,-7,4.5,0,6.283); c.set_source_rgb(*eye); c.fill()
        c.move_to(sd*14,-20); c.line_to(sd*64,-44); c.set_source_rgb(.02,.015,.02); c.set_line_width(9); c.stroke()
    c.move_to(-22,72); c.line_to(22,72); c.set_line_width(6); c.stroke(); c.restore(); c.restore()
def row(name,n,y,k,cl,mask,eye,blur,jy,weapons):
    s,c=new(2120); xs=[2120*(i+.5)/n+random.uniform(-26,26) for i in range(n)]
    ys=[y+random.uniform(-jy,jy) for _ in xs]
    for x,yy_ in zip(xs,ys):
        if random.random()<weapons:
            sx=x+random.choice((-1,1))*95*k; c.move_to(sx,yy_+200*k); c.line_to(sx+random.uniform(-26,26)*k,yy_-470*k); c.set_source_rgb(*[v*1.3 for v in cl]); c.set_line_width(11*k); c.stroke()
    for x,yy_ in sorted(zip(xs,ys),key=lambda t:t[1]): hooded(c,x,yy_,k*random.uniform(.94,1.07),cl,mask,eye)
    a=arr(s).copy()
    if blur: a=cv2.GaussianBlur(a,(0,0),blur)
    al=np.maximum(a[...,3:],1e-4); rgb=np.clip(a[...,:3]/al,0,1)
    cv2.imwrite(OUT+name,(np.dstack([rgb,a[...,3]])*255).astype(np.uint8))
row('title_far.png',19,760,.44,(.105,.083,.092),(.33,.30,.29),None,1.5,14,.5)
row('title_mid.png',12,900,.68,(.068,.052,.060),(.42,.37,.32),(.55,.13,.11),0.8,18,.45)
row('title_near.png',7,1105,1.12,(.030,.023,.028),(.30,.25,.215),(.80,.16,.13),0,22,.3)
