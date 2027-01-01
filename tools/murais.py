"""Pinturas de parede. Olinda pinta os muros, e as fotos de rua mostram isso em vários pontos da volta: letras de grafite, gente de frevo, um rosto na quina, os bonecos da casa rosa.
Os desenhos daqui são próprios, feitos de formas chapadas; das fotos vêm o lugar, o tamanho e o assunto. Cada um é pintado no plano da fachada, em metros, com a origem no canto de baixo à esquerda."""
import math, random, numpy as np, shapely, shapely.affinity as af
from shapely.geometry import Polygon, Point, LineString, box
from malha import triang
VIVAS=['#2fb0a6','#e0527c','#f2b632','#c8402e','#7a55a8','#3d7cc4','#e8772e','#58a848']
def risco(P,e): return LineString(P).buffer(e/2,quad_segs=2)
def oval(x,y,a,b,g=0.): return af.rotate(af.scale(Point(x,y).buffer(1,quad_segs=5),a,b,origin=(x,y)),g,origin=(x,y))
def junta(*P): return shapely.union_all(P)
class Parede:
    """recebe formas com cor e as põe na parede, cada camada um fio à frente da outra; inc: a rua sobe, a pintura sobe junto"""
    def __init__(s,m,x0,y0,w,h,inc=0.): s.m,s.x0,s.y0,s.w,s.h,s.inc,s.z=m,x0,y0,w,h,inc,.008; s.campo=box(0,0,w,h)
    def pinta(s,P,c,mais=.0006):
        P=P.intersection(s.campo); t=triang(P) if not P.is_empty else []
        s.z+=mais
        if len(t)==0: return
        q=t[:,::-1].reshape(-1,2); s.m.tris('parede',np.c_[s.x0+q[:,0],s.y0+q[:,1]+s.inc*(q[:,0]-s.w/2),np.full(len(q),s.z)].reshape(-1,3,3),c,np.c_[q[:,0],-q[:,1]].reshape(-1,3,2))
def sombrinha(p,x,y,r,g=0.,c=('#f2c230','#d63a34','#2f8f5b','#2f6fb8')):
    """sombrinha de frevo aberta, de gomos coloridos, vista de lado"""
    meia=Point(0,0).buffer(r,quad_segs=6).intersection(box(-r,0,r,r)); po=lambda P:af.translate(af.rotate(P,g,origin=(0,0)),x,y)
    p.pinta(po(risco([(0,.02),(0,-r*1.05),(r*.12,-r*1.18)],r*.07)),'#6b4a33')
    for i in range(6):
        a,b=math.pi*i/6,math.pi*(i+1)/6; p.pinta(po(meia.intersection(Polygon([(0,0),(2*r*math.cos(a),2*r*math.sin(a)),(2*r*math.cos(b),2*r*math.sin(b))]))),c[i%len(c)],.0001)
def confete(p,n,rg):
    for i in range(n): x,y,a=rg.uniform(.05,p.w-.05),rg.uniform(.05,p.h-.05),rg.uniform(0,3.1); p.pinta(Polygon([(x,y),(x+.075*math.cos(a),y+.075*math.sin(a)),(x+.075*math.cos(a+1.2),y+.075*math.sin(a+1.2))]),rg.choice(VIVAS),.00002)
def passista(p,x,k,pele,roupa,lado=1,baixo=False):
    """gente dançando frevo: uma perna esticada, outra dobrada, sombrinha na mão; k: altura em metros"""
    f=lambda P:[(x+lado*a*k,b*k) for a,b in P]; e=.075*k
    if baixo: tr,cb,pe,br=[(0,.30),(.10,.58)],(.13,.70),([(0,.28),(.34,.20),(.62,.03)],[(0,.28),(-.24,.30),(-.18,.03)]),([(.10,.55),(.34,.62),(.42,.84)],[(.10,.55),(-.16,.52),(-.34,.66)])
    else: tr,cb,pe,br=[(0,.46),(.04,.76)],(.06,.89),([(0,.45),(.30,.48),(.56,.62)],[(0,.45),(.07,.24),(-.02,.02)]),([(.04,.74),(.24,.86),(.22,1.0)],[(.04,.74),(-.22,.70),(-.38,.88)])
    p.pinta(junta(*[risco(f(q),e*1.15) for q in pe],*[risco(f(q),e*.85) for q in br]),pele); p.pinta(risco(f(tr),e*2.2),roupa); p.pinta(oval(x+lado*tr[0][0]*k,tr[0][1]*k,.12*k,.085*k),roupa)
    p.pinta(oval(x+lado*cb[0]*k,cb[1]*k,.062*k,.075*k),pele); p.pinta(oval(x+lado*(cb[0]-.012)*k,(cb[1]+.04)*k,.068*k,.045*k),'#2a1d18'); m=br[1][-1]; sombrinha(p,x+lado*m[0]*k,m[1]*k+.02*k,.20*k,18*lado)
def sereia(p,x,k):
    """sereia de cauda verde-água e cabelo solto"""
    f=lambda P:[(x+a*k,b*k) for a,b in P]; V='#36b3a4'; V2='#7ed3c6'; PE='#8d5438'
    p.pinta(junta(oval(x-.10*k,.70*k,.11*k,.17*k,14),oval(x-.13*k,.56*k,.09*k,.13*k,8)),'#231a19'); C=[(0,.44),(.03,.30),(-.06,.16),(-.26,.09),(-.44,.14)]; L=[.17,.16,.13,.10,.06]
    p.pinta(junta(*[risco(f(q),a*k) for q,a in zip(zip(C,C[1:]),L)],Polygon(f([(-.42,.12),(-.66,.36),(-.50,.20)])),Polygon(f([(-.42,.15),(-.68,.02),(-.46,.10)])).buffer(0),oval(x-.57*k,.27*k,.12*k,.04*k,48),oval(x-.56*k,.08*k,.12*k,.04*k,-24)),V)
    for t in np.linspace(.1,.9,7): a=np.interp(t*4,range(5),[q[0] for q in C]); b=np.interp(t*4,range(5),[q[1] for q in C]); p.pinta(risco(f([(a-.035,b+.02),(a,b-.012),(a+.035,b+.02)]),.012*k),V2,.0001)
    p.pinta(junta(risco(f([(0,.44),(.01,.66)]),.13*k),risco(f([(.03,.64),(.15,.76),(.07,.90)]),.055*k),risco(f([(-.02,.64),(-.13,.78),(-.04,.92)]),.055*k),oval(x+.005*k,.775*k,.06*k,.072*k)),PE); p.pinta(oval(x+.01*k,.61*k,.085*k,.05*k),V2); p.pinta(oval(x-.01*k,.815*k,.066*k,.045*k),'#231a19')
def nuvem(p,x,k):
    """nuvem verde-água chovendo, com alguém deitado em cima"""
    f=lambda P:[(x+a*k,b*k) for a,b in P]; p.pinta(junta(risco(f([(-.10,.72),(.14,.90),(.34,.80),(.47,.60)]),.055*k),risco(f([(0,.62),(.20,.34),(.12,.12)]),.07*k),risco(f([(.10,.60),(.36,.42),(.44,.14)]),.07*k),oval(x-.16*k,.76*k,.06*k,.075*k)),'#c2673c')
    p.pinta(junta(oval(x-.22*k,.58*k,.15*k,.10*k),oval(x-.03*k,.63*k,.17*k,.13*k),oval(x+.15*k,.57*k,.14*k,.09*k)),'#2fb0a6')
    for i in range(7): a=-.30+.08*i; b=.36+.07*((i*3)%4); p.pinta(oval(x+a*k,b*k,.012*k,.032*k),'#2fb0a6',.0001)
def rosto(p,x,k,cab='#c96a34'):
    """rosto grande a traço, de cabelo ruivo ao vento"""
    f=lambda P:[(x+a*k,b*k) for a,b in P]; T='#4a2a22'
    p.pinta(junta(oval(x-.02*k,.86*k,.24*k,.12*k,20),oval(x+.22*k,.78*k,.10*k,.20*k,-24),Polygon(f([(-.22,.62),(-.62,.56),(-.30,.78)]))),cab); p.pinta(oval(x,.50*k,.25*k,.36*k),'#f0e3cf'); p.pinta(oval(x,.50*k,.25*k,.36*k).difference(oval(x,.50*k,.235*k,.345*k)),T)
    for s in(-1,1): p.pinta(oval(x+s*.10*k,.56*k,.062*k,.034*k),'#fbf8f0'); p.pinta(oval(x+s*.10*k,.56*k,.024*k,.030*k),T); p.pinta(risco(f([(s*.04,.63),(s*.10,.66),(s*.17,.63)]),.018*k),T,.0001)
    p.pinta(risco(f([(.01,.55),(-.035,.42),(.02,.41)]),.014*k),T); p.pinta(oval(x,.315*k,.075*k,.030*k),'#a5362f'); p.pinta(risco(f([(-.075,.315),(0,.322),(.075,.315)]),.010*k),T,.0001)
def cartola(p,x,k):
    """boneco gigante de cartola, fraque verde e calça branca"""
    f=lambda P:[(x+a*k,b*k) for a,b in P]; V='#1f9468'; P_='#191a1e'
    p.pinta(junta(Polygon(f([(-.075,.42),(-.01,.42),(-.02,.03),(-.065,.03)])),Polygon(f([(.01,.42),(.075,.42),(.065,.03),(.02,.03)]))),'#f0efe8'); p.pinta(junta(oval(x-.06*k,.022*k,.05*k,.02*k),oval(x+.06*k,.022*k,.05*k,.02*k)),P_)
    p.pinta(junta(Polygon(f([(-.10,.76),(.10,.76),(.115,.40),(.045,.44),(0,.40),(-.045,.44),(-.115,.40)])),risco(f([(-.10,.74),(-.145,.58),(-.13,.42)]),.05*k),risco(f([(.10,.74),(.145,.58),(.13,.42)]),.05*k)),V); p.pinta(Polygon(f([(-.035,.77),(.035,.77),(0,.52)])),'#f3f1ea')
    p.pinta(junta(oval(x-.13*k,.405*k,.02*k,.028*k),oval(x+.13*k,.405*k,.02*k,.028*k),oval(x,.825*k,.042*k,.056*k)),'#d9a679'); p.pinta(junta(oval(x,.768*k,.035*k,.012*k),box(x-.042*k,.875*k,x+.042*k,.985*k),oval(x,.875*k,.075*k,.014*k),risco(f([(-.022,.806),(0,.812),(.022,.806)]),.010*k)),P_)
    for i in range(3):
        for s in(-1,1): p.pinta(oval(x+s*.028*k,(.60-.055*i)*k,.008*k,.008*k),'#e9c34a',.0001)
def brincante(p,x,k):
    """figura de maracatu: gola bordada, coroa de fitas e bastão listrado"""
    f=lambda P:[(x+a*k,b*k) for a,b in P]; rg=random.Random(5); p.pinta(oval(x,.66*k,.27*k,.32*k),'#e0a93a'); p.pinta(oval(x,.64*k,.21*k,.26*k),'#d9608f'); p.pinta(junta(risco(f([(-.07,.20),(-.07,.05)]),.05*k),risco(f([(.07,.20),(.07,.05)]),.05*k)),'#8a5a3e')
    p.pinta(Polygon(f([(-.12,.64),(.12,.64),(.25,.20),(-.25,.20)])),'#4b4a63')
    for i in range(34): a,b=rg.uniform(-.2,.2),rg.uniform(.23,.60); p.pinta(oval(x+a*k*(1.35-b),b*k,.014*k,.014*k),rg.choice(['#e9c34a','#d9608f','#7ed3c6','#f0efe8']),.00002)
    p.pinta(oval(x,.72*k,.065*k,.08*k),'#8a5a3e'); p.pinta(oval(x,.79*k,.08*k,.035*k),'#e9c34a')
    for i in range(9): a=.24+.085*i; p.pinta(Polygon(f([(a,.33+.018*i),(a+.085,.348+.018*i),(a+.085,.25+.018*i),(a,.232+.018*i)])),('#f0efe8','#1f9468','#c8402e')[i%3],.00002)
PALAVRAS=['FREVO','OLINDA','MARACATU','CIRANDA','ALEGRIA','BATUQUE','LADEIRA','CARNAVAL','TAMBOR','FOLIA','SOMBRINHA','COCO']
def letra(ch):
    """contorno de uma letra, com altura 1 e a base em y=0, engordado como letra de grafite"""
    from matplotlib.textpath import TextPath; from matplotlib.font_manager import FontProperties
    g=Polygon()
    for q in TextPath((0,0),ch,size=100,prop=FontProperties(family='DejaVu Sans',weight='bold')).to_polygons():
        if len(q)>3: g=g.symmetric_difference(Polygon(q).buffer(0))
    x0,_,x1,_=g.bounds; return af.scale(af.translate(g,-(x0+x1)/2,0),1/73,1/73,origin=(0,0)).buffer(.035,quad_segs=2).simplify(.012)
def letras(p,rg,palavra):
    """letreiro de grafite: uma palavra da festa em letras gordas, com nuvem atrás, sombra, contorno e brilho"""
    n=len(palavra); c=rg.sample(VIVAS,3); L=p.w/(n+.35); h=min(p.h*.80,L*1.65); y0=(p.h-h)*.42; G=[]
    p.pinta(junta(*[oval((i+.67)*L,p.h*rg.uniform(.42,.54),L*.72,p.h*.42,rg.uniform(-12,12)) for i in range(n)]),c[2])
    for i,ch in enumerate(palavra): g=letra(ch); lx=g.bounds[2]-g.bounds[0]; G.append(af.translate(af.rotate(af.scale(g,min(L*1.06/lx,h*1.25),h,origin=(0,0)),rg.uniform(-7,7),origin=(0,h/2)),(i+.67)*L,y0+rg.uniform(-.05,.07)*h))
    p.pinta(junta(*[af.translate(g,.055,-.05).buffer(.045,quad_segs=1) for g in G]),'#17181d'); p.pinta(junta(*[g.buffer(.045,quad_segs=1) for g in G]),'#17181d')
    for i,g in enumerate(G): p.pinta(g,c[i%2],.0002); p.pinta(g.intersection(box(-1,-1,p.w+1,y0+h*.38)),'#fbf6ea' if i%2 else '#ffe08a',.0002)
    for g in G: x0,_,x1,y1=g.bounds; p.pinta(oval(x0+(x1-x0)*.26,y1-h*.13,.05,.026,35),'#ffffff',.0001)
    for i in range(6): x=rg.uniform(.1,p.w-.1); p.pinta(risco([(x,y0),(x+.01,y0-rg.uniform(.08,.2))],.025),c[i%2],.0001)
def mural(m,x0,y0,w,h,tema,sem=1,inc=0.,furos=(),fundo=None):
    """furos: as portas e janelas da parede (x0,y0,x1,y1), que a pintura contorna"""
    p=Parede(m,x0,y0,w,h,inc); rg=random.Random(sem*97+5)
    for a,b,c,d in furos: y=y0+inc*((a+c)/2-x0-w/2); p.campo=p.campo.difference(box(a-x0-.07,b-y-.07,c-x0+.07,d-y+.07))
    if fundo: p.pinta(p.campo,fundo)
    if tema=='grafite': letras(p,rg,PALAVRAS[sem%len(PALAVRAS)])
    elif tema=='frevo': confete(p,70,rg); sereia(p,w*.26,h*.98); passista(p,w*.52,h*.92,'#c2673c','#9c2f2a',1); passista(p,w*.71,h*.72,'#b9764a','#3a7f63',-1,True); nuvem(p,w*.89,h*1.0)
    elif tema=='sereia': sereia(p,w*.72,h*.98)
    elif tema=='agachada': passista(p,w*.42,h*.95,'#b9764a','#3a7f63',1,True)
    elif tema=='nuvem': nuvem(p,w*.42,h*.98)
    elif tema=='confete': confete(p,int(w*h*4),rg)
    elif tema=='rosto': rosto(p,w*.5,h,('#c96a34','#3a2a26','#2f6fb8')[(sem-1)%3])
    elif tema=='cartola': cartola(p,w*.5,h)
    elif tema=='passista': passista(p,w*.55,h*.95,'#b9764a','#2f6fb8',1)
    elif tema=='brincante': brincante(p,w*.42,h)
    elif tema=='festa':      # parede comprida, com o cortejo inteiro
        confete(p,int(w*8),rg); n=max(3,int(w/1.9)); F=[lambda x:cartola(p,x,h*.98),lambda x:passista(p,x,h*.80,'#b9764a','#2f6fb8',1),lambda x:brincante(p,x,h*.86),lambda x:passista(p,x,h*.70,'#8d5438','#c8402e',-1,True),lambda x:sereia(p,x,h*.92)]
        for i in range(n): F[i%5]((i+.5)*w/n)
    else: raise ValueError('mural desconhecido: '+tema)
