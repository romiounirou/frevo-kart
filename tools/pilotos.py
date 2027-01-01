"""Pilotos esculpidos em volume contínuo (esculpe.py). Rosto para -z, +x à direita da imagem espelhada; cada nó no seu próprio referencial."""
import math, random, numpy as np
from malha import cor, rotX, rotY, rotZ
from esculpe import *
CO=['#e4262c','#ffd21a','#1f64d6','#1fa34a']
H={}                                    # emprestados de 03_modelos: VC, VM_, PULSO, VR, sombrinha
DET=1.0                                 # 1 = final; 1.6 = rascunho
def cena(m,h): return Cena(m,h*DET)
def cola(f,xy,e=0.0,z0=-.75):
    """leva pontos (x,y) do rosto até a superfície, andando de frente para trás; e = quanto sai para fora"""
    P=np.c_[np.asarray(xy,float),np.full(len(xy),z0)]
    for _ in range(60): P[:,2]+=np.clip(f(P),-.02,.06)*.8
    return P+grad(f,P)*e
def olho(c,r,mira=(0,0,-1),iris='#4a2a14',ab=.50,pup=.24,branco='#fbf8f2'):
    """globo com íris raiada, anel escuro e brilho pintado"""
    c=np.asarray(c,float); g=np.asarray(mira,float); g/=np.linalg.norm(g); br=g+V(-.24,.30,0); br/=np.linalg.norm(br); b2=g+V(.20,-.22,0); b2/=np.linalg.norm(b2); u=np.cross([0,1,0],g); u/=np.linalg.norm(u); w=np.cross(g,u)
    def tinta(P):
        d=(P-c); d=d/np.linalg.norm(d,axis=1,keepdims=True); t=np.arccos(np.clip(d@g,-1,1)); a=np.arctan2(d@w,d@u); raia=.5+.5*np.sin(a*23+np.sin(a*7)*2); ic=lin(iris)[None]*(.75+.55*raia[:,None])*(1.25-.5*passo(d@w,-.3,.4))[:,None]
        C=mistura(np.tile(lin(branco),(len(P),1)),np.tile(lin('#e6b9a8'),(len(P),1)),passo(t,.9,1.5)*.5); C=mistura(C,ic,1-passo(t,ab-.012,ab+.012)); C=mistura(C,np.tile(lin('#120a08'),(len(P),1)),(1-passo(t,ab,ab+.02))*passo(t,ab-.09,ab-.03)); C=mistura(C,np.tile(lin('#070505'),(len(P),1)),1-passo(t,pup-.012,pup+.012))
        for v,q in((br,.135),(b2,.06)): C=mistura(C,np.ones((len(P),3)),1-passo(np.arccos(np.clip(d@v,-1,1)),q-.012,q+.012))
        return C
    return elip(c,r),tinta
def palpebra(c,r,cima=.42,baixo=.62,inc=0.0,esp_=.008,inc2=0.0):
    """casca em volta do olho; cima/baixo = altura (rad) da borda de cada pálpebra; inc > 0 baixa o canto de dentro (bravo)"""
    c=np.asarray(c,float); s=np.sign(c[0]) or 1; f=cheia(elip(c,r+esp_*.6),esp_*.62); u=V(s*inc,math.cos(cima),math.sin(cima)); w=V(-s*inc2,-math.cos(baixo),math.sin(baixo))
    return une(inter(f,plano(-u,c)),inter(f,plano(-w,c)))
def boca2d(w,y0,cur,dep,lado=0.0):
    """sorriso: duas curvas em x; devolve (distância 2D, curva de cima, curva de baixo)"""
    cima=lambda x:y0+cur*(x/w)**2+lado*x; baixo=lambda x:cima(x)-dep*np.maximum(1-(x/w)**2,0)**.8
    def f(P): x,y=P[:,0],P[:,1]; q=np.clip(x,-w,w); return np.maximum(np.maximum((y-cima(q))*.85,(baixo(q)-y)*.75),np.abs(x)-w)
    return f,cima,baixo
def sorriso(cn,face,w=.095,y0=.085,cur=.035,dep=.055,labio='#a4503f',dentes='#fffaf0',alt=.020,grosso=.0105,fundo=.045,lado=0.0,lingua='#d4636a',mat='pele'):
    """abre a boca na face (Vol), põe dentes, língua e lábios"""
    b,ci,ba=boca2d(w,y0,cur,dep,lado); base=Vol(face.o[0][1],face.o[0][3]); base.o=list(face.o); fr=lambda P:P[:,2]+.10
    face.s(inter(b,infla(base,-9) if 0 else (lambda P:-(base(P)+fundo)),fr),.006,'#3a0f0e',.002)
    x=np.linspace(-w,w,25); L1=cola(base,np.c_[x,ci(x)],.001); L2=cola(base,np.c_[x,ba(x)],.001)
    cn.p('olho',inter(lambda P:b(P)-.003,lambda P:-(P[:,1]-(ci(np.clip(P[:,0],-w,w))-alt*(1-.35*(P[:,0]/w)**2))),lambda P:base(P)+.010,lambda P:-(base(P)+.034),fr),dentes,.0045)
    if lingua: q=cola(base,[(lado*w*.2,float(ba(np.array([0.]))[0])+.012)])[0]; cn.p('pele',inter(elip(q+[0,-.012,.042],(w*.55,.026,.05)),lambda P:b(P)-.002),lingua,.006)
    e=np.sin(np.linspace(0,math.pi,25))**.6; la=Vol(tubo(L1,grosso*(.35+.65*e)),labio).u(tubo(L2,grosso*(.35+1.0*e)),.006); return la,L1,L2
def orelha(face,x=.235,y=.19,z=.02,t=1.0,pele=None):
    c=V(x,y,z); R=rotY(-.55)@rotZ(-.10); e=elip(c+V(.012,0,.0),(.018*t+.006,.056*t,.040*t),R)
    face.u(esp(e),.016).s(esp(elip(c+V(.030,.004,-.010),(.014,.036*t,.024*t),R)),.012,None).u(esp(elip(c+V(.018,-.004,-.022*t),(.010,.014,.009))),.008)
def sobrancelha(cn,face,pts,r,c,mat='pelo',e=.004,n=16):
    """tufo afinado, colado no rosto, com fios em relevo"""
    p=cola(face,curva([(x,y,0) for x,y in pts],n)[:,:2],e); f=ambos(tubo(p,raios(r,len(p)))); cn.p(mat,desl(f,lambda P:.0009*np.sin(P[:,1]*700+np.abs(P[:,0])*160)),c,.0048)
def fios(cn,mat,mechas,cores,h=.007,k=.006,sulco=(.0016,150)):
    """mechas = [(pontos, raios)], todas numa massa só, com sulcos finos"""
    v=None
    for i,(p,r) in enumerate(mechas):
        f=fio(p,r,12); c=cores[i%len(cores)] if isinstance(cores,(list,tuple)) else cores; v=Vol(f,c) if v is None else v.u(f,k,c)
    v.r(lambda P:sulco[0]*np.sin(P[:,0]*sulco[1]+2*np.sin(P[:,1]*30))*np.sin(P[:,2]*sulco[1]*.8+P[:,1]*40)); cn.p(mat,v,None,h,1); return v
# ------------------------------------------------------------------ corpo
def braco(m,mat,manga,ra=(.078,.066,.050),omb=(.17,.34,0),comp=(.225,.245),punho=None,mao='#ffffff',mat_mao='couro',tipo='luva',dobras=.0045,enfeite=None,h=.0075,pele=None):
    """ombro->cotovelo e cotovelo->pulso (o jogo dobra os dois) e a mão fechada no aro; manga com dobras de tecido"""
    VC,VM_,PULSO=H['VC'],H['VM_'],H['PULSO']; volta=m.no; r3=lambda P:P
    for s,l in((-1,'e'),(1,'d')):
        O=V(s*omb[0],omb[1]+.5,omb[2]+.2); W=VC+VM_@(PULSO*[s,1,1]); D=W-O; d=np.linalg.norm(D); a,b=comp; d=min(d,(a+b)*.998); u=D/np.linalg.norm(D); x=(a*a-b*b+d*d)/(2*d); q=math.sqrt(max(a*a-x*x,0)); J=V(s*.8,-1,.15); J=J-u*J.dot(u); J/=np.linalg.norm(J); E=O+u*x+J*q
        def dobra(e0,fim,am): 
            L=np.linalg.norm(e0); d_=e0/L
            def g(P): t=P@d_/L; y=(P-np.outer(P@d_,d_)); an=np.arctan2(y[:,1],y[:,0]); return am*np.sin((t*7.5+.55*np.sin(an+s)+.25*fbm(P,18,2))*math.pi*2)*passo(t,fim[0],fim[0]+.12)*(1-passo(t,fim[1],fim[1]+.10))
            return g
        cm=manga(s) if callable(manga) else manga
        m.no='braco_'+l; m.pivos[m.no]=tuple(O); e=E-O; c=cena(m,h); f=Vol(tubo([(0,0,0),e*.45,e],[ra[0],(ra[0]+ra[1])*.515,ra[1]]),cm)
        if dobras: f.r(dobra(e,(.25,.95),dobras))
        c.p(mat,f)
        if enfeite: enfeite(c,'braco',s,e)
        c.faz()
        m.no='ante_'+l; m.pivos[m.no]=tuple(E); w=W-E; c=cena(m,h); f=Vol(tubo([(0,0,0),w*.3,w*.78],[ra[1],ra[1]*1.02,ra[2]*1.06]),cm)
        if dobras: f.r(dobra(w,(-.2,.55),dobras))
        c.p(mat,f)
        if punho: k=w/np.linalg.norm(w); c.p(mat,toro_eixo(w*.76,k,ra[2]*1.02,.015),punho)
        c.p(mat_mao if pele is None else 'pele',tubo([w*.70,w],[ra[2]*.72,ra[2]*.66]),pele or mao)
        if enfeite: enfeite(c,'ante',s,w)
        c.faz(); mao_(m,s,mat_mao,mao,tipo)
    m.no=volta
def toro_eixo(c,n,R_,r):
    c=np.asarray(c,float); n=np.asarray(n,float)/np.linalg.norm(n)
    def f(P): q=P-c; h=q@n; l=np.linalg.norm(q-np.outer(h,n),axis=1); return np.hypot(l-R_,h)-r
    return f
def mao_(m,s,mat,c,tipo='luva'):
    """mão fechada no aro, esculpida numa peça só; nó próprio com o pivô do volante: presa nele ao dirigir, livre na comemoração"""
    VM_,PULSO,VR=H['VM_'],H['PULSO'],H['VR']; m.no='mao_'+('e' if s<0 else 'd'); m.pivos[m.no]=tuple(H['VC'])
    with m.com(VM_):
        if tipo=='garra':
            cn=cena(m,.0062); f=Vol(elip((s*(VR+.075),.045,.030),(.075,.056,.085)),c).u(tubo(curva([(s*(VR+.085),.050,-.030),(s*(VR+.070),.044,-.115),(s*(VR+.010),.036,-.150),(s*(VR-.030),.030,-.118)],12),raios([.054,.044,.028,.006],12)),.025).u(tubo(curva([(s*(VR+.030),.055,-.010),(s*(VR-.006),.054,-.055),(s*(VR-.024),.044,-.098)],10),raios([.038,.025,.005],10)),.012).u(tubo([(s*(VR+.075),.045,.06),V(s*PULSO[0],PULSO[1],PULSO[2]+.02)],[.040,.046]),.03)
            f.r(lambda P:.0035*np.clip(ruido(P,34)-.25,0,1)+.0012*fbm(P,40,2)); f.t(lambda P,C:mistura(C,np.tile(lin('#ffe2bd'),(len(P),1)),passo(-P[:,2],.085,.140)*.85)); cn.p(mat,f); cn.faz(); return
        cn=cena(m,.0042); f=Vol(elip((s*(VR+.028),.026,.004),(.030,.027,.047)),c)
        for k in range(4):
            z=-.038+k*.0255; q=np.array([.55,-.2,-.95,-1.7,-2.45]); rr=np.array([.037,.037,.036,.035,.034]); p=np.c_[s*(VR+np.cos(q)*rr),np.sin(q)*rr,np.full(5,z)]; f.u(tubo(p,[.0138,.0145,.0138,.0132,.0118]),.0045); f.u(elip((s*(VR+.040),.018,z),.0128),.006)
        f.u(tubo([(s*(VR+.030),.040,.022),(s*(VR+.004),.046,-.018),(s*(VR-.014),.038,-.052)],[.0175,.0155,.0120]),.007)
        if tipo=='luva': f.u(tubo([(s*(VR+.028),.040,.010),V(s*PULSO[0],PULSO[1]+.002,PULSO[2])],[.026,.031]),.010); cn.p(mat,f); a=V(s*PULSO[0],PULSO[1],PULSO[2]); b=V(s*(VR+.028),.040,.010); cn.p(mat,toro_eixo(a*.75+b*.25,a-b,.030,.0075),cor(c,.80))
        else: f.u(elip(V(s*PULSO[0],PULSO[1]-.008,PULSO[2]-.004),.027),.012); cn.p(mat,f)
        cn.faz()
def pernas(cn,mat,cp,sapato='#ffffff',sola='#22252c',gordo=1.0,dobras=.005,mats='couro',cadarco='#ffffff',detalhe=None,liso=False):
    """pernas dobradas até os pedais, com vinco no joelho, e tênis de verdade"""
    p=[(.105,.06,.0),(.165,.10,-.17),(.205,.105,-.33),(.18,.03,-.48),(.152,-.035,-.60)]; f=Vol(esp(tubo(curva(p,18),raios([.098*gordo,.094*gordo,.080,.066,.056],18))),cp)
    if dobras: f.r(lambda P:dobras*np.sin((np.abs(P[:,2])*34+fbm(P,14,2)*1.6))*passo(-P[:,2],.10,.22)*(1-passo(-P[:,2],.52,.60)))
    cn.p(mat,f)
    if sapato: tenis(cn,sapato,sola,mats,cadarco,detalhe)
def tenis(cn,c,sola,mat,cad,det=None):
    f=Vol(esp(elip((.146,-.040,-.655),(.048,.050,.060))),c).u(esp(elip((.146,-.050,-.745),(.052,.040,.066))),.035).u(esp(elip((.148,.0,-.615),(.046,.040,.042))),.025).i(lambda P:-(P[:,1]+.078),.008)
    if det: f.t(lambda P,C:mistura(C,np.tile(lin(det),(len(P),1)),passo(-P[:,2],.742,.748)))
    cn.p(mat,f,None,.0060); cn.p('borracha',esp(inter(elip((.146,-.080,-.700),(.060,.052,.118)),lambda P:np.abs(P[:,1]+.085)-.012)),sola,.0060)
    if cad:
        for k in range(3): z=-.662-k*.024; cn.p('tecido_pop',esp(fio([(.112,-.012-k*.006,z),(.146,.009-k*.007,z-.006),(.180,-.012-k*.006,z)],.0052,8)),cad,.0045,0)
def tronco(cor_,gordo=1.0,k=1.0):
    return Vol(elip((0,.10,.0),(.212*gordo,.15,.168*gordo)),cor_).u(elip((0,.26,.0),(.205*gordo*k,.17,.150*gordo)),.08).u(esp(elip((.135*k,.350,.0),(.085,.075,.085))),.06).u(tubo([(0,.36,.0),(0,.46,.0)],[.085,.070]),.05)
vinco=lambda am=.004:(lambda P:am*np.sin(P[:,1]*46+fbm(P,9,2)*3.2+P[:,0]*8)*passo(np.abs(P[:,0]),.05,.18)*(1-passo(P[:,1],.24,.36)))
def no_corpo(m,h=.0085): m.no='piloto'; m.pivos['piloto']=(0,.5,.2); return cena(m,h)
def no_cabeca(m,y=.52,z=.18,h=.0070): m.no='cabeca'; m.pivos['cabeca']=(0,.5+y,z); return cena(m,h)
def cranio(pele,larg=1.0,queixo=1.0,boch=1.0,nariz=(.030,.030),testa=1.0):
    """cabeça humana estilizada: crânio, maxilar, bochechas, arco das sobrancelhas, órbitas e nariz"""
    f=Vol(elip((0,.235,.02),(.225*larg,.225*testa,.225)),pele).u(elip((0,.095,-.055),(.158*larg*queixo,.115,.150)),.09).u(esp(elip((.108*larg,.125,-.135),(.070*boch,.060*boch,.062*boch))),.05).u(elip((0,.028,-.140),(.050*queixo,.034,.040)),.05)
    f.s(esp(elip((.088,.228,-.250),(.074,.066,.050))),.075)
    a,b=nariz; f.u(tubo([(0,.235,-.186),(0,.200,-.212),(0,.170,-.226)],[.010,.014,a*.70]),.040).u(elip((0,.160,-.232),(a,a*.86,a*.95)),.022).u(esp(elip((a*.95,.153,-.222),(b*.50,b*.44,b*.60))),.016).s(esp(elip((a*.52,.136,-.246),(.0070,.0060,.009))),.006,None); return f
def corado(c,cen,r,am=.35):
    cen=np.asarray(cen,float)
    def g(P,C): d=np.linalg.norm(np.c_[np.abs(P[:,0]),P[:,1:]]-cen,axis=1); return mistura(C,np.tile(lin(c),(len(P),1)),am*(1-passo(d,r*.25,r)))
    return g
def olhos_h(cn,face,x=.086,y=.222,z=-.158,r=.066,iris='#3a2010',cima=.50,baixo=.62,inc=.0,mira=(0,-.02,-1),pele=None,ab=.60,pup=.31,**k):
    for s in(-1,1):
        f,t=olho((s*x,y,z),r,V(*mira)+V(-s*.02,0,0),iris,ab=ab,pup=pup,**k); cn.p('olho',f,t,.0050,2,.45)
    face.u(ambos(palpebra((x,y,z),r,cima,baixo,inc,.0065)),.016,pele)

# ================================================================== La Ursa
def ursa(m):
    """La Ursa do Carnaval: máscara de papel machê pintada, corpo de tiras felpudas pretas e corda no pescoço"""
    PR='#15161a'; VD='#0f5a3c'; CR='#f3e3c8'; SA='#e2685c'
    cn=no_corpo(m,.0095); rr=random.Random(5)
    f=Vol(elip((0,.16,.0),(.235,.20,.190)),PR).u(elip((0,.33,.0),(.185,.13,.150)),.08); cn.p('pelo',f); T=[]; K=[PR,'#26272b','#0f1012','#1c1d20','#34353a',PR,'#17181d','#14402f']
    felpa(m,cn,rr,[((0,.16,0),(.235,.20,.19)),((0,.33,0),(.185,.13,.15))],K,330,.10,lambda p:p[1]>.0)
    pernas(cn,'pelo',PR,None,dobras=0,gordo=1.15); cn.p('pelo',esp(Vol(elip((.146,-.045,-.69),(.062,.050,.090)),PR)),None,.008); cn.p('plastico',esp(une(*[elip((.146+d*.034,-.055,-.772),(.011,.010,.022)) for d in(-1,0,1)])),CR,.005); cn.faz(); 
    m.no='piloto'; ti=[]
    for i in range(130):
        s=rr.choice((-1,1)); t=rr.uniform(0,1); c=curva([(s*.11,.09,-.02),(s*.165,.12,-.17),(s*.205,.115,-.33),(s*.18,.04,-.48),(s*.152,-.03,-.60)],20)[int(t*19)]; a=rr.uniform(-.3,3.4); ti.append((c,V(math.cos(a),abs(math.sin(a))*.9,-.25),.085-.035*t))
    pt=curva([(.11,.09,-.02),(.165,.12,-.17),(.205,.115,-.33),(.18,.04,-.48),(.152,-.03,-.60)],14); tiras(m,[(c+d/np.linalg.norm(d)*r*.9,d,.085) for c,d,r in ti],K,rr,ff=ambos(tubo(pt,raios([.105,.098,.085,.070,.062],14))))
    # corda de guiar a ursa e lenço de chita
    cn=no_corpo(m,.0060); a=np.linspace(0,2*math.pi,49); cn.p('palha',desl(tubo(np.c_[np.cos(a)*.142,.445+.012*np.sin(a*2),np.sin(a)*.122-.01],.019),lambda P:.0042*np.sin(np.arctan2(P[:,2],P[:,0])*34+(P[:,1]-.445)*260)),'#d9b36a'); cn.p('palha',desl(fio([(.05,.44,-.135),(.075,.36,-.185),(.06,.25,-.215),(.085,.15,-.225)],[.016,.015,.015,.017],20),lambda P:.004*np.sin(P[:,1]*260+P[:,0]*300)),'#d9b36a'); cn.p('palha',elip((.05,.435,-.140),(.030,.028,.024)),'#c79a4e'); cn.faz(False)
    def pul(c,parte,s,e): pass
    braco(m,'pelo',PR,(.088,.080,.060),(.185,.34,0),mao=PR,mat_mao='pelo',tipo='pata',dobras=0,h=.009)
    for l,s in(('e',-1),('d',1)):
        for no in('braco_','ante_'):
            m.no=no+l; W=H['VC']+H['VM_']@(H['PULSO']*[s,1,1]); E=np.array(m.pivos['ante_'+l]); O=np.array(m.pivos['braco_'+l]); e=E-O if no=='braco_' else W-E; e=e*(1 if no=='braco_' else .82); u=e/np.linalg.norm(e); q=[]
            for i in range(60): t=rr.uniform(0,1); d=np.array([rr.gauss(0,1) for _ in range(3)]); d-=u*d.dot(u); d/=np.linalg.norm(d); q.append((e*t+d*(.078-.020*t if no=='braco_' else .070-.018*t),d+u*.5,.075))
            tiras(m,q,K,rr,ff=tubo([(0,0,0),e],[.088,.080] if no=='braco_' else [.080,.060]),folga=.010)
    # ---- máscara
    cn=no_cabeca(m,.47,.17,.0070)
    f=Vol(elip((0,.30,.02),(.205,.215,.205)),PR).u(torno([(.225,-.03),(.205,.05),(.192,.16),(.185,.30)],(0,0,.02),(1,.98)),.07).u(elip((0,.135,-.135),(.178,.098,.125)),.075).u(elip((0,.232,-.150),(.085,.075,.085)),.06)
    f.u(esp(elip((.142,.478,.040),(.056,.064,.032),rotZ(-.45))),.035).s(esp(elip((.148,.482,.004),(.036,.043,.022),rotZ(-.45))),.012,'#eec2ae',.004)
    base=Vol(f.o[0][1],PR); base.o=list(f.o)
    # papel machê: amassados leves e pinceladas verdes descendo da testa
    f.r(lambda P:.0035*fbm(P,16,3)+.0012*ruido(P,70))
    def tinta(P,C):
        g=passo(fbm(P*[1,.35,1],20,3)*.5+(P[:,1]-.30)*3.2-np.abs(P[:,0])*1.6+.18,.05,.42)*(1-passo(P[:,2],.02,.14)); esc=C.max(1)<.5; C=mistura(C,np.tile(lin(VD),(len(P),1)),g*.92*esc); r=fbm(P*[1,.25,1],55,2); return C*(1+.22*r[:,None]*esc[:,None])+(passo(r,.35,.7)*.05*esc)[:,None]
    f.t(tinta)
    # olhos vazados, amendoados, caindo para fora, com contorno creme grosso
    ang=.62
    def amend(k):
        def g(P): x=np.abs(P[:,0])-.093; y=P[:,1]-.322; u=x*math.cos(ang)-y*math.sin(ang); v=x*math.sin(ang)+y*math.cos(ang); L=.078*k+(.0 if k==1 else 0); A=np.where(v>0,.040,.031)*k*(1-.25*u/.08); return (np.sqrt((u/L)**2+(v/np.maximum(A,.01))**2+1e-9)-1)*.034
        return lambda P:np.maximum(g(P),P[:,2]+.02)
    cascas=lambda e:(lambda P:np.abs(base(P))-e)
    f.s(inter(amend(1.0),lambda P:-(base(P)+.030)),.006,'#050505',.002); cn.p('louca',Vol(inter(lambda P:amend(1.0)(P)-.0185,lambda P:-amend(1.0)(P),cascas(.0065)),CR).r(lambda P:.0012*ruido(P,60)),None,.0050)
    # quatro pinceladas creme em cada bochecha
    for k in range(4):
        p=cola(base,[(.040+k*.020,.262-k*.004-.010),(.052+k*.021,.236-k*.006-.010),(.068+k*.022,.212-k*.008-.010)],.0012); cn.p('louca',ambos(tubo(curva(p,9),raios([.004,.0075,.0035],9))),CR,.0042,0)
    # focinho salmão: beiço de cima com bico no nariz e cantos subindo
    xs=np.linspace(0,.172,13); ci=lambda x:.128+.050*(x/.172)**2.0; ba=lambda x:.058+.100*(x/.172)**2.4
    zz=lambda x,y,e:cola(base,np.c_[x,y],e)
    up=zz(xs,ci(xs)+.014,.008); lo=zz(xs,ba(xs)-.012,.008); r1=.023*(1-.45*(xs/.172)**2); lab=Vol(ambos(tubo(up,r1)),SA).u(ambos(tubo(lo,.021*(1-.35*(xs/.172)**2))),.012)
    lab.u(tubo(zz(np.zeros(5),np.linspace(.150,.226,5),.004),[.038,.036,.030,.020,.009]),.030).u(ambos(tubo(zz(np.linspace(.0,.10,6),.172-.10*np.linspace(0,.1,6)*2,.004),[.026,.024,.021,.017,.013,.009])),.025).u(ambos(elip(up[-1]+V(.002,.004,.006),(.021,.024,.026))),.02)
    lab.r(lambda P:.0022*fbm(P,22,2)).t(lambda P,C:C*(1+.16*fbm(P*[1,.5,1],40,2)[:,None])); cn.p('louca',lab,None,.0055)
    # dentes em losango, preto no branco
    def dente(P): x=P[:,0]; q=np.clip(np.abs(x),0,.172); a,b=ci(q),ba(q); u=x/.040; v=np.clip((P[:,1]-b)/np.maximum(a-b,.01),0,1); k=np.abs(((u+.5)%1)-.5)*2+np.abs(v-.5)*2; return mistura(np.tile(lin('#fbf6ea'),(len(P),1)),np.tile(lin('#17120f'),(len(P),1)),1-passo(k,.72,.78))
    cn.p('louca',inter(lambda P:P[:,1]-ci(np.clip(np.abs(P[:,0]),0,.172))-.006,lambda P:ba(np.clip(np.abs(P[:,0]),0,.172))-.006-P[:,1],lambda P:np.abs(P[:,0])-.170,lambda P:base(P)-.006,lambda P:-(base(P)+.012),lambda P:P[:,2]),dente,.0045,3)
    cn.p('louca',f); cn.faz()
    m.no='cabeca'; q=[]
    for i in range(110): a=rr.uniform(0,2*math.pi); d=V(math.cos(a),-.35,math.sin(a)); q.append((V(math.cos(a)*.205,rr.uniform(-.045,.01),math.sin(a)*.20+.02),d,.12))
    tiras(m,q,K,rr,larg=.045,ff=elip((0,-.10,.02),(.19,.10,.17)))
def felpa(m,cn,rr,EL,K,n,L,ok=None,no='piloto'):
    q=[]; ff=une(*[elip(c,r) for c,r in EL])
    while len(q)<n:
        c,r=EL[rr.randrange(len(EL))]; d=np.array([rr.gauss(0,1) for _ in range(3)]); d/=np.linalg.norm(d); p=V(*c)+d*V(*r)
        if ff(p[None])[0]<-.01 or (ok and not ok(p)): continue
        g=grad(ff,p[None])[0]; q.append((p,g,L*rr.uniform(.75,1.2)))
    v=m.no; m.no=no; tiras(m,q,K,rr,ff=ff); m.no=v
def tiras(m,Q,K,rr,larg=.032,mat='tecido_felpa',cai=.55,ff=None,folga=.014):
    """tiras de estopa: fitas largas e chatas, que nascem para fora e caem"""
    P=[];N=[];C=[];U=[];I=[]; n=0; ns=5
    for p,d,L in Q:
        d=np.asarray(d,float); d=d/np.linalg.norm(d); la=np.cross(d,[0,1,0.05]); la/=np.linalg.norm(la); la=la*math.cos(.3)+np.cross(d,la)*rr.uniform(-.5,.5); c=lin(rr.choice(K)); w=larg*rr.uniform(.7,1.25); q=np.array(p,float)-d*.008; v=d*1.0+V(0,.15,0); tw=rr.uniform(-.5,.5)
        for i in range(ns):
            t=i/(ns-1); la2=la*math.cos(tw*t)+np.cross(v/np.linalg.norm(v),la)*math.sin(tw*t); nn=np.cross(la2,v); nn/=np.linalg.norm(nn); nn=nn if nn@d>-.2 else -nn; nn=nn*.6+d*.6; nn/=np.linalg.norm(nn); ww=w*(.55+.9*math.sin(min(1,t*1.15+.25)*math.pi)*.6) if i<ns-1 else w*.12
            for s_ in(-1,1): P.append(q+la2*s_*ww*.5); N.append(nn); C.append(np.clip(c*((.55+.75*t) if mat!='tecido_fita' else (.55+.45*t)),0,1)); U.append((s_*.02,t*L))
            v=v+V(0,-cai*(.5+t),0); q=q+v/np.linalg.norm(v)*L/(ns-1)
            if ff is not None:
                e=folga*(1.3-.5*t)-ff(q[None])[0]
                if e>0: g=grad(ff,q[None])[0]; q=q+g*e; d=d*.4+g*.6
        for i in range(ns-1): a=n+i*2; I+=[(a,a+1,a+3),(a,a+3,a+2)]
        n+=ns*2
    m.add(mat,np.array(P),np.array(N),np.array(U),np.array(C),np.array(I))

# ================================================================== Tung Tung Tung Sahur
def sahur(m):
    """tora de madeira viva: casca com veios, nós e rachaduras, rosto entalhado, braços e pernas de galho torneado e taco de beisebol"""
    MD=V(*lin('#cd9250')); DY=[0.]
    def veio(P,e=1.0):
        P=P+[0,DY[0],0]
        a=np.arctan2(P[:,0],-P[:,2]); X=np.c_[a*.20,P[:,1]*.13,np.hypot(P[:,0],P[:,2])*.3]; w=fbm(X,26,3); l=np.sin((a*13+w*5.0+np.sin(P[:,1]*9+a*2)*.6)*e); f=fbm(np.c_[a*.9,P[:,1]*.05,0*a],60,2); return l,f,w
    def madeira(base=MD,k=1.0):
        def g(P): l,f,w=veio(P); C=base[None]*(1+.13*l[:,None]*k+.24*f[:,None]*k); return mistura(np.clip(C,0,1),np.tile(lin('#7a431c'),(len(P),1)),passo(f,.30,.75)*.55*k+passo(l,.88,1.0)*.28*k)
        return g
    def nos(L):
        def g(P,C):
            for a0,y0,r in L: a=np.arctan2(P[:,0],-P[:,2]); d=np.hypot((np.angle(np.exp(1j*(a-a0))))*.19/r,(P[:,1]-y0)/(r*1.35)); an=.5+.5*np.sin(d*17); C=mistura(C,np.tile(lin('#6b3817'),(len(P),1)),(1-passo(d,.75,1.1))*(.40+.45*an)); C=mistura(C,np.tile(lin('#3a1c0b'),(len(P),1)),1-passo(d,.16,.30))
            return C
        return g
    rel=lambda am:(lambda P:am*(veio(P)[0]*.45+veio(P)[1]*1.1))
    cn=no_corpo(m,.0072); f=Vol(torno([(.150,-.035),(.182,-.010),(.190,.06),(.192,.30),(.192,.52)]),madeira()).r(rel(.0040)).t(nos([(-.85,.33,.040),(.95,.17,.034),(2.5,.30,.05)]))
    f.s(fio([(.115,.50,-.165),(.105,.40,-.170),(.120,.31,-.165),(.108,.25,-.172)],[.006,.007,.005,.001],16),.006,'#4a240f',.003); cn.p('toco',f)
    # pernas de galho torneado, joelhos de esfera e pés entalhados
    lm=madeira(V(*lin('#b87a3e')),.8); gx=lambda P:mistura(np.tile(lin('#b87a3e'),(len(P),1)),np.tile(lin('#7d4720'),(len(P),1)),passo(np.sin(P[:,2]*95+fbm(P,20,2)*4+P[:,1]*30),.2,1)*.45)
    cn.p('toco',esp(tubo(curva([(.085,.045,-.06),(.12,.11,-.20),(.152,.145,-.325)],10),raios([.050,.042,.046],10))),gx); cn.p('toco',esp(tubo(curva([(.152,.145,-.335),(.155,.055,-.48),(.143,-.02,-.615)],10),raios([.045,.040,.034],10))),gx); cn.p('toco',esp(elip((.153,.146,-.330),.056)),'#8d5426')
    cn.p('toco',esp(Vol(elip((.143,-.048,-.655),(.050,.042,.060)),gx).u(elip((.143,-.056,-.735),(.058,.032,.060)),.03).u(une(*[elip((.143+d*.036,-.058,-.792+abs(d)*.012),(.019,.018,.024)) for d in(-1,0,1)]),.010).i(lambda P:-(P[:,1]+.080),.006)),None)
    cn.faz()
    def nodo(c,parte,s,e): 
        if parte=='ante': c.p('toco',elip((0,0,0),.049),'#8d5426')
    braco(m,'toco',lambda s:gx,(.046,.040,.034),(.188,.36,0),mao='#a86a34',mat_mao='toco',tipo='mao',dobras=0,enfeite=nodo,pele=None)
    # taco dentro da mão direita: o cabo passa pelo punho fechado, no lugar do aro
    VR=H['VR']; m.no='mao_d'; m.pivos['mao_d']=tuple(H['VC'])
    with m.com(H['VM_']):
      cn=cena(m,.0070)
      b=V(VR,0,.085); t=V(VR,.0,-.93); u=(t-b)/np.linalg.norm(t-b); R=np.linalg.norm(t-b); q=lambda r:[b+u*R*x for x in r]
      tc=lambda P:mistura(np.tile(lin('#e3b277'),(len(P),1)),np.tile(lin('#b97b3e'),(len(P),1)),passo(np.sin((P-b)@np.cross(u,[0,0,1.])*230+fbm(P*[1,.2,1],30,2)*5),.1,1)*.5)
      cn.p('toco',Vol(tubo(q([0,.18,.36,.55,.75,.93,.99]),[.022,.023,.028,.042,.060,.066,.050]),tc).u(elip(b-u*.006,(.036,.022,.036)),.010).t(lambda P,C:mistura(C,np.tile(lin('#8c2f1b'),(len(P),1)),passo(np.sin(((P-b)@u)*0+1),2,3))),None,.0065); cn.p('couro',desl(tubo(q([.03,.27]),[.0265,.0285]),lambda P:.0028*np.sin(((P-b)@u)*250+np.arctan2((P-b)@np.cross(u,[0,0,1.]),(P-b)@V(1,0,0))*1.0)),'#2a211d',.0052)
      cn.faz()
    # ---- cabeça: a tora continua, com o topo serrado
    DY[0]=.5; cn=no_cabeca(m,.50,.20,.0070); FA=madeira(MD,.85)
    f=Vol(torno([(.192,0),(.193,.22),(.190,.42),(.184,.485),(.172,.505)]),FA)
    f.u(esp(tubo([(.022,.392,-.182),(.082,.425,-.170),(.142,.405,-.130)],[.020,.026,.018])),.022).s(esp(elip((.082,.300,-.180),(.082,.086,.046))),.022).u(esp(elip((.112,.165,-.142),(.052,.046,.046))),.040).u(elip((0,.045,-.158),(.060,.034,.044)),.035)
    f.u(tubo([(0,.345,-.178),(0,.265,-.212),(0,.195,-.234)],[.014,.021,.026]),.024).u(elip((0,.180,-.232),(.036,.031,.034)),.016).u(esp(elip((.034,.172,-.212),(.021,.018,.024))),.010).s(esp(elip((.018,.150,-.236),(.009,.008,.012))),.006,'#4a240f',.003)
    f.r(lambda P:rel(.0036)(P)*(1-.55*passo(-P[:,2],.10,.19)))
    def topo(P,C):
        r=np.hypot(P[:,0],P[:,2]); an=np.sin(r*230+fbm(P,12,2)*3.5); k=passo(P[:,1],.494,.500); c=mistura(np.tile(lin('#ecc791'),(len(P),1)),np.tile(lin('#a96c35'),(len(P),1)),passo(an,.2,.9)*.75); return mistura(C,c,k)
    f.t(topo).t(nos([(1.45,.36,.036),(-1.7,.12,.045),(2.9,.30,.05)])); f.s(fio([(-.118,.505,-.12),(-.128,.44,-.142),(-.116,.385,-.158)],[.008,.006,.001],12),.006,'#4a240f',.003).s(fio([(.03,.515,.02),(.09,.512,.07),(.14,.500,.115)],[.004,.007,.010],12),.005,'#5a2e13',.003)
    for s in(-1,1): e,t=olho((s*.082,.300,-.136),.078,(-s*.05,-.02,-1),'#7a4419',.52,.25); cn.p('olho',e,t,.0050,2,.8)
    f.u(ambos(palpebra((.082,.300,-.136),.078,.62,.78,.06,.010)),.010)
    la,_,_=sorriso(cn,f,.128,.118,.058,.066,'#9a5a2a',alt=.028,grosso=.0095,fundo=.05); cn.p('toco',la,None,.0050)
    sobrancelha(cn,f,[(.022,.408),(.080,.446),(.150,.418)],[.011,.019,.007],'#4b2811','toco',.006)
    cn.p('toco',f); cn.faz()

# ================================================================== humanos
def cabelo_cachos(cn,cor_,centros,h=.0075,rel=.010,e=42):
    """massa de cabelo crespo: volumes unidos com relevo de cachos"""
    f=None
    for c,r in centros: g=elip(c,r); f=Vol(g,cor_) if f is None else f.u(g,.03)
    f.r(lambda P:rel*np.abs(ruido(P,e))+rel*.6*ruido(P,e*1.9)-.002); f.t(lambda P,C:C*(.72+.75*np.clip(np.abs(ruido(P,e))+.25*ruido(P,e*2),0,1))[:,None]); cn.p('pelo',f,None,h,0); return f
def passista(m):
    PE='#a8683d'; AM='#ffc61a'; VM='#e02530'; AZ='#1d5ad0'; VD='#179a4b'; LS=[lin(c) for c in(VM,AM,AZ,VD)]
    cn=no_corpo(m); f=tronco(AM,.94,.96); f.r(vinco(.0045))
    def gomos(P,C):      # colete em gomos de sombrinha
        a=np.arctan2(P[:,0],-P[:,2]); k=np.floor((a+math.pi)/(2*math.pi)*12).astype(int)%4; D=np.array(LS)[k]; return mistura(C,D,(1-passo(P[:,1],.150,.156)))
    f.t(gomos); cn.p('tecido_pop',f); cn.p('pele',tubo([(0,.36,-.0),(0,.50,-.0)],[.088,.070]),PE)
    cn.p('tecido_pop',desl(toro((0,.158,0),.205,.020,1,(1,.82)),lambda P:.004*np.sin(np.arctan2(P[:,2],P[:,0])*30)),VM); cn.p('tecido_pop',Vol(elip((.075,.150,-.180),(.045,.026,.018),rotZ(.3)),VM).u(elip((-.015,.150,-.186),(.045,.026,.018),rotZ(-.3)),.004).u(elip((.03,.150,-.196),.017),.004),None,.006)
    # gola de babados nas quatro cores
    for j,(y,R_,A) in enumerate(((.415,.150,.030),(.440,.115,.026))):
        def bab(P,y=y,R_=R_,A=A,j=j): a=np.arctan2(P[:,0],-P[:,2]); q=np.hypot(P[:,0],P[:,2]/.86); yy=y-(q-R_)*.55+.011*np.sin(a*16+j)*passo(q,R_-.05,R_+.05); return np.maximum((np.abs(P[:,1]-yy)-.0045)*.72,np.maximum(q-(R_+A+.012*np.cos(a*8)),(.06-q)))
        cn.p('tecido_pop',bab,lambda P,j=j:np.array(LS)[(np.floor((np.arctan2(P[:,0],-P[:,2])+math.pi)/(2*math.pi)*16).astype(int)+j)%4],.0060)
    pernas(cn,'tecido_pop',AZ,'#ffffff','#e02530',.96,detalhe=AM,cadarco=VM); cn.faz()
    braco(m,'tecido_pop',VM,(.082,.062,.044),(.168,.335,0),punho=AM,mao=PE,mat_mao='pele',tipo='mao',pele=PE)
    cn=no_cabeca(m,.51,.17,.0066); f=cranio(PE,.98,.90,1.10,(.025,.025)); f.t(corado('#e0705a',(.120,.130,-.190),.070,.38)); orelha(f,.226,.185,.02)
    olhos_h(cn,f,.090,.232,-.136,.080,'#5a3016',.74,.88,-.05); la,_,_=sorriso(cn,f,.076,.096,.026,.052,'#b04a44',alt=.022,grosso=.0065); cn.p('pele',la)
    sobrancelha(cn,f,[(.046,.336),(.095,.356),(.150,.336)],[.005,.0085,.003],'#1e100c'); cn.p('pele',f)
    for s in(-1,1): cn.p('metal',toro((s*.247,.115,.010),.022,.0045,0),'#f2c230',.004); fios(cn,'pelo',[([(s*.05,.300,-.196),(s*.10,.318,-.180)],[.001,.001])],'#1e100c',.005) if 0 else None
    HA='#2b1712'; cabelo_cachos(cn,HA,[((0,.300,.060),(.236,.190,.220)),((.120,.355,-.070),(.105,.080,.090)),((-.120,.355,-.070),(.105,.080,.090)),((0,.392,-.085),(.120,.070,.085)),((.205,.475,.060),(.112,.110,.108)),((-.205,.475,.060),(.112,.110,.108))],.0082)
    # faixa com flor e a sombrinha espetada no coque
    a=np.linspace(-1.75,1.75,26); cn.p('tecido_pop',tubo(np.c_[np.sin(a)*.243,.372+.018*np.cos(a),-np.cos(a)*.200+.018],.020),VM); 
    for k in range(6): t=k*math.pi/3; cn.p('tecido_pop',elip((.150+math.cos(t)*.034,.392+math.sin(t)*.034,-.165),(.024,.024,.012)),AM,.0055)
    cn.p('tecido_pop',elip((.150,.392,-.176),(.017,.017,.012)),AZ,.0050); cn.faz()
    with m.com(rotZ(-.38)@rotX(.05)*.58,(.30,.56,.075)): H['sombrinha'](m,.36,True)
def amandinha(m):
    """bailarina clássica: corpete florido com fio de ouro, mangas de babado, saia de tule em camadas, coque com flores e fitas nos pulsos"""
    PE='#f6cdb2'; PS='#f4b58f'; RO='#cf8f9c'; BA='#e2557f'; OU='#e9bd45'; BR='#fbf6ee'; LI='#a98bd0'; HA='#c2501c'; ME='#f7eadf'
    cn=no_corpo(m,.0075); f=tronco(PS,.86,.94); rr=random.Random(12)
    FL=[(V(rr.uniform(-.19,.19),.13+.24*rr.random(),-.15+rr.uniform(-.03,.05)),rr.uniform(.026,.040),rr.uniform(0,6)) for _ in range(20)]+[(V(rr.uniform(-.19,.19),.13+.24*rr.random(),.13),rr.uniform(.026,.038),rr.uniform(0,6)) for _ in range(9)]
    def florido(P,C):
        C=C*(.94+.10*fbm(P,24,2))[:,None]
        for i,(c,r,g) in enumerate(FL):
            d=P-c; x,y=d[:,0],d[:,1]; pr=np.abs(d[:,2])<.10; q=np.hypot(x,y); a=np.arctan2(y,x)+g; pet=q-r*(.55+.45*np.abs(np.cos(a*2.5))); fo=q-r*1.75*np.clip(np.cos(a*1.5+1),0,1)**3
            C=mistura(C,np.tile(lin('#8fa05a'),(len(P),1)),pr*(1-passo(fo,-.004,.002))*.75); C=mistura(C,np.tile(lin([LI,'#c7a3dc','#e6a0b8'][i%3]),(len(P),1)),pr*(1-passo(pet,-.003,.002))*.92); C=mistura(C,np.tile(lin('#f3d469'),(len(P),1)),pr*(1-passo(q,r*.16,r*.26)))
        pele=(P[:,1]>.368+.18*np.abs(P[:,0])+.05*(P[:,2]>0)); return np.where(pele[:,None],lin(PE)[None],C)
    f.t(florido); cn.p('tecido_pop',f); cn.p('pele',tubo([(0,.35,0),(0,.50,0)],[.076,.060]),PE)
    b=Vol(f.o[0][1],PS); b.o=list(f.o)
    def adere(pts,e=.004): return cola(b,np.asarray(pts,float),e,-.40)
    tr=lambda P:.0022*np.sin(P[:,1]*260+P[:,0]*260)
    for s in(-1,1): cn.p('ouro',desl(tubo(adere([(s*(.014+.030*t**1.5),.165+.215*t) for t in np.linspace(0,1,16)]),.0062),tr),OU,.0046)
    cn.p('ouro',desl(tubo(adere([(x,.378+.42*abs(x)**1.35) for x in np.linspace(-.125,.125,25)]),.0062),tr),OU,.0046)
    cn.p('ouro',desl(toro((0,.150,0),.186,.0105,1,(1,.82)),lambda P:.003*np.sin(np.arctan2(P[:,2],P[:,0])*44)),OU,.005)
    # saia de tule: babados sobrepostos, cada um mais aberto, com a barra rosa-choque
    for j in range(5):
        y0=.150-.030*j; R0=.170+.026*j; A=.082+.008*j
        def camada(P,y0=y0,R0=R0,A=A,j=j):
            a=np.arctan2(P[:,0],-P[:,2]); tr_=np.where(P[:,2]>0,.80,1.0); q=np.hypot(P[:,0],P[:,2]/tr_); u=(q-R0)/A; yy=y0-.030*u-.060*np.clip(u,0,1.3)**2+(.010+.007*j)*np.sin(a*(15+2*j)+j*1.7)*np.clip(u,0,1.2); return np.maximum((np.abs(P[:,1]-yy)-.0050)*.62,np.maximum(q-(R0+A+.006*np.cos(a*(15+2*j))),R0-.035-q))
        def tom(P,R0=R0,A=A,j=j):
            q=np.hypot(P[:,0],P[:,2]/np.where(P[:,2]>0,.80,1.0)); u=(q-R0)/A; a=np.arctan2(P[:,0],-P[:,2]); C=np.tile(lin(RO),(len(P),1))*(.86+.20*np.clip(u,0,1)+.10*np.sin(a*(60+8*j)))[:,None]; return mistura(C,np.tile(lin(BA),(len(P),1)),passo(u,.84,.90))
        cn.p('tecido_pop',camada,tom,.0062)
    # meia clara e sapatilha com fita cruzada
    pernas(cn,'tecido_pop',ME,None,gordo=.86,dobras=0); SA='#f3c3b4'
    cn.p('tecido_pop',Vol(esp(tubo([(.150,-.040,-.620),(.147,-.052,-.700),(.146,-.066,-.790)],[.050,.046,.030])),SA).i(lambda P:-(P[:,1]+.094),.006),None,.0055)
    for k in range(3): cn.p('tecido_pop',esp(toro_eixo((.153+.006*k,-.026+.028*k,-.602+.052*k),(.25,.55 if k%2 else .10,-.80),.058+.002*k,.0048)),BR,.0046)
    cn.faz()
    def babado(c,parte,s,e):
        L=np.linalg.norm(e); u=e/L
        if parte=='braco':
            ax=np.cross(u,[0,0,1.]); ax/=np.linalg.norm(ax); ay=np.cross(ax,u)
            for j,(t0,R_,A) in enumerate(((.02,.072,.050),(.13,.070,.040))):
                def bb(P,t0=t0,R_=R_,A=A,j=j): h=P@u; q=P-np.outer(h,u); r=np.linalg.norm(q,axis=1); a=np.arctan2(q@ay,q@ax); hh=t0*L+(r-R_)*.55+.012*np.sin(a*9+j)*np.clip((r-R_)/A,0,1); return np.maximum((np.abs(h-hh)-.0055)*.66,np.maximum(r-(R_+A),.030-r))
                c.p('tecido_pop',bb,lambda P,R_=R_,A=A:mistura(np.tile(lin(BR),(len(P),1)),np.tile(lin(LI),(len(P),1)),passo(np.linalg.norm(P-np.outer(P@u,u),axis=1),R_+A*.80,R_+A*.88)),.0058)
        else:
            w=e*.80; c.p('tecido_pop',fio([w+[0,-.030,0],w+[s*.020,-.085,.030],w+[s*.012,-.145,.075],w+[s*.045,-.200,.105]],[.0095,.0110,.0100,.0070],16),BR,.0055)
            c.p('tecido_pop',fio([w+[0,-.028,0],w+[s*-.012,-.070,.045],w+[s*.010,-.120,.085]],[.0090,.0100,.0065],12),BR,.0055)
    braco(m,'pele',PE,(.060,.050,.038),(.150,.335,0),punho=BR,mao=PE,mat_mao='pele',tipo='mao',dobras=0,enfeite=babado,pele=PE)
    # ---- cabeça
    gr=random.Random(5); SD=[(gr.uniform(.03,.135),gr.uniform(.120,.190),gr.uniform(.0026,.0046)) for _ in range(17)]+[(gr.uniform(0,.022),gr.uniform(.155,.205),.0034) for _ in range(4)]
    def sardas(P,C):
        for x,y,r in SD: C=mistura(C,np.tile(lin('#b8653a'),(len(P),1)),(1-passo(np.hypot(np.abs(P[:,0])-x,P[:,1]-y),r*.6,r*1.5))*(P[:,2]<-.08)*.80)
        return C
    cn=no_cabeca(m,.51,.17,.0064); f=cranio(PE,.95,.78,1.10,(.019,.019)); f.t(corado('#f28a80',(.118,.132,-.190),.075,.46)).t(sardas); orelha(f,.218,.185,.02,.90)
    olhos_h(cn,f,.088,.226,-.126,.080,'#7d4a20',.78,.92,-.12); la,_,_=sorriso(cn,f,.066,.098,.030,.042,'#d4525a',alt=.021,grosso=.0056); cn.p('pele',la)
    sobrancelha(cn,f,[(.048,.338),(.098,.362),(.152,.342)],[.0035,.0060,.0022],'#a8481c')
    f.t(lambda P,C:mistura(C,np.tile(lin('#c98aa8'),(len(P),1)),.45*np.exp(-(((np.abs(P[:,0])-.092)/.060)**2+((P[:,1]-.302)/.018)**2))*(P[:,2]<-.05))); cn.p('pele',f)
    for i in range(4): t=i/3; x=.138+.020*t; y=.268-.030*t; p0=cola(f,[(x,y)],.006)[0]; cn.p('pelo',esp(fio([p0,p0+[.014,.010-.004*i,-.010],p0+[.024+.003*i,.024-.008*i,-.008]],[.0036,.0030,.0012],6)),'#1a0e0a',.0036)
    # cabelo preso: risca ao meio, fios penteados para trás e coque trançado
    c=Vol(elip((0,.262,.040),(.238,.218,.234)),HA).i(lambda P:-(P[:,1]-(.318-1.05*np.clip(P[:,2]+.055,0,.27)+.055*(1-np.clip(np.abs(P[:,0])/.12,0,1)**2)*(P[:,2]<0))),.012); c.u(elip((0,.180,.185),(.150,.120,.075)),.05)
    c.r(lambda P:.0022*np.sin(np.arctan2(P[:,0],P[:,1]-.10)*62+3*fbm(P,9,2))-.009*np.exp(-(P[:,0]/.007)**2)*passo(P[:,1],.40,.44)); c.t(lambda P,C:mistura(C*(.78+.10*fbm(P,16,2))[:,None],np.tile(lin('#f08a3c'),(len(P),1)),np.clip(np.sin(np.arctan2(P[:,0],P[:,1]-.10)*62+3*fbm(P,9,2)),0,1)**2*.75)); cn.p('pelo',c,None,.0066)
    fios(cn,'pelo',[([(s*.150,.330,-.150),(s*.205,.255,-.120),(s*.222,.170,-.085),(s*.206,.100,-.090)],[.004,.013,.010,.002]) for s in(-1,1)]+[([(s*.165,.335,-.130),(s*.222,.270,-.085),(s*.236,.205,-.060)],[.004,.010,.002]) for s in(-1,1)],['#d8652a','#c2501c'],.0052,.004)
    K=V(0,.405,.195); q=Vol(elip(K,(.094,.088,.086)),HA)
    for k in range(3): a=np.linspace(0,2*math.pi,40); r_=.096-.024*k; q.u(tubo(np.c_[np.cos(a)*r_,K[1]+np.sin(a)*r_*.94,K[2]-.020+.040*k+.012*np.sin(a*6+k*2)],.022),.006)
    q.r(lambda P:.0022*np.sin(np.arctan2(P[:,1]-K[1],P[:,0]-K[0])*30+P[:,2]*160)); cn.p('pelo',q,None,.0062)
    for s in(-1,1):
        for j,(o,r) in enumerate(((V(s*.198,.372,.055),.043),(V(s*.158,.436,.085),.036),(V(s*.226,.300,.090),.032))):
            n=o-V(0,.25,.05); n/=np.linalg.norm(n); x=np.cross(n,[0,1,0.]); x/=np.linalg.norm(x); y=np.cross(x,n); g=None
            for k in range(5): t=k*1.2566+j; e_=elip(o+(x*math.cos(t)+y*math.sin(t))*r*.62+n*.006,r*.62); g=Vol(e_,('#c4163a' if j else '#fff1ee')) if g is None else g.u(e_,.004)
            for k in range(3): t=k*2.094+j; g.u(elip(o+(x*math.cos(t)+y*math.sin(t))*r*.24+n*r*.42,r*.36),.003,('#ffd23a' if not j else '#f0506a'))
            cn.p('tecido_pop',g,None,.0052)
        cn.p('ouro',elip((s*.236,.118,.006),(.012,.016,.012)),OU,.0042); cn.p('tecido_pop',esp(elip((.214,.392,.028),(.012,.022,.030),rotZ(-.4))),'#3f8a4a',.005) if s>0 else None
    cn.faz()
def caboclo(m):
    PE='#6d4128'; cn=no_corpo(m); f=tronco('#1f4fc4',1.02,1.02).r(vinco()); cn.p('tecido_pop',f); cn.p('pele',tubo([(0,.36,0),(0,.50,0)],[.088,.072]),PE); K=[lin(c) for c in('#e4262c','#ffd21a','#1f64d6','#1fa34a','#ffffff','#f26a1b','#d6249a')]
    # gola bordada de lantejoulas: um manto cônico com sóis e losangos
    def gola(P): q=np.hypot(P[:,0],P[:,2]/.90); a=np.arctan2(P[:,0],-P[:,2]); y=.452-(q-.07)*(.50+1.1*np.maximum(q-.17,0)); bor=.312+.012*np.cos(a*18); return np.maximum((np.abs(P[:,1]-y)-.0075)*.70,np.maximum(q-bor,.075-q))
    def borda(P):
        q=np.hypot(P[:,0],P[:,2]/.90); a=np.arctan2(P[:,0],-P[:,2]); n=8; u=((a/(2*math.pi)*n)%1)-.5; ra=(q-.195)/.045; d=np.hypot(u*6.283/n*q/.045,ra); t=np.arctan2(ra,u*6); C=np.tile(K[0],(len(P),1)); cel=np.floor(a/(2*math.pi)*n).astype(int)%2
        C=np.where((d<1.05+.16*np.cos(t*8))[:,None],K[1],C); C=np.where((d<.72)[:,None],np.where(cel[:,None]==0,K[2],K[3]),C); C=np.where((d<.38)[:,None],K[4],C); C=np.where((d<.18)[:,None],K[0],C); w=((a/(2*math.pi)*32)%1); C=np.where((q>.252)[:,None],K[2],C); C=np.where(((q>.258)&(np.abs(w-.5)*2+np.abs(q-.272)/.016<1))[:,None],K[1],C); C=np.where((q>.290)[:,None],np.array(K)[(np.floor(a/(2*math.pi)*40).astype(int))%7],C); C=np.where((q<.125)[:,None],np.where((np.sin(a*24)>0)[:,None],K[1],K[3]),C)
        return C*(.90+.14*(ruido(P,150)>.15))[:,None]
    cn.p('brilho',gola,borda,.0070,1)
    pernas(cn,'tecido_pop','#c51f2b','#f4f4f4','#1f64d6',1.0,cadarco='#ffd21a',detalhe='#1fa34a'); cn.faz()
    braco(m,'tecido_pop','#e4262c',(.080,.066,.048),(.170,.33,0),punho='#ffd21a',mao=PE,mat_mao='pele',tipo='mao',pele=PE)
    cn=no_cabeca(m,.51,.17,.0068); f=cranio(PE,1.0,1.08,.92,(.036,.036),.96); f.u(elip((0,.030,-.140),(.066,.040,.044)),.05); orelha(f,.232,.18,.02)
    la,L1,_=sorriso(cn,f,.080,.084,.024,.040,'#8a463c',alt=.020,grosso=.0080); cn.p('pele',la); sobrancelha(cn,f,[(.030,.318),(.090,.340),(.155,.312)],[.010,.014,.006],'#140b08'); 
    p=cola(f,curva([(0,.118,0),(.045,.116,0),(.092,.086,0)],14)[:,:2],.007); cn.p('pelo',desl(ambos(tubo(p,raios([.012,.0135,.004],14))),lambda P:.0010*np.sin(P[:,1]*650+np.abs(P[:,0])*90)),'#140b08',.0050); cn.p('pele',f)
    # óculos escuros curvos e o cravo branco na boca
    b=Vol(f.o[0][1],PE); b.o=list(f.o); oc=esp(lambda P:(np.sqrt(((P[:,0]-.092)/.082)**2+((P[:,1]-.226)/.056)**2)-1)*.055); ar=lambda P:np.maximum(P[:,2]+.055,-9)
    g=Vol(elip((0,.225,.0),(.232,.30,.250)),PE); cn.p('vidro_escuro',inter(oc,cheia(g,.0085),ar),'#0b0b10',.0060); cn.p('plastico',inter(lambda P:np.abs(oc(P))-.0075,cheia(g,.0125),ar),'#1a1a1f',.0055); cn.p('plastico',fio([(-.02,.238,-.253),(0,.246,-.257),(.02,.238,-.253)],.0075,8),'#1a1a1f',.005); cn.p('plastico',esp(fio([(.168,.236,-.175),(.222,.232,-.09),(.238,.215,.01)],.0070,10)),'#1a1a1f',.005)
    q=L1[17]; cn.p('tecido_pop',fio([q+[0,-.006,-.004],q+[.045,-.012,-.055],q+[.080,-.004,-.090]],.0055,10),'#1c8a3f',.0048); cn.p('tecido_pop',desl(elip(q+[.094,.004,-.104],(.036,.034,.032)),lambda P:.007*np.sin(P[:,0]*170+P[:,2]*80)*np.sin(P[:,1]*180)),'#ffffff',.0050); cn.faz()
    # cabeleira: camadas de fitas de celofane caindo em volta da cabeça
    rr=random.Random(4); C6=['#e4262c','#ffd21a','#1f64d6','#1fa34a','#f26a1b','#d6249a','#e4262c','#ffd21a']; ca=elip((0,.27,.05),(.255,.235,.245)); Q=[]
    for k in range(430):
        e=rr.uniform(-.30,1.52); a=rr.uniform(0,2*math.pi); d=V(math.sin(a)*math.cos(e),math.sin(e),math.cos(a)*math.cos(e))
        if d[2]<-.30 and d[1]<.40: continue
        Q.append((V(0,.27,.05)+d*V(.255,.235,.245),d,rr.uniform(.24,.34)*(1-.45*(d[2]<-.2))))
    m.no='cabeca'; tiras(m,Q,C6,rr,larg=.054,mat='tecido_fita',cai=.85,ff=ca,folga=.030)
def boneco(m):
    """gigante de Olinda: cabeção de papel machê, cartola, bigode e dente de ouro"""
    cn=no_corpo(m); peito_boneco(cn); pernas(cn,'tecido_gala','#f3f1ea','#15161a','#0b0b0d',1.0,cadarco=None); cn.faz()
    braco(m,'tecido_gala','#0f6b3c',(.084,.068,.052),(.178,.335,0),punho='#fbfaf5',mao='#fbfaf5',mat_mao='tecido_gala',dobras=.0026); cn=no_cabeca(m,.51,.17,.0074); cabeca_boneco(cn); cn.faz()
def peito_boneco(cn,PE='#eab58a',VE='#0f6b3c'):
    """o fraque por cima da camisa: lapela, botões, gravata e colarinho"""
    f=tronco(VE,1.06,1.06).r(vinco())
    f.t(lambda P,C:mistura(C,np.tile(lin('#fbfaf5'),(len(P),1)),(P[:,2]<-.02)*(1-passo(np.abs(P[:,0])-(P[:,1]-.06)*.24,-.004,.004))*passo(P[:,1],.05,.056)))
    f.t(lambda P,C:mistura(C,np.tile(lin(PE),(len(P),1)),passo(P[:,1],.424,.430)*(1-passo(np.hypot(P[:,0],P[:,2]),.098,.103))))      # o pescoço é de papel machê, não do pano do fraque; por fora do colarinho já é ombro
    cn.p('tecido_gala',f,ao=.35); g=Vol(f.o[0][1],VE); g.o=list(f.o)
    lp=cola(g,curva([(.030,.10,0),(.070,.24,0),(.100,.36,0),(.080,.43,0)],16)[:,:2],.004); cn.p('tecido_gala',ambos(tubo(lp,raios([.012,.024,.026,.018],16))),'#128049',.0070)
    for y in(.13,.20,.27): q=cola(g,[(0,y)],.004)[0]; cn.p('brilho',elip(q,(.011,.011,.007)),'#f2c230',.0045,0)
    cn.p('tecido_gala',Vol(esp(elip((.050,.415,-.125),(.052,.034,.022),rotZ(.18))),'#e4262c').u(elip((0,.415,-.132),(.020,.020,.018)),.004),None,.0055); cn.p('tecido_gala',toro((0,.440,0),.098,.020,1,(1,.92)),'#fbfaf5')
def cabeca_boneco(cn,PE='#eab58a',VE='#0f6b3c'):
    f=cranio(PE,1.22,1.05,1.12,(.040,.040),1.05); f.u(elip((0,.035,-.165),(.085,.050,.060)),.05).u(esp(elip((.150,.125,-.150),(.080,.066,.066))),.06); f.t(corado('#e0604a',(.155,.125,-.205),.090,.62)); f.r(lambda P:.0016*fbm(P,24,2)); orelha(f,.288,.19,.02,1.25)
    olhos_h(cn,f,.108,.244,-.146,.088,'#2f6a42',.70,.90,0); la,L1,L2=sorriso(cn,f,.112,.076,.040,.056,'#c0564a',alt=.028,grosso=.0070,mat='louca'); cn.p('louca',la)
    b=Vol(f.o[0][1],PE); b.o=[o for o in f.o if o[0]=='+']; q=cola(b,[(.030,.058)],-.010)[0]; cn.p('brilho',caixa(q+[0,.010,-.004],(.026,.026,.012),.005),'#ffc91a',.0040)
    sobrancelha(cn,f,[(.048,.352),(.112,.376),(.185,.346)],[.008,.0135,.004],'#17100e'); bg=cola(b,curva([(.0,.122,0),(.060,.126,0),(.120,.122,0),(.165,.160,0)],20)[:,:2],.012); bg[-5:]+=np.linspace(0,1,5)[:,None]*V(.018,.012,-.012); cn.p('pelo',desl(ambos(tubo(bg,raios([.017,.022,.015,.004],20))),lambda P:.0012*np.sin(P[:,1]*620+np.abs(P[:,0])*90)),'#17100e',.0052); cn.p('louca',f)
    cabelo_cachos(cn,'#1b120f',[((.235,.270,.045),(.055,.110,.130)),((-.235,.270,.045),(.055,.110,.130)),((0,.250,.150),(.235,.160,.130))],.0085,.006,60)
    # cartola com aba curvada e fita dourada
    aba=lambda P:(lambda q,a:np.maximum(np.abs(P[:,1]-(.402+.030*np.cos(2*a+math.pi)*0+.034*(np.abs(P[:,0])/.40)**2*1.6))-.010,q-.405)*.85)(np.hypot(P[:,0],(P[:,2]-.02)/.92),np.arctan2(P[:,0],P[:,2])); cn.p('tecido_gala',Vol(aba,VE).u(torno([(.262,.40),(.248,.50),(.252,.62),(.276,.735),(.268,.752)],(0,0,.02),(1,.95)),.018),None,.0088); cn.p('brilho',torno([(.268,.418),(.262,.470)],(0,0,.02),(1,.95)),'#f2c230',.0085); cn.p('tecido_gala',Vol(elip((.250,.500,-.060),(.018,.075,.030),rotX(.4)),'#e4262c').u(elip((.258,.490,-.035),(.014,.060,.022),rotX(-.3)),.01),None,.0065)
def traje_boneco(m):
    """o que o Boneco só mostra em pé (scripts/dancarino.gd): o cós e o fundo da calça, que fecham o vão entre as coxas, e o fraque de verdade, cortado na cintura, com as duas abas até a curva do joelho"""
    m.no='traje'; cn=cena(m,.0105)
    cn.p('tecido_gala',Vol(elip((0,.045,0),(.212,.120,.158)),'#f3f1ea').u(esp(tubo([(.100,.03,0),(.110,-.045,-.012)],[.100,.097])),.055)); cn.faz(); fraque(m)
def fraque(m,VE='#0f6b3c'):
    # pano em volta do quadril, em malha própria; w: 0 no umbigo, pi no meio das costas; v: 0 na costura da cintura, 1 na barra
    A=lambda y:.214+.036*passo(-y,-.125,-.045)+.15*np.clip((.05-y)/.40,0,1)**1.15; Z=lambda y:.168+.032*passo(-y,-.125,-.045)+.19*np.clip((.05-y)/.40,0,1)**1.1
    def barra(w): k=passo(w,1.45,2.25); return .014-.010*np.cos(np.clip(w,0,1.3)*2.4)-.335*k+.030*passo(w,2.55,3.14)*k      # bico na frente, sobe no quadril e cai nas abas
    def pano(u,v,e):
        w=u*math.pi; y=.125+(barra(w)-.125)*v; w=w-passo(u,.8,1)*(.012+.05*np.clip(-.02-y,0,1))/A(y)*passo(-y,-.02,.04); f=passo(-y,.0,.20); g=1+e+f*(.030*np.sin(w*9.0+y*5)+.012*np.sin(w*23+1.3)); return np.stack([A(y)*g*np.sin(w),y-.010*f*np.abs(np.sin(w*9.0)),-Z(y)*g*np.cos(w)],-1)
    nu,nv=44,10; U,V_=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1)**.9,indexing='ij'); ix=lambda a,b:a*(nv+1)+b; Q=np.array([q for a in range(nu) for b in range(nv) for q in((ix(a,b),ix(a+1,b),ix(a+1,b+1)),(ix(a,b),ix(a+1,b+1),ix(a,b+1)))])
    for s in(-1,1):
        for e,lado,esc in((0.,1,1.),(-.045,-1,.42)):      # por fora e por dentro (mais escuro)
            P=pano(U,V_,e); N=np.cross(np.gradient(P,axis=0),np.gradient(P,axis=1)); N/=np.linalg.norm(N,axis=-1,keepdims=True)+1e-9; fora=np.sign((N*P*[1,0,1]).sum()); N=N*fora*lado; P=(P*[s,1,1]).reshape(-1,3); N=(N*[s,1,1]).reshape(-1,3); I=Q; n=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); I=np.where(((n*N[I[:,0]]).sum(1)<0)[:,None],I[:,[0,2,1]],I)
            som=(1-.28*passo(V_,.55,0)*(V_>.0)).reshape(-1,1)*esc; m.add('tecido_gala',P,N,np.c_[U.ravel()*.9*s,V_.ravel()*.45],np.c_[np.tile(lin(VE),(len(P),1))*som],I)
    w=np.linspace(0,1,64); p=(pano(w,np.ones(64),0.)+pano(w,np.ones(64),-.045))/2; u=np.linspace(1,.25,8); q=(pano(np.ones(8),u,0.)+pano(np.ones(8),u,-.045))/2; m.tubo('brilho',np.r_[p[::-1]*[-1,1,1],p[1:]],.0062,'#f2c230',6)      # vivo dourado na barra e na fenda
    for s in(-1,1): m.tubo('brilho',q*[s,1,1],.0050,'#f2c230',6); m.esfera('brilho',(s*.050,.072,float(Z(.072))*.985),(.0135,.0135,.008),'#f2c230',10,6)

# ================================================================== bichos
def penas(f,am=.010,e=(16,30),y0=0.0):
    """relevo de penas em escama, para um Vol"""
    def g(P): a=np.arctan2(P[:,0],-P[:,2]); v=(P[:,1]-y0)*e[1]; k=np.floor(v); u=(a*e[0]/math.pi+(k%2)*.5)%1-.5; w=v-k; return am*(np.clip(1-np.abs(u)*2.0,0,1)**.7*(1-w))
    return f.r(g)
def galo(m):
    BR='#fdf4e0'; AM='#ffb01f'; VM='#e02a26'; AZ='#1f5fd0'; VD='#179a4b'; OR='#f07a1c'
    cn=no_corpo(m); f=tronco(AZ,1.12,1.0)
    def degr(P,C): y=P[:,1]; C=mistura(np.tile(lin(AZ),(len(P),1)),np.tile(lin(VD),(len(P),1)),passo(y,.10,.20)); C=mistura(C,np.tile(lin(AM),(len(P),1)),passo(y,.22,.30)); return mistura(C,np.tile(lin(VM),(len(P),1)),passo(y,.33,.40))
    f.t(degr); penas(f,.012,(13,15)); cn.p('tecido_pop',f,None,.0075,1)
    pernas(cn,'pele',AM,None,dobras=0,gordo=.80); cn.p('pele',esp(Vol(elip((.150,-.055,-.640),(.040,.030,.045)),AM).u(une(*[tubo([(.150,-.055,-.650),(.150+d*.055,-.055,-.735),(.150+d*.066,-.078,-.775)],[.024,.019,.008]) for d in(-1,0,1)]),.012)),None,.0060)
    # rabo em leque: penas arqueadas nas cores da festa
    for i in range(9):
        a=(i-4)*.20; c=[VM,AM,AZ,VD,OR][i%5]; p=curva([(math.sin(a)*.05,.08,.14),(math.sin(a)*.26,.44,.33),(math.sin(a)*.52,.70,.42),(math.sin(a)*.70,.66,.56)],16); la=np.cross(np.gradient(p,axis=0),[0,.3,1.]); la/=np.linalg.norm(la,axis=1,keepdims=True); w=raios([.018,.046,.058,.010],16); cn.p('tecido_pop',Vol(tubo(p,.0085),cor(c,.75)).u(une(tubo(p+la*w[:,None]*.5,w*.55*.62),tubo(p-la*w[:,None]*.5,w*.55*.62)),.012,c),None,.0085,0)
    cn.faz()
    def asa(c,parte,s,e):
        u=e/np.linalg.norm(e); b=np.cross(u,[0,0,1.]); b=b if b[1]<0 else -b; K=[VM,OR,AM,VD,AZ]
        for i in range(5 if parte=='braco' else 4): o=e*(.10+i*.21); z=V(s*.028,0,.030); c.p('tecido_pop',Vol(tubo([o,o+b*.07+z+u*.010,o+b*(.135-.012*i)+z*2.0+u*.030],[.034,.036,.012]),K[(i+(2 if parte=='ante' else 0))%5]),None,.0070,0)
    braco(m,'tecido_pop',VM,(.080,.066,.048),(.180,.335,0),mao=AM,mat_mao='pele',tipo='mao',dobras=0,enfeite=asa,pele=AM)
    cn=no_cabeca(m,.50,.17,.0070); f=Vol(elip((0,.27,.01),(.205,.200,.205)),BR).u(torno([(.215,-.05),(.205,.04),(.175,.14),(.165,.25)]),.07).u(esp(elip((.095,.185,-.100),(.085,.070,.070))),.07).s(esp(elip((.094,.292,-.215),(.080,.076,.050))),.06)
    f.r(lambda P:.0055*np.clip(ruido(P*[1,.55,1],34),-.3,1)*(1-.75*passo(-P[:,2],.08,.16))); f.t(lambda P,C:mistura(C,np.tile(lin('#ffd98a'),(len(P),1)),(1-passo(P[:,1],-.02,.10))*.8)); f.t(corado('#f0705a',(.120,.200,-.165),.070,.35))
    for s in(-1,1): e,t=olho((s*.094,.290,-.116),.088,(-s*.03,-.02,-1),'#d98a14',.56,.29); cn.p('olho',e,t,.0052,2,.8)
    f.u(ambos(palpebra((.094,.290,-.116),.088,.78,1.0,.10,.007)),.014)
    # bico aberto, com língua
    bc=lambda y0,s:(lambda P:(lambda t:np.maximum(np.maximum(np.hypot(P[:,0]/.075,(P[:,1]-y0(t))/.052)-np.sqrt(np.clip(1-t,0,1))*(1-.18*t),0)*.045-.002,np.maximum(-P[:,2]-.375,P[:,2]+.12)))(np.clip((-P[:,2]-.15)/.215,0,1)))
    cn.p('louca',Vol(inter(bc(lambda t:.215-.070*t*t,1),lambda P:.203-.050*np.clip((-P[:,2]-.15)/.215,0,1)**2-P[:,1]),AM).s(esp(elip((.022,.238,-.232),(.009,.006,.014))),.004,'#a85a10',.003).r(lambda P:.0015*fbm(P,30,2)),None,.0058); cn.p('louca',Vol(inter(bc(lambda t:.180-.075*t,1),lambda P:P[:,1]-.182+.085*np.clip((-P[:,2]-.15)/.215,0,1)),'#ef9716'),None,.0058); cn.p('pele',elip((0,.186,-.235),(.030,.012,.060)),'#d4505a',.0060)
    # crista e barbela, macias e serrilhadas
    cr=Vol(tubo(curva([(0,.415,-.140),(0,.470,-.060),(0,.465,.060),(0,.390,.165)],14),raios([.026,.032,.030,.020],14)),VM)
    for z,y,q in((-.150,.485,.036),(-.090,.565,.044),(-.010,.600,.047),(.070,.575,.044),(.140,.500,.036)): cr.u(tubo([(0,.44,z*.8),(0,y-.03,z),(0,y,z+.012)],[q*.95,q*.86,q*.50]),.022)
    cn.p('pele',cr.r(lambda P:.002*fbm(P,40,2)),None,.0070); cn.p('pele',esp(Vol(elip((.034,.110,-.190),(.026,.050,.022)),VM).u(elip((.036,.072,-.192),(.030,.036,.024)),.02)),None,.0060)
    sobrancelha(cn,f,[(.046,.396),(.090,.412),(.132,.396)],[.007,.011,.004],'#d99a28','tecido_pop',.006); cn.p('pelo',f)
    cn.faz(); rr=random.Random(6); m.no='cabeca'
    for y,R_,L,K,n in((.10,.190,.11,['#fff6e0','#ffe9b8'],54),(.055,.200,.12,['#ffd87a','#ffc23a'],54),(.005,.205,.13,['#f59a1e','#ef7a1a'],54),(-.045,.200,.13,['#e0402a','#c92a26','#e4262c'],54)):
        tiras(m,[(V(math.cos(a)*R_,y+rr.uniform(-.012,.012),math.sin(a)*R_*.95),V(math.cos(a),-.25,math.sin(a)),L*rr.uniform(.9,1.15)) for a in np.linspace(0,2*math.pi,n,endpoint=False)],K,rr,larg=.044,cai=.9,ff=torno([(.215,-.25),(.215,-.05),(.200,.10),(.165,.20)]),folga=.012+.10*max(0,.05-y)*.6)
def tubarao(m):
    AZ='#4a7596'; BR='#eef3f4'; cn=no_corpo(m); f=tronco('#ee5a1a',1.02,1.02).r(vinco()); f.t(lambda P,C:mistura(C,np.tile(lin('#ffd21a'),(len(P),1)),passo(np.abs(P[:,1]-.235),.030,.026)*1.0)); cn.p('tecido_pop',f); cn.p('pele',Vol(tubo([(0,.35,0),(0,.50,0)],[.108,.120]),AZ).t(lambda P,C:mistura(C,np.tile(lin(BR),(len(P),1)),passo(-P[:,2],.02,.04))))
    # apito de salva-vidas
    a=np.linspace(0,2*math.pi,33); cn.p('plastico',tubo(np.c_[np.sin(a)*.135,.425-.075*np.clip(np.cos(a),0,1)**2,-np.cos(a)*.150-.012*np.clip(np.cos(a),0,1)],.0065),'#1f64d6',.0050); cn.p('plastico',Vol(elip((0,.325,-.178),(.017,.022,.022)),'#ffd21a').u(caixa((0,.335,-.205),(.020,.014,.034),.004),.006),None,.0045)
    pernas(cn,'tecido_pop','#1f4fa8','#ffffff','#ee5a1a',1.0,detalhe='#1f4fa8',cadarco='#ee5a1a'); cn.p('pele',fio([(0,.05,.14),(0,.12,.30),(0,.36,.44),(0,.50,.52)],[.075,.050,.030,.006],14),AZ); cn.faz()
    braco(m,'pele',AZ,(.070,.060,.050),(.175,.34,0),mao=AZ,mat_mao='pele',tipo='mao',dobras=0)
    cn=no_cabeca(m,.50,.17,.0074); f=Vol(elip((0,.250,.02),(.215,.205,.230)),AZ).u(elip((0,.275,-.170),(.150,.112,.200)),.09).u(elip((0,.300,-.330),(.070,.054,.085)),.08).u(torno([(.190,-.05),(.200,.06),(.200,.16)]),.07).u(elip((0,.110,-.110),(.150,.078,.170)),.06).u(esp(tubo([(.050,.368,-.190),(.140,.372,-.120)],[.024,.026])),.045).s(esp(elip((.128,.312,-.178),(.062,.056,.056))),.035)
    base=Vol(f.o[0][1],AZ); base.o=list(f.o); f.r(lambda P:.0014*ruido(P,90))
    w=.148; ci=lambda x:.196+.030*(x/w)**2; ba=lambda x:.092+.128*(np.abs(x)/w)**2.2; bb=lambda P:(lambda x:np.maximum(np.maximum((P[:,1]-ci(x))*.8,(ba(x)-P[:,1])*.6),np.abs(P[:,0])-w))(np.clip(P[:,0],-w,w)); fr=lambda P:P[:,2]+.06
    def pele2(P,C): k=passo(.205+.055*np.sin(np.clip(P[:,2]*7,-1.5,1.5))-P[:,1]+.004*fbm(P,30,2),-.010,.010); return mistura(C,np.tile(lin(BR),(len(P),1)),k)
    f.t(pele2).t(lambda P,C:C*(1+.10*fbm(P,14,2)[:,None])); f.s(inter(bb,lambda P:-(base(P)+.060),fr),.010,'#5a1218',.003)
    for k in range(4): f.s(esp(fio([(.205,.235,.030+k*.034),(.222,.165,.024+k*.034),(.205,.090,.032+k*.034)],[.002,.0062,.002],10)),.006,'#1d3444',.003)
    # duas fileiras de dentes afiados
    D=None
    for lin_,sg in((ci,-1),(ba,1)):
        for k in range(13):
            x=(k-6)/6*w*.90; y=float(lin_(np.array([x]))[0]); q=cola(base,[(x,y+sg*.004)],-.016)[0]; L=.034*(1-.35*abs(x)/w); g=tubo([q+[0,-sg*.010,0],q+[0,sg*L*.5,-.004],q+[0,sg*L,-.003]],[.0125,.0085,.0015]); D=g if D is None else une(D,g)
    cn.p('olho',D,'#fffdf4',.0046); cn.p('pele',elip((0,.112,-.190),(.075,.026,.110)),'#d2626c',.0070)
    for s in(-1,1): e,t=olho((s*.126,.312,-.150),.060,(-s*.02,-.02,-1),'#1b6f8c',.50,.27); cn.p('olho',e,t,.0050,2,.8)
    f.u(ambos(palpebra((.126,.312,-.150),.060,.44,.80,.34,.009)),.010).s(esp(elip((.034,.300,-.405),(.007,.006,.012))),.005,'#1d3444',.003)
    f.u(lambda P:np.maximum((lambda y,z:np.maximum(np.maximum(-(z+.105-(y-.40)*.62),(z-.150-np.maximum(y-.40,0)*.30-.02*np.sin((y-.4)*12))),y-.665))(P[:,1],P[:,2])*.80,np.maximum(np.abs(P[:,0])-.020*np.clip(1-(P[:,1]-.40)/.34,.12,1)-.004,.38-P[:,1])),.040); cn.p('pele',f)
    # óculos de natação na testa
    b=Vol(f.o[0][1],AZ); b.o=[o for o in f.o if o[0]=='+'][:6]; cn.faz()
def caranguejo(m):
    LA='#df4a22'; CL='#ffd3a0'; cn=no_corpo(m,.0085); f=Vol(elip((0,.27,.0),(.345,.230,.250)),LA).u(elip((0,.350,.03),(.300,.175,.220)),.05).u(esp(elip((.250,.300,-.060),(.110,.090,.130))),.05).i(lambda P:-(P[:,1]-.015),.04).u(elip((0,.170,-.040),(.275,.140,.225)),.03,CL,.010)
    f.s(esp(tubo(curva([(.030,0.490,-.140),(.110,0.495,-.050),(.090,0.510,.060),(.170,0.470,.150)],12),.005)),.020)
    rng=random.Random(9); no_=[elip((s*rng.uniform(.03,.27),0,0),.01) for s in(-1,1)]; f.r(lambda P:.0055*np.clip(ruido(P,30)-.28,0,1)*passo(P[:,1],.28,.34)+.0016*fbm(P,40,2)*passo(P[:,1],.24,.30)); f.t(lambda P,C:C*(1+.22*fbm(P,11,3)[:,None])); f.t(lambda P,C:mistura(C,np.tile(lin('#ffb27a'),(len(P),1)),passo(ruido(P,30),.45,.62)*passo(P[:,1],.28,.34)*.8))
    la,_,_=sorriso(cn,f,.135,.345,.040,.074,'#a83418',alt=.030,grosso=.012,fundo=.05); cn.p('pele',la); cn.p('louca',f)
    for i in range(3):
        c=[LA,'#c93f1c','#b8371a'][i]; g=esp(Vol(elip((.305,.130,.040+i*.085),.045),c).u(tubo([(.305,.130,.040+i*.085),(.440,.250-i*.018,.080+i*.105)],[.040,.036]),.02).u(tubo([(.440,.250-i*.018,.080+i*.105),(.530,.075,.110+i*.125),(.560,-.030,.120+i*.135)],[.034,.020,.004]),.012).r(lambda P:.002*fbm(P,30,2))); cn.p('louca',g,None,.0075)
    cn.faz(); braco(m,'louca',LA,(.062,.058,.050),(.290,.27,-.10),(.20,.20),mao=LA,tipo='garra',dobras=0,mat_mao='louca'); 
    # pinças de verdade no aro
    m.no='cabeca'; m.pivos['cabeca']=(0,.965,.12); cn=cena(m,.0066)
    for s in(-1,1):
        cn.p('louca',desl(fio([(s*.095,-.045,-.050),(s*.105,.060,-.065),(s*.112,.140,-.070)],[.036,.027,.034],10),lambda P:.003*np.sin(P[:,1]*160)),LA,.0060); c=(s*.114,.215,-.075); e,t=olho(c,.090,(-s*.10,-.03,-1),'#1f8f6a',.50,.24); cn.p('olho',e,t,.0055,2,.8)
        pz=Vol(palpebra(c,.090,.66 if s>0 else .50,.72,-.05,.011),LA).r(lambda P:.002*fbm(P,40,2)); cn.p('louca',pz,None,.0055); cn.p('pelo',fio([(s*.040,.335,-.118),(s*.115,.362,-.125),(s*.185,.330,-.100)],[.009,.015,.006],10),'#5d1a0c',.0055)
    # chapéu de palha trançada, com fita
    pa=lambda P:mistura(np.tile(lin('#ecd08a'),(len(P),1)),np.tile(lin('#b98f45'),(len(P),1)),passo(np.sin(np.arctan2(P[:,0],P[:,2]-.10)*60)*np.sin(np.hypot(P[:,0],P[:,2]-.10)*230+P[:,1]*190),-.1,.6)*.75); tr=lambda P:.0022*np.sin(np.arctan2(P[:,0],P[:,2]-.10)*60)*np.sin(np.hypot(P[:,0],P[:,2]-.10)*230+P[:,1]*190)
    cn.p('palha',Vol(lambda P:(lambda q:np.maximum(np.abs(P[:,1]-(.045+.05*(q/.25)**2-.02*np.cos(np.arctan2(P[:,0],P[:,2]-.10)*2)))-.008,q-.262)*.8)(np.hypot(P[:,0],P[:,2]-.10)),pa).u(torno([(.150,.045),(.142,.12),(.120,.185),(.085,.200)],(0,0,.10)),.015).r(tr),None,.0066,1); cn.p('tecido_pop',torno([(.156,.070),(.151,.112)],(0,0,.10)),'#17803f',.0068); cn.p('tecido_pop',elip((.150,.105,.03),(.022,.060,.030),rotZ(-.4)),'#e4262c',.0062); cn.faz()
def papangu(m):
    """papangu de Bezerros: máscara pintada, gola de babado e roupa de retalhos"""
    RX='#7c2bb8'; K=[lin(c) for c in('#e4262c','#ffd21a','#1f64d6','#1fa34a','#f26a1b','#d6249a','#17b6c4')]; cn=no_corpo(m); f=tronco(RX,1.14,1.04).r(vinco(.005))
    def ret(P,C): a=np.arctan2(P[:,0],-P[:,2]); u=np.floor(a/(2*math.pi)*12+np.floor(P[:,1]/.075)*.5).astype(int); v=np.floor(P[:,1]/.075).astype(int); D=np.array(K)[(u*3+v*5)%7]; bx=np.minimum(((a/(2*math.pi)*12+np.floor(P[:,1]/.075)*.5)%1),1-((a/(2*math.pi)*12+np.floor(P[:,1]/.075)*.5)%1)); by=np.minimum((P[:,1]/.075)%1,1-(P[:,1]/.075)%1); return D*(1-.45*(np.minimum(bx,by)<.05))[:,None]
    f.t(ret); cn.p('tecido_pop',f,None,None,1)
    for j,(y,R_,A,c) in enumerate(((.385,.200,.055,'#ffd21a'),(.418,.165,.045,'#17b6c4'),(.445,.130,.036,'#e4262c'))):
        def bab(P,y=y,R_=R_,A=A,j=j): a=np.arctan2(P[:,0],-P[:,2]); q=np.hypot(P[:,0],P[:,2]/.88); yy=y-(q-R_)*.40+.017*np.sin(a*15+j*1.3)*passo(q,R_-.05,R_+.05); return np.maximum((np.abs(P[:,1]-yy)-.0045)*.62,np.maximum(q-(R_+A),(.07-q)))
        cn.p('tecido_pop',bab,c,.0066)
    pernas(cn,'tecido_pop','#17b6c4','#e4262c','#ffd21a',1.05,cadarco='#ffd21a',detalhe='#1f64d6'); cn.faz(); braco(m,'tecido_pop','#f26a1b',(.092,.080,.056),(.182,.335,0),punho='#ffd21a',mao='#ffffff',mat_mao='tecido_pop')
    cn=no_cabeca(m,.51,.17,.0070); MA='#fff0d6'; ca=Vol(elip((0,.215,.050),(.245,.262,.225)),'#17b6c4').u(torno([(.20,-.05),(.19,.08)],(0,0,.03)),.06).r(lambda P:.005*np.sin(P[:,1]*40+fbm(P,8,2)*4)*passo(P[:,2],-.02,.06)); cn.p('tecido_pop',ca)
    f=Vol(elip((0,.220,-.045),(.218,.250,.185)),MA).u(elip((0,.070,-.130),(.095,.070,.075)),.07).u(esp(elip((.125,.135,-.150),(.072,.060,.060))),.045).u(esp(tubo([(.035,.330,-.205),(.130,.345,-.165)],[.024,.024])),.04).s(esp(elip((.094,.250,-.240),(.066,.056,.050))),.030); f.u(tubo(curva([(0,.265,-.205),(0,.215,-.270),(0,.175,-.345),(0,.190,-.395)],10),raios([.020,.036,.032,.018],10)),.030,'#e4262c',.006).i(lambda P:P[:,2]-.020,.010)
    base=Vol(f.o[0][1],MA); base.o=[o for o in f.o if o[0]!='i']; f.r(lambda P:.0014*fbm(P,26,2))
    def pinta(P,C):
        x=np.abs(P[:,0]); y=P[:,1]; q=np.hypot(x-.094,y-.250); t=np.arctan2(y-.250,x-.094); ok=(P[:,2]<-.04)&(C[:,1]>.5); lado=P[:,0]>0
        c1=np.where(lado[:,None],K[2],K[3]); C=np.where((ok&(q<.098+.012*np.cos(t*9)))[:,None],c1,C); C=np.where((ok&(q<.078))[:,None],K[1],C); d=np.hypot(x-.140,y-.120); C=np.where((ok&(d<.048))[:,None],K[5],C); C=np.where((ok&(d<.030))[:,None],K[4],C); lo=np.abs(x/.034)+np.abs(y-.405)/.050; C=np.where((ok&(lo<1))[:,None],K[0],C); C=np.where((ok&(lo<.5))[:,None],K[1],C)
        for k in range(3): p=np.hypot(x-.185+.010*k,y-.330+.036*k); C=np.where((ok&(p<.012))[:,None],K[(k*2)%7],C)
        return C
    f.t(pinta); 
    for s in(-1,1): e,t=olho((s*.092,.250,-.150),.058,(-s*.04,-.02,-1),'#1d1310',.52,.40); cn.p('olho',e,t,.0050,2,.8)
    f.u(ambos(palpebra((.092,.250,-.150),.058,.70,.72,0,.009)),.010); la,_,_=sorriso(cn,f,.118,.078,.062,.062,'#d81f2a',alt=.028,grosso=.0165,lingua='#e4637a',fundo=.045); cn.p('louca',la); sobrancelha(cn,f,[(.030,.352),(.095,.395),(.170,.360)],[.010,.017,.006],'#1b1030','louca'); cn.p('louca',f)
    # gorro de duas pontas com guizos
    for s,c,c2 in((-1,'#e4262c','#ffd21a'),(1,'#1fa34a','#1f64d6')): p=[(s*.075,.400,.030),(s*.210,.530,.045),(s*.350,.520,.050),(s*.420,.385,.050)]; cn.p('tecido_pop',desl(fio(p,[.130,.100,.062,.022],18),lambda P:.004*np.sin(P[:,0]*70+fbm(P,10,2)*4)),lambda P,c=c,c2=c2:np.where((np.sin(np.abs(P[:,0])*52)>0)[:,None],lin(c),lin(c2)),.0080,2); cn.p('brilho',Vol(elip((s*.424,.345,.050),.036),'#ffd21a').s(toro((s*.424,.340,.050),.036,.004,1),.003,'#7a5a08',.002),None,.0055)
    cn.p('tecido_pop',toro((0,.375,.030),.225,.026,1,(1,.90)),'#ffd21a'); cn.faz()
def pelo_(m,rr,EL,K,n,L,ok,larg=.017):
    """pelo cacheado: mechas finas sobre os volumes"""
    q=[]; ff=une(*[elip(c,r) for c,r in EL])
    while len(q)<n:
        c,r=EL[rr.randrange(len(EL))]; d=np.array([rr.gauss(0,1) for _ in range(3)]); d/=np.linalg.norm(d); p=V(*c)+d*V(*r)
        if ff(p[None])[0]<-.01 or not ok(p): continue
        q.append((p,grad(ff,p[None])[0]+V(rr.uniform(-.5,.5),rr.uniform(-.3,.3),0),L*rr.uniform(.7,1.2)))
    m.no='piloto'; tiras(m,q,K,rr,larg=larg,ff=ff)
def mel(m):
    """maltês: pelo branco comprido, liso e sedoso, repartido ao meio, olhos e focinho pretos, laço e coleira de crochê"""
    K=['#fbf5ea','#fffdf8','#f3e8d5','#f8f0e2','#ffffff','#eddfc8','#f6ecdb']; BA='#f3e9d8'; rr=random.Random(31); pe=[.0]
    cn=no_corpo(m,.0085); EL=[((0,.15,0),(.190,.17,.160)),((0,.30,0),(.160,.13,.130))]; f=Vol(elip(*EL[0]),BA).u(elip(*EL[1]),.08); cn.p('pelo',f)
    pernas(cn,'pelo',BA,None,dobras=0,gordo=.94); cn.p('pelo',esp(Vol(elip((.146,-.045,-.69),(.058,.048,.080)),'#fffaf0')),None,.008); cn.p('couro',esp(une(*[elip((.146+d*.028,-.062,-.762),(.011,.010,.014)) for d in(-1,0,1)])),'#3a2c2a',.005)
    def croche(P):
        a=np.arctan2(P[:,0],-P[:,2])/(2*math.pi)*9; u=np.abs((a%1)-.5)*2; v=np.abs(P[:,1]-.425)/.022; d=u*1.5+v*.7; C=np.tile(lin('#17151a'),(len(P),1)); C=np.where((d<.95)[:,None],lin('#f2c81e')[None],C); C=np.where((d<.48)[:,None],lin('#c8243a')[None],C); return np.where(((v>.80)&(np.sin(a*40)>0))[:,None],lin('#f2c81e')[None],C)
    cn.p('tecido_pop',lambda P:np.maximum(np.abs(np.hypot(P[:,0],P[:,2]/.94)-.158)-.010,np.abs(P[:,1]-.425)-.024),croche,.0050); cn.p('ouro',Vol(elip((0,.385,-.166),(.026,.028,.009)),'#f0c23a').s(elip((0,.385,-.176),(.010,.011,.006)),.003),None,.0042); cn.faz()
    m.no='piloto'; liso=lambda n,L,larg,ok,EL_,cai:seda(m,rr,EL_,K,n,L,ok,larg,cai)
    liso(520,.150,.015,lambda p:p[1]>.02,[EL[0]],1.25); liso(420,.170,.015,lambda p:p[1]<.40,[EL[1]],1.25)
    pt=curva([(.11,.07,-.02),(.165,.11,-.17),(.205,.11,-.33),(.18,.035,-.48),(.152,-.03,-.60)],14); q=[]
    for i in range(260): s=rr.choice((-1,1)); c=pt[int(rr.random()*13)]*[s,1,1]; a=rr.uniform(-.1,3.3); d=V(math.cos(a),abs(math.sin(a))*.9,-.12); q.append((c+d/np.linalg.norm(d)*.072,d,.085))
    tiras(m,q,K,rr,larg=.014,cai=1.15,ff=ambos(tubo(pt,raios([.088,.082,.070,.058,.052],14))),folga=.008)
    braco(m,'pelo',BA,(.070,.064,.050),(.155,.33,0),mao='#fffaf0',mat_mao='pelo',tipo='pata',dobras=0,h=.009)
    for l,s in(('e',-1),('d',1)):
        for no in('braco_','ante_'):
            m.no=no+l; W=H['VC']+H['VM_']@(H['PULSO']*[s,1,1]); E=np.array(m.pivos['ante_'+l]); O=np.array(m.pivos['braco_'+l]); e=E-O if no=='braco_' else (W-E)*.86; u=e/np.linalg.norm(e); q=[]
            for i in range(120): t=rr.random(); d=np.array([rr.gauss(0,1) for _ in range(3)]); d-=u*d.dot(u); d/=np.linalg.norm(d); q.append((e*t+d*.058,d*.6+u*.5+V(0,-.2,0),.085))
            tiras(m,q,K,rr,ff=tubo([(0,0,0),e],[.072,.062] if no=='braco_' else [.062,.050]),folga=.007,larg=.013,cai=1.0)
    # ---- cabeça redonda, focinho curto
    cn=no_cabeca(m,.47,.17,.0062); f=Vol(elip((0,.235,.02),(.205,.190,.190)),BA).u(elip((0,.168,-.135),(.092,.070,.088)),.055).u(esp(elip((.046,.152,-.180),(.046,.040,.046))),.030).u(elip((0,.104,-.150),(.050,.036,.050)),.03)
    b=Vol(f.o[0][1],BA); b.o=list(f.o)
    for s in(-1,1): e,t=olho((s*.082,.244,-.140),.054,(s*.05,.05,-1),'#3a1c0c',1.05,.60); cn.p('olho',e,t,.0045,2,.35)
    f.u(ambos(palpebra((.080,.246,-.146),.056,.86,1.02,-.08,.0055)),.010,'#8a6a56')
    cn.p('couro',Vol(elip((0,.196,-.232),(.034,.025,.024)),'#120f0e').u(elip((0,.174,-.226),(.011,.020,.013)),.012).s(esp(elip((.014,.190,-.254),(.0070,.0055,.009))),.004),None,.0040)
    p=cola(b,curva([(-.060,.150,0),(-.034,.128,0),(0,.146,0),(.034,.128,0),(.060,.150,0)],18)[:,:2],.002); cn.p('couro',tubo(p,raios([.0025,.005,.005,.005,.0025],len(p))),'#2a1712',.0038); cn.p('pele',Vol(elip((.004,.104,-.196),(.025,.034,.013)),'#f08598').s(elip((.004,.104,-.210),(.0025,.028,.006)),.003,'#d9667c'),None,.0045); cn.p('pelo',f)
    # laço vermelho segurando o topete
    c0=V(0,.418,-.150)
    for s in(-1,1): cn.p('tecido_pop',Vol(elip(c0+[s*.052,.006,0],(.048,.034,.022),rotZ(s*.25)),'#e02a4a').s(elip(c0+[s*.052,.006,-.022],(.026,.014,.010),rotZ(s*.25)),.010,'#a8152f').u(elip(c0+[s*.034,-.036,.004],(.014,.034,.010),rotZ(s*.55)),.008),None,.0048)
    cn.p('tecido_pop',elip(c0+[0,0,-.010],(.019,.021,.019)),'#ff5a74',.0044); cn.faz(); hb=lambda P:b(P); m.no='cabeca'
    def nasce(n,ok,L,cai,larg,dirf=None,folga=.008):
        q=[]; T=0
        while len(q)<n and T<14000:
            T+=1; d=np.array([rr.gauss(0,1) for _ in range(3)]); d/=np.linalg.norm(d); p=V(0,.225,.0)+d*V(.215,.205,.225)
            for _ in range(8): p=p-grad(hb,p[None])[0]*hb(p[None])[0]
            if not ok(p): continue
            g=grad(hb,p[None])[0]; q.append((p,g if dirf is None else dirf(p,g),L*rr.uniform(.8,1.15)))
        tiras(m,q,K,rr,larg=larg,cai=cai,ff=hb,folga=folga)
    face=lambda p:p[2]<-.075 and abs(p[0])<.150 and .100<p[1]<.330
    lado=lambda p,g:V(np.sign(p[0])*.9,.10,g[2]*.3)
    nasce(780,lambda p:not face(p) and p[1]>.18,.195,1.25,.0165,lado)                        # cortina lisa, repartida no meio
    nasce(380,lambda p:not face(p) and .04<p[1]<=.20,.140,1.25,.0165)
    nasce(150,lambda p:p[2]<-.10 and .325<p[1]<.420 and abs(p[0])<.12,.105,.10,.009,lambda p,g:V(-p[0]*1.5,1.2,.55))           # frente puxada para o laço
    nasce(210,lambda p:p[2]<-.105 and p[1]<.185 and abs(p[0])>.036,.120,1.2,.0095,lambda p,g:g*.4+V(np.sign(p[0])*.75,-.30,-.05))      # bigode comprido
    nasce(90,lambda p:p[2]<-.10 and p[1]<.120,.115,1.2,.0095,lambda p,g:g*.5+V(p[0]*3,-.8,-.1))                          # barbicha
    q=[(V(rr.gauss(0,.016),.452,-.036+rr.gauss(0,.014)),V(rr.uniform(-1,1),.95,rr.uniform(-.7,.5)),rr.uniform(.11,.16)) for _ in range(90)]; tiras(m,q,K,rr,larg=.009,cai=.75,ff=hb,folga=.012)      # topete em chafariz
    q=[]
    for s in(-1,1):
        for i in range(190): t=rr.random(); p=V(s*(.170+.030*t),.345-.050*t,.020+rr.uniform(-.060,.075)); q.append((p,V(s*1.0,.05-.5*t,rr.uniform(-.25,.2)),rr.uniform(.22,.28)))
    tiras(m,q,['#f3e8d5','#eddfc8','#fbf5ea','#e6d3b6','#ffffff'],rr,larg=.0165,cai=1.4,ff=hb,folga=.016)
def seda(m,rr,EL,K,n,L,ok,larg,cai):
    q=[]; ff=une(*[elip(c,r) for c,r in EL])
    while len(q)<n:
        c,r=EL[rr.randrange(len(EL))]; d=np.array([rr.gauss(0,1) for _ in range(3)]); d/=np.linalg.norm(d); p=V(*c)+d*V(*r)
        if ff(p[None])[0]<-.01 or not ok(p): continue
        q.append((p,grad(ff,p[None])[0]*.7+V(0,-.25,0),L*rr.uniform(.8,1.15)))
    tiras(m,q,K,rr,larg=larg,ff=ff,cai=cai,folga=.008)
def capivara(m):
    """capivara do Capibaribe em versão pelúcia: cabeção redondo, olhos grandes, bochecha corada, colete salva-vidas e um caju na cabeça"""
    PR='#bd8250'; EC='#7a5030'; CL='#e2b27e'; LA='#ff7420'; rr=random.Random(17); KP=['#bd8250','#cb9360','#ae7343','#d6a272','#c28a58','#a3683a']; cn=no_corpo(m,.0082); pl=lambda P,C:C*(.92+.14*fbm(P*[1,.35,1],60,2))[:,None]
    f=Vol(elip((0,.13,0),(.245,.190,.200)),PR).u(elip((0,.29,0),(.200,.15,.165)),.09).u(tubo([(0,.34,.01),(0,.46,.03)],[.130,.140]),.06).t(lambda P,C:mistura(C,np.tile(lin(CL),(len(P),1)),np.exp(-((P[:,0]/.12)**2+((P[:,1]-.16)/.15)**2))*(P[:,2]<0)*.8)).t(pl); cn.p('pelo',f); b=Vol(f.o[0][1],LA); b.o=list(f.o)
    co=inter(cheia(b,.030),lambda P:np.maximum(P[:,1]-.365,.070-P[:,1]),lambda P:-(np.abs(P[:,0])-.030)*np.where(P[:,2]<0,1,-9)); cn.p('tecido_pop',desl(co,lambda P:.009*np.cos(P[:,1]*62)),LA,.0068)
    for y in(.145,.265): cn.p('tecido_pop',inter(cheia(b,.040),lambda P,y=y:np.abs(P[:,1]-y)-.013),'#ffe04a',.0052); cn.p('plastico',caixa((0,y,-.228+.030*(y>.2)),(.066,.036,.022),.008),'#2a2f3a',.0045)
    pernas(cn,'pelo',PR,None,dobras=0,gordo=1.10); cn.p('couro',esp(Vol(elip((.146,-.040,-.69),(.062,.052,.080)),EC).u(une(*[elip((.146+d*.036,-.058,-.764),(.020,.018,.022)) for d in(-1,0,1)]),.014)),None,.0062); cn.faz()
    braco(m,'pelo',PR,(.080,.070,.056),(.170,.33,0),mao=EC,mat_mao='couro',tipo='pata',dobras=0)
    cn=no_cabeca(m,.47,.17,.0066); f=Vol(elip((0,.240,.030),(.238,.200,.215)),PR).u(elip((0,.180,-.150),(.150,.118,.115)),.085).u(esp(elip((.140,.140,-.085),(.104,.086,.098))),.07).u(elip((0,.205,-.215),(.098,.070,.056)),.05)
    f.u(esp(elip((.152,.430,.055),(.052,.056,.030),rotZ(-.40))),.020).s(esp(elip((.156,.432,.030),(.032,.036,.018),rotZ(-.40))),.012,'#f0a898',.004).s(esp(elip((.040,.225,-.268),(.015,.011,.016))),.012,'#5a3520',.004)
    base=Vol(f.o[0][1],PR); base.o=list(f.o)
    for s in(-1,1): e,t=olho((s*.118,.262,-.138),.070,(s*.10,.05,-1),'#3a1e10',1.02,.60); cn.p('olho',e,t,.0045,2,.45)
    f.u(ambos(palpebra((.118,.262,-.138),.070,.98,1.06,.10,.0060)),.010,'#a86f42')
    f.t(lambda P,C:mistura(C,np.tile(lin(CL),(len(P),1)),passo(-P[:,2],.10,.21)*(1-passo(P[:,1],.150,.215))*.75)).t(lambda P,C:mistura(C,np.tile(lin('#8a5a38'),(len(P),1)),np.exp(-((P[:,0]/.080)**2+((P[:,1]-.235)/.045)**2))*(P[:,2]<-.20)*.75)).t(corado('#ff8f86',(.165,.165,-.165),.066,.70)).t(pl)
    p=cola(base,curva([(-.074,.150,0),(-.040,.122,0),(0,.140,0),(.040,.122,0),(.074,.150,0)],21)[:,:2],.001); f.s(tubo(p,.0050),.006,'#4a2818',.003); cn.p('pele',elip(cola(base,[(0,.112)],-.004)[0],(.022,.016,.012)),'#f08a94',.0042); cn.p('plastico',caixa(cola(base,[(0,.132)],.004)[0],(.036,.022,.012),.005),'#fffaf0',.0038)
    sobrancelha(cn,f,[(.092,.378),(.122,.388),(.150,.378)],[.004,.0075,.004],EC); cn.p('pelo',f)
    c=Vol(elip((0,.505,.010),(.066,.074,.064)),'#ffb02a').t(lambda P,C:mistura(C,np.tile(lin('#ee3a26'),(len(P),1)),passo(P[:,1]+.35*P[:,0],.490,.560))); cn.p('plastico',c,None,.0050); cn.p('couro',elip((.012,.590,.006),(.036,.024,.022),rotZ(.5)),'#6a5a3a',.0042); cn.p('tecido_pop',Vol(elip((-.040,.592,0),(.042,.008,.022),rotZ(.4)),'#4fa03c'),None,.0042); cn.faz()
def maestro(m):
    """maestro de orquestra de frevo: quepe azul com galão, bigode branco, dólman e batuta"""
    PE='#8a5432'; AZ='#1b3f9c'; OU='#eebd3a'; BR='#f6f3ea'; cn=no_corpo(m); f=tronco(BR,1.08,1.02).r(vinco(.004)); cn.p('tecido_pop',f); b=Vol(f.o[0][1],BR); b.o=list(f.o); cn.p('pele',tubo([(0,.36,0),(0,.50,0)],[.088,.072]),PE)
    cn.p('tecido_pop',torno([(.108,.408),(.110,.452),(.096,.456)],(0,0,0),(1,.92)),AZ)
    for i in range(4):
        y=.185+i*.058
        for s in(-1,1): p=cola(b,[(s*x,y+.006*math.cos(x*20)) for x in np.linspace(.012,.110-.006*i,9)],.004,-.40); cn.p('ouro',desl(tubo(p,.0062),lambda P:.0018*np.sin(P[:,0]*320)),OU,.0046)
        cn.p('ouro',elip(cola(b,[(0,y)],.008,-.40)[0],.0125),OU,.0042)
    for s in(-1,1): cn.p('ouro',esp(elip((.178,.392,0),(.058,.014,.052),rotZ(-.35))),OU,.0050) if s>0 else None
    for k in range(9): a=k*.33-.35; cn.p('ouro',esp(tubo([(.178+math.cos(a)*.056,.386,math.sin(a)*.050),(.182+math.cos(a)*.060,.338,math.sin(a)*.054)],[.0070,.0085])),OU,.0048)
    cn.p('couro',toro((0,.150,0),.214,.018,1,(1,.82)),'#14161c'); cn.p('ouro',caixa((0,.150,-.186),(.062,.044,.016),.006),OU,.0045)
    pernas(cn,'tecido_pop',AZ,'#16181e','#0d0e12',1.02,cadarco='#0d0e12'); cn.faz()
    braco(m,'tecido_pop',BR,(.082,.066,.048),(.175,.335,0),punho=OU,mao='#ffffff',mat_mao='tecido_pop',tipo='luva')
    VR=H['VR']; m.no='mao_d'; m.pivos['mao_d']=tuple(H['VC'])
    with m.com(H['VM_']): cn=cena(m,.0045); cn.p('madeira',Vol(tubo([(VR,0,.060),(VR,.02,-.34)],[.0085,.0040]),'#f4ead2').u(elip((VR,-.002,.075),(.018,.018,.026)),.008,'#7a3b1c'),None,.0042); cn.faz()
    cn=no_cabeca(m,.51,.17,.0068); f=cranio(PE,1.02,1.02,1.12,(.034,.036)); f.t(corado('#c25a48',(.120,.125,-.190),.070,.34)); orelha(f,.234,.18,.02); olhos_h(cn,f,.090,.224,-.138,.076,'#4a2a14',.74,.84,-.14); la,L1,_=sorriso(cn,f,.078,.078,.030,.050,'#9a5244',alt=.024,grosso=.0062); cn.p('pele',la)
    sobrancelha(cn,f,[(.042,.326),(.096,.346),(.158,.316)],[.007,.013,.005],'#f7f4ee'); p=cola(f,curva([(.004,.124,0),(.050,.122,0),(.104,.100,0),(.140,.124,0)],16)[:,:2],.012); cn.p('pelo',desl(ambos(tubo(p,raios([.017,.021,.014,.004],16))),lambda P:.0014*np.sin(P[:,1]*520+np.abs(P[:,0])*130)),'#f7f4ee',.0050); cn.p('pele',f)
    cn.p('pelo',Vol(elip((0,.225,.075),(.226,.150,.170)),'#efece4').i(lambda P:-(P[:,2]-.020),.02).r(lambda P:.003*np.abs(ruido(P,44))),None,.0070)
    q=Vol(torno([(.236,.350),(.242,.402),(.268,.468),(.256,.492),(.10,.508)],(0,0,.020),(1,1)),AZ).t(lambda P,C:mistura(C,np.tile(lin('#c4202e'),(len(P),1)),(1-passo(P[:,1],.396,.402)))); cn.p('tecido_pop',q); cn.p('ouro',desl(toro((0,.404,.020),.244,.0085),lambda P:.0022*np.sin(np.arctan2(P[:,2],P[:,0])*70)),OU,.0050)
    cn.p('couro',inter(lambda P:np.abs(P[:,1]-(.350+.42*(P[:,2]+.150)))*.90-.0075,elip((0,.332,-.165),(.200,.20,.150)),lambda P:P[:,2]+.150),'#101218',.0055)
    cn.p('ouro',Vol(elip((0,.448,-.240),(.028,.032,.014)),OU).u(esp(elip((.044,.452,-.230),(.032,.012,.010),rotZ(.45))),.008),None,.0044); cn.faz()
def cangaceira(m):
    """cangaceira: chapéu de couro de meia-lua com estrelas, óculos redondos, lenço de seda e gibão bordado"""
    PE='#b9794c'; CO_='#8a4f26'; CL='#c98d4a'; HA='#1c1210'; K=[lin(c) for c in('#e4262c','#ffd21a','#1f7ad6','#1fa34a','#ffffff')]; cn=no_corpo(m); f=tronco(CO_,.94,.94).r(vinco(.004))
    def bordado(P,C):
        for (x,y,r) in((.085,.300,.034),(.095,.205,.030)):
            u=np.abs(P[:,0])-x; v=P[:,1]-y; q=np.hypot(u,v); a=np.arctan2(v,u); d=q/(r*(.70+.30*np.cos(a*8))); fr=(P[:,2]<0)[:,None]; C=np.where(fr&(d<1.0)[:,None],K[1],C); C=np.where(fr&(d<.62)[:,None],K[0],C); C=np.where(fr&(d<.30)[:,None],K[4],C)
        z=((P[:,1]*30)%1); return np.where(((np.abs(P[:,0])<.018)&(P[:,2]<0))[:,None],np.where((np.abs(z-.5)<.25)[:,None],K[2],K[1]),C)
    f.t(bordado); cn.p('couro',f); cn.p('pele',tubo([(0,.36,0),(0,.50,0)],[.080,.064]),PE)
    def lenco(P): a=np.arctan2(P[:,0],-P[:,2]); C=np.tile(K[0],(len(P),1)); g=np.sin(a*14)*np.sin(P[:,1]*170); C=np.where((g>.45)[:,None],K[1],C); return np.where((g<-.55)[:,None],K[3],C)
    cn.p('tecido_pop',Vol(toro((0,.425,-.005),.108,.034,1,(1,.92)),lenco).u(elip((0,.345,-.158),(.060,.066,.020)),.03,lenco),None,.0062); cn.p('ouro',toro((0,.398,-.166),.018,.0075,1),'#eebd3a',.0042)
    for s in(-1,1):      # cartucheiras cruzadas viram fitas de festa: medalhas no lugar das balas
        b=Vol(f.o[0][1],CO_); b.o=list(f.o); p=cola(b,[(s*(.150-.29*t),.350-.20*t) for t in np.linspace(0,1,14)],.006,-.40); cn.p('couro',tubo(p,.014),CL,.0055)
        for q in p[1:-1:2]: cn.p('ouro',elip(q+[0,0,-.012],(.0105,.0105,.006)),'#f0c444',.0042)
    pernas(cn,'couro',CL,'#5f3519','#2a1a10',.94,cadarco='#ffd21a',detalhe='#e4262c'); cn.faz()
    braco(m,'couro',CO_,(.076,.060,.044),(.165,.335,0),punho='#ffd21a',mao=PE,mat_mao='pele',tipo='mao',pele=PE)
    cn=no_cabeca(m,.51,.17,.0066); f=cranio(PE,.97,.88,1.06,(.025,.025)); f.t(corado('#d2604c',(.120,.128,-.190),.070,.36)); orelha(f,.224,.185,.02); olhos_h(cn,f,.088,.230,-.136,.076,'#4a2a16',.68,.80,.06); la,_,_=sorriso(cn,f,.070,.094,.022,.042,'#b03a3a',alt=.020,grosso=.0072,lado=.14); cn.p('pele',la); sobrancelha(cn,f,[(.040,.326),(.092,.346),(.152,.326)],[.006,.010,.004],HA); cn.p('pele',f)
    for s in(-1,1): c=V(s*.088,.228,-.232); cn.p('ouro',toro_eixo(c,(s*.22,0,-1),.060,.0052),'#d9a834',.0040); cn.p('ouro',fio([c+[s*.058,.006,.010],(s*.205,.232,-.12),(s*.232,.222,.01)],.0042,10),'#d9a834',.0040)
    cn.p('ouro',fio([(-.032,.236,-.244),(0,.250,-.252),(.032,.236,-.244)],.0048,8),'#d9a834',.0040); fios(cn,'pelo',[([(s*.17,.330,-.02),(s*.232,.20,.02),(s*.222,.04,.02),(s*.205,-.08,-.03)],[.05,.050,.042,.012]) for s in(-1,1)]+[([(0,.36,.10),(0,.20,.19),(0,.02,.15)],[.15,.11,.05])],HA)
    # chapéu: copa e aba dobrada para cima em meia-lua
    cn.p('couro',Vol(elip((0,.360,.030),(.238,.155,.225)),CO_).i(lambda P:-(P[:,1]-.330),.012),None,.0070)
    def aba(P): x=P[:,0]/.340; y0=.300+.0*x; topo=.590-.30*np.abs(x)**2.2+.018*np.cos(P[:,0]*0); z=-.212+.62*x*x*.34+.10*(P[:,1]-.30); return np.maximum(np.abs(P[:,2]-z)*.86-.012,np.maximum((P[:,1]-topo)*.80,np.maximum(y0+.050*x*x-P[:,1],np.abs(P[:,0])-.330)))
    def enf(P):
        C=np.tile(lin(CL),(len(P),1)); topo=.590-.30*np.abs(P[:,0]/.340)**2.2; C=np.where((topo-P[:,1]<.022)[:,None],lin('#f0c444')[None],C)
        for x,y,r in((0,.470,.052),(-.135,.440,.036),(.135,.440,.036)):
            u,v=P[:,0]-x,P[:,1]-y; a=np.arctan2(u,v); q=np.hypot(u,v); e=np.abs(((a/(2*math.pi)*5)%1)-.5)*2; d=q/(r*(.45+.55*e)); fr=(P[:,2]<.1)[:,None]; C=np.where(fr&(q<r*1.22)[:,None],lin('#5f3519')[None],C); C=np.where(fr&(d<1)[:,None],lin('#ffe28a')[None],C)
        return C
    cn.p('couro',aba,enf,.0062); cn.faz()
def boi(m):
    """bumba meu boi: veludo preto bordado de lantejoulas, estrela na testa e fitas nos chifres"""
    PR='#1b1620'; K=[lin(c) for c in('#e4262c','#ffd21a','#1f7ad6','#1fa34a','#ffffff','#f26a1b','#d6249a')]; rr=random.Random(8)
    def lant(esc):
        def g(P,C):
            a=np.arctan2(P[:,0],-P[:,2]); v=P[:,1]*esc[1]; cv=np.round(v); u=a*esc[0]+(cv%2)*.5; cu=np.round(u); q=np.hypot(u-cu,(v-cv)*.9); an=np.arctan2(v-cv,u-cu); d=q/(.36*(.80+.20*np.cos(an*6))); k=np.array(K)[((cu*3+cv*5).astype(int))%7]; C=np.where((d<1)[:,None],k,C); C=np.where((d<.52)[:,None],lin(PR)[None],C); return np.where((d<.34)[:,None],K[4],C)
        return g
    cn=no_corpo(m); f=tronco(PR,1.12,1.06).t(lant((2.9,12.0))); cn.p('brilho',f); cn.p('tecido_pop',desl(toro((0,.418,0),.128,.030,1,(1,.92)),lambda P:.006*np.sin(np.arctan2(P[:,2],P[:,0])*22)),lambda P:np.array(K)[(np.floor((np.arctan2(P[:,0],P[:,2])+math.pi)/(2*math.pi)*21).astype(int))%7],.0060)
    cn.p('ouro',torno([(.012,.0),(.030,-.014),(.036,-.060),(.044,-.070)],(0,.390,-.165)),'#f0c444',.0045)
    pernas(cn,'tecido_pop',PR,None,dobras=.003,gordo=1.08); cn.p('couro',esp(Vol(elip((.146,-.050,-.70),(.054,.042,.078)),'#3a2c20').s(tubo([(.146,-.03,-.80),(.146,-.03,-.735)],.0085),.006)),None,.0060); cn.faz()
    braco(m,'tecido_pop',PR,(.086,.070,.052),(.180,.33,0),punho='#ffd21a',mao='#3a2c20',mat_mao='couro',tipo='pata')
    cn=no_cabeca(m,.49,.17,.0070); f=Vol(elip((0,.265,.030),(.190,.180,.185)),PR).u(tubo([(0,.235,-.06),(0,.160,-.185)],[.130,.108]),.06).u(elip((0,.140,-.225),(.110,.080,.066)),.03,'#e9c9b0').u(tubo([(0,-.08,.02),(0,.10,.035),(0,.22,.04)],[.120,.115,.140]),.05)
    f.u(esp(elip((.225,.315,.040),(.082,.040,.024),rotZ(-.25))),.022).s(esp(elip((.236,.318,.020),(.052,.022,.014),rotZ(-.25))),.010,'#e9a0a0',.003).s(esp(elip((.042,.160,-.288),(.020,.015,.020))),.012,'#5a3028',.004)
    base=Vol(f.o[0][1],PR); base.o=list(f.o); f.t(lant((2.9,12.0))).t(lambda P,C:np.where(((P[:,2]<-.165)&(P[:,1]<.222))[:,None],lin('#e9c9b0')[None],C))
    def estrela(P,C): u,v=P[:,0],P[:,1]-.335; a=np.arctan2(u,v); q=np.hypot(u,v); e=np.abs(((a/(2*math.pi)*5+.5)%1)-.5)*2; d=q/(.070*(.42+.58*(1-e))); fr=(P[:,2]<-.02)[:,None]; C=np.where(fr&(q<.082)[:,None],K[0],C); return np.where(fr&(d<1)[:,None],K[4],C)
    f.t(estrela)
    for s in(-1,1): e,t=olho((s*.108,.268,-.122),.068,(s*.20,0,-1),'#6a3818',.74,.40); cn.p('olho',e,t,.0048,2,.6)
    f.u(ambos(palpebra((.108,.268,-.122),.068,.70,.86,-.12,.008)),.014,PR); p=cola(base,[(x,.112-.020*math.cos(x*18)) for x in np.linspace(-.080,.080,17)],.001); f.s(tubo(p,.0060),.006,'#5a2a24',.003); cn.p('brilho',f); cn.p('ouro',toro((0,.118,-.292),.030,.0058,2),'#f0c444',.0042)
    for s in(-1,1): cn.p('couro',Vol(tubo(curva([(s*.105,.405,.030),(s*.215,.440,.020),(s*.285,.530,-.010),(s*.270,.640,-.040)],18),raios([.044,.040,.028,.006],18)),'#f1e6cf').t(lambda P,C:mistura(C,np.tile(lin('#2a1d16'),(len(P),1)),passo(P[:,1],.560,.630))),None,.0055); cn.p('tecido_pop',toro_eixo((s*.150,.415,.028),(s*.9,.4,-.1),.044,.012),K_h[0] if s<0 else K_h[1],.0050)
    cn.p('tecido_pop',Vol(elip((0,.442,-.020),(.050,.030,.040)),'#e4262c').u(esp(elip((.050,.455,-.020),(.040,.030,.030))),.01,'#ffd21a'),None,.0055); cn.faz(); m.no='cabeca'; q=[]
    for s in(-1,1):
        for i in range(16): q.append((V(s*(.155+rr.uniform(-.01,.02)),.405,.030+rr.uniform(-.03,.05)),V(s*rr.uniform(.4,1.0),-.1,rr.uniform(-.2,.9)),rr.uniform(.22,.36)))
    tiras(m,q,['#e4262c','#ffd21a','#1f7ad6','#1fa34a','#ffffff','#f26a1b','#d6249a'],rr,larg=.030,mat='tecido_fita',cai=.80,ff=base,folga=.018)
def manga_curta(cor_,barra=None,mat='tecido_pop',r=(.092,.090)):
    """manga de camiseta por cima do braço nu, com barra na boca"""
    def g(c,no,s,e):
        if no!='braco': return
        n=e/np.linalg.norm(e); c.p(mat,Vol(tubo([(0,0,0),e*.28,e*.60],[r[0],r[0],r[1]]),cor_).r(lambda P:.0035*np.sin(P@n*70+fbm(P,14,2)*4)),None,.0072)
        if barra: c.p(mat,toro_eixo(e*.60,n,r[1]-.004,.0095),barra,.0055)
    return g
def gola(f,y0,inc,r=.0095,n=36):
    """anel que acompanha a boca da gola: acha, em volta do pescoço, onde a roupa cruza o plano y = y0 + inc*z (inc > 0 baixa a frente)"""
    a=np.linspace(0,2*np.pi,n+1); d=np.full(n+1,.05)
    for _ in range(60): Q=np.c_[np.cos(a)*d,y0+inc*np.sin(a)*d,np.sin(a)*d]; d=d-f(Q)*.6
    return tubo(Q,r)
def desenho(im,cx,cy,w):
    """pinta uma imagem na frente da roupa; o fundo dela é a cor do pano"""
    A=(np.asarray(im.convert('RGB'),float)/255)**2.2; h_,w_=A.shape[:2]; k=w/w_
    def g(P): u=np.clip((-(P[:,0]-cx)/k+w_/2).astype(int),0,w_-1); v=np.clip(((cy-P[:,1])/k+h_/2).astype(int),0,h_-1); return A[v,u]
    return g
def passinho(m):
    """MC do passinho: cabelo descolorido na régua, óculos espelhado, corrente grossa, dente de ouro, regata neon e bermuda"""
    PE='#8a5230'; RS='#ff2f92'; CI='#19d3e6'; LM='#c8f22a'; OU='#f2c230'; NV='#f4e2a0'; HA='#22130d'; cn=no_corpo(m); f=tronco(RS,.96,1.0).r(vinco(.004))
    def neon(P,C):
        d=P[:,1]+.55*np.abs(P[:,0]); q=((d*11)%1); C=mistura(C,np.tile(lin('#ff7a1f'),(len(P),1)),passo(P[:,1],.10,.34)*.85); C=np.where(((q<.30)&(P[:,1]<.36))[:,None],lin(CI)[None],C); return np.where(((q>.30)&(q<.40)&(P[:,1]<.36))[:,None],lin(LM)[None],C)
    f.t(neon); cn.p('tecido_pop',f); b=Vol(f.o[0][1],RS); b.o=list(f.o); cn.p('pele',tubo([(0,.35,0),(0,.50,0)],[.094,.072]),PE); cn.p('tecido_pop',toro((0,.408,-.002),.112,.012,1,(1,.92)),LM,.0055)
    def elo(P): a=np.arctan2(P[:,0],-P[:,2]); return .0042*np.sin(a*58)
    p=cola(b,[(x,.372-.150*(1-(x/.135)**2)) for x in np.linspace(-.135,.135,25)],.010,-.42); cn.p('ouro',desl(tubo(p,.0135),lambda P:.0040*np.sin(P[:,0]*330)),OU,.0042); c=p[12]
    cn.p('ouro',Vol(elip(c+[0,-.040,-.012],(.040,.040,.012)),OU).s(toro(c+[0,-.040,-.024],.030,.0035,2),.002,'#8a6410').u(caixa(c+[0,-.040,-.024],(.010,.040,.006),.003),.002,'#fff0b0').u(elip(c+[.010,-.056,-.024],(.012,.009,.005)),.002,'#fff0b0'),None,.0032)      # medalhão com nota musical
    pernas(cn,'pele',PE,None,dobras=0,gordo=.92); cn.p('tecido_pop',Vol(esp(tubo(curva([(.105,.06,0),(.162,.098,-.16),(.200,.108,-.31)],12),raios([.112,.112,.106],12))),CI).t(lambda P,C:np.where((np.abs(np.abs(P[:,0])-.215-.10*np.clip(-P[:,2],0,.3)*0)<.020)[:,None],lin(LM)[None],C)).r(lambda P:.005*np.sin(P[:,2]*44+fbm(P,12,2)*3)),None,.0072)
    cn.p('tecido_pop',esp(tubo([(.152,.020,-.590),(.156,.060,-.555)],[.060,.058])),'#ffffff',.0065); tenis(cn,'#ffffff',LM,'couro',RS,CI); cn.faz()
    def pulseira(c,no,s,e):
        n=e/np.linalg.norm(e)
        if no=='ante' and s>0: c.p('ouro',toro_eixo(e*.72,n,.046,.010),OU,.0042); c.p('ouro',elip(e*.72+V(0,.050,0),(.026,.014,.026)),'#fff0b0',.0042)
        if no=='ante' and s<0: [c.p('plastico',toro_eixo(e*t,n,.045,.0065),k,.0042) for t,k in((.66,RS),(.72,LM),(.78,CI))]
    braco(m,'pele',PE,(.076,.064,.046),(.168,.335,0),mao=PE,mat_mao='pele',tipo='mao',dobras=0,pele=PE,enfeite=pulseira)
    # ---- cabeça
    cn=no_cabeca(m,.51,.17,.0064); f=cranio(PE,.99,.96,1.02,(.031,.032)); f.t(corado('#c25a48',(.120,.125,-.190),.070,.30)); orelha(f,.228,.185,.02); base=Vol(f.o[0][1],PE); base.o=list(f.o)
    la,_,_=sorriso(cn,f,.090,.092,.036,.058,'#a24a48',lambda P:np.where(((P[:,0]>.016)&(P[:,0]<.044))[:,None],lin('#ffc21a')[None],lin('#fffaf0')[None]),alt=.030,grosso=.0070,lado=.10); cn.p('pele',la)
    # sobrancelha com o risquinho e bigode fininho
    sobrancelha(cn,f,[(.050,.330),(.100,.352),(.118,.350)],[.008,.012,.010],HA); sobrancelha(cn,f,[(.132,.345),(.150,.338),(.172,.318)],[.009,.008,.003],HA)
    p=cola(f,curva([(.010,.128,0),(.050,.130,0),(.092,.122,0)],12)[:,:2],.002); cn.p('pelo',ambos(tubo(p,raios([.0035,.0058,.0020],12))),HA,.0040); cn.p('pelo',elip(cola(base,[(0,.022)],.0)[0],(.020,.018,.010)),HA,.0042); cn.p('pele',f)
    # cabelo nevado, baixinho, com risco do lado e degradê
    def corte(P): z=P[:,2]; x=np.abs(P[:,0]); return .376-.040*passo(x,.12,.20)-.135*passo(z,-.095,-.030)*passo(x,.10,.17)-.12*passo(z,.03,.15)-P[:,1]
    def nev(P): C=np.tile(lin(NV),(len(P),1)); g=fbm(P,70,2)[:,None]; C=C*(.90+.16*g); lado=1-passo(P[:,1],.215,.330); C=mistura(C,np.tile(lin('#7a5a36'),(len(P),1)),lado*.75); r=np.abs(P[:,1]-(.350+.22*(P[:,2]-.02))); return np.where(((r<.0075)&(P[:,2]>-.03)&(P[:,2]<.13)&(np.abs(P[:,0])>.13))[:,None],lin(PE)[None],C)
    cn.p('pelo',Vol(inter(infla(base,.016),corte),nev).r(lambda P:.0030*np.abs(ruido(P,75))),None,.0052)
    # óculos de lente única por lado, espelhada
    def lente(s): return lambda P:mistura(mistura(np.tile(lin('#ff3fa8'),(len(P),1)),np.tile(lin('#ff9a2a'),(len(P),1)),passo(P[:,1],.205,.262)),np.tile(lin('#3fe0ff'),(len(P),1)),np.exp(-((P[:,0]*s*1.0-.055-(P[:,1]-.235)*.9)/.014)**2)*.9+passo(np.abs(P[:,0]),.125,.180)*.6)
    for s in(-1,1):
        c0=V(s*.100,.236,-.200); R=rotY(s*.50)@rotZ(s*.20); lf=lambda k,c0=c0,R=R:(lambda P:(lambda q:np.maximum((np.abs(q[:,0]/(.102*k))**2.6+np.abs((q[:,1]-.10*q[:,0])/(.062*k))**2.6)**(1/2.6)-1,np.abs(q[:,2])/.030-1)*.030)((P-c0)@R)); cn.p('brilho',inter(lf(1.0),elip(c0+[0,0,.060],(.150,.110,.092))),lente(s),.0038); cn.p('metal',inter(lf(1.13),elip(c0+[0,0,.058],(.215,.165,.0985)),lambda P,lf=lf:-lf(.93)(P)),'#20232b',.0040); cn.p('metal',fio([(s*.188,.252,-.150),(s*.232,.240,-.060),(s*.244,.222,.020)],[.015,.011,.007],10),'#20232b',.0045)
    cn.p('metal',fio([(-.034,.246,-.234),(0,.254,-.246),(.034,.246,-.234)],.0110,8),'#20232b',.0042)
    for s in(-1,1): cn.p('brilho',elip((s*.252,.140,.004),(.011,.011,.011)),'#ffffff' if s<0 else OU,.0036)
    cn.faz()
def governo(m):
    """Zé do Governo: a camisa branca do governo, com a bandeira e o nome no peito, jeans, bigodinho ralo, cachinhos e lápis na orelha"""
    from PIL import Image,ImageDraw,ImageFont; import os
    PE='#c08455'; BR='#f8f8f4'; AZ='#1747a6'; AM='#ffc81e'; VM='#e02a30'; VD='#14904a'; JE='#3c5f96'; HA='#1d110d'; FO=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','fontes')
    im=Image.new('RGB',(1040,760),BR); d=ImageDraw.Draw(im); X,Y,W,Hh=350,470,340,250; d.rectangle((X,Y,X+W,Y+165),AZ); d.rectangle((X,Y+165,X+W,Y+Hh),'#ffffff'); d.rectangle((X-4,Y-4,X+W+4,Y+Hh+4),outline='#9aa6bd',width=5)      # bandeira de Pernambuco
    for k,c in enumerate((VM,AM,VD)): r=135-k*22; d.arc((X+W/2-r,Y+160-r,X+W/2+r,Y+160+r),180,360,fill=c,width=23)
    d.ellipse((X+W/2-26,Y+100,X+W/2+26,Y+152),AM); d.ellipse((X+W/2-9,Y+4,X+W/2+9,Y+22),AM); d.rectangle((X+W/2-9,Y+176,X+W/2+9,Y+242),VM); d.rectangle((X+W/2-30,Y+192,X+W/2+30,Y+210),VM)
    for tx,y,larg,c in(('GOVERNO',16,1000,AZ),('DE PERNAMBUCO',282,1000,AZ)):
        n=400
        while True:
            F=ImageFont.truetype(os.path.join(FO,'titulo.ttf'),n); q=d.textbbox((0,0),tx,font=F)
            if q[2]-q[0]<=larg: break
            n-=4
        d.text((520-(q[2]+q[0])/2,y-q[1]),tx,font=F,fill=c)
    cn=no_corpo(m); f=tronco(BR,1.0,1.02).r(vinco(.0038)); f.t(lambda P,C:np.where((np.abs(P[:,1]-.112)<.014)[:,None],lin(AZ)[None],np.where((np.abs(P[:,1]-.086)<.007)[:,None],lin(AM)[None],C))); cn.p('tecido_pop',f); b=Vol(f.o[0][1],BR); b.o=list(f.o)
    cn.p('tecido_pop',inter(lambda P:b(P)-.0036+.0060*passo(np.maximum(np.abs(P[:,0])-.142,np.abs(P[:,1]-.300)-.100),-.012,0),lambda P:-b(P)-.007,lambda P:np.abs(P[:,0])-.146,lambda P:np.abs(P[:,1]-.300)-.104,lambda P:P[:,2]),desenho(im,0,.300,.268),.0026)
    cn.p('pele',tubo([(0,.35,0),(0,.50,0)],[.100,.076]),PE); cn.p('tecido_pop',toro((0,.416,-.002),.110,.016,1,(1,.92)),AZ,.0055)
    pernas(cn,'tecido_pop',JE,'#1c1f27','#f4f4ee',.96,dobras=.0055,cadarco='#ffffff'); cn.faz()
    braco(m,'pele',PE,(.074,.060,.043),(.168,.335,0),mao=PE,mat_mao='pele',tipo='mao',dobras=0,pele=PE,enfeite=manga_curta(BR,AZ))
    # ---- cabeça
    cn=no_cabeca(m,.51,.17,.0064); f=cranio(PE,.98,.90,1.10,(.027,.028)); f.t(corado('#dc6a52',(.120,.128,-.190),.070,.38)); orelha(f,.232,.185,.02,1.18); olhos_h(cn,f,.090,.230,-.136,.080,'#4a2814',.80,.90,-.10)
    base=Vol(f.o[0][1],PE); base.o=list(f.o); la,_,_=sorriso(cn,f,.082,.092,.034,.056,'#ab4f45',alt=.026,grosso=.0068,lado=-.16); cn.p('pele',la)
    for s,h in((-1,.030),(1,.0)): p=cola(f,curva([(s*.044,.332+h,0),(s*.096,.356+h,0),(s*.156,.330+h,0)],16)[:,:2],.004); cn.p('pelo',tubo(p,raios([.007,.0115,.004],16)),HA,.0046)      # uma sobrancelha desconfiada
    for s in(-1,1): p=cola(f,curva([(s*.012,.126,0),(s*.044,.124,0),(s*.078,.114,0)],10)[:,:2],.001); cn.p('pelo',tubo(p,raios([.0026,.0042,.0018],10)),'#4a2c1e',.0036)
    cn.p('pele',f)
    def lados(P): z=P[:,2]; x=np.abs(P[:,0]); return .350-.130*passo(z,-.070,-.010)*passo(x,.10,.17)-.12*passo(z,.03,.15)-P[:,1]
    cn.p('pelo',Vol(inter(infla(base,.007),lados),HA).t(lambda P,C:mistura(C,np.tile(lin('#6a4630'),(len(P),1)),(1-passo(P[:,1],.18,.33))*.7)),None,.0062)
    cabelo_cachos(cn,HA,[((0,.385,.030),(.196,.110,.180)),((0,.420,-.090),(.150,.075,.095)),((.090,.430,-.030),(.100,.080,.110)),((-.090,.430,-.030),(.100,.080,.110))],.0080)
    u=V(-.02,.34,-1); u/=np.linalg.norm(u); o=V(-.250,.226,.085); cn.p('madeira',tubo([o,o+u*.170],.0115),AM,.0042); cn.p('madeira',tubo([o+u*.170,o+u*.204],[.0112,.0030]),'#f0cfa0',.0036); cn.p('borracha',elip(o-u*.012,(.0125,.0125,.016)),'#f08a9a',.0042); cn.faz()
K_h=['#e4262c','#ffd21a']
def menino(m):
    """o menino da abertura: camisa listrada, bermuda jeans, chinelo, cabelo de cuia e um dente faltando"""
    PE='#9a5f3a'; HA='#1d120d'; AZ='#1f64d6'; cn=no_corpo(m); f=tronco('#f6f1e4',.90,.94).r(vinco(.004))
    f.t(lambda P,C:np.where((((P[:,1]*9.5+.03*np.sin(P[:,0]*20))%1)<.46)[:,None],lin('#d8342c')[None],C)); g=gola(f,.400,.28); f.i(lambda P:(P[:,1]-.400-.28*P[:,2])*.96,.004); cn.p('tecido_pop',f,ao=.30); cn.p('tecido_pop',g,'#d8342c',.0055)      # de pé, a barriga aparece: a sombra das coxas de quem está sentado não pode ficar pintada na camisa
    cn.p('pele',Vol(inter(infla(tronco(PE,.90,.94),-.006),lambda P:.33-P[:,1]),PE).u(tubo([(0,.40,0),(0,.50,0)],[.074,.064]),.02))
    pernas(cn,'pele',PE,None,dobras=0,gordo=.84); cn.p('jeans' if False else 'tecido_pop',Vol(esp(tubo(curva([(.105,.06,0),(.162,.098,-.16),(.200,.108,-.31)],12),raios([.108,.106,.102],12))),'#3a5f92').r(lambda P:.005*np.sin(P[:,2]*40+fbm(P,12,2)*3)).t(lambda P,C:C*(.88+.24*np.abs(ruido(P,60)))[:,None]),None,.0072)
    cn.p('pele',Vol(esp(elip((.146,-.046,-.655),(.042,.040,.052))),PE).u(esp(elip((.147,-.056,-.740),(.045,.026,.062))),.03),None,.0055); cn.p('borracha',esp(inter(elip((.146,-.086,-.700),(.058,.040,.112)),lambda P:np.abs(P[:,1]+.090)-.010)),AZ,.0055); cn.p('borracha',esp(fio([(.100,-.074,-.690),(.128,-.030,-.735),(.146,-.034,-.775)],.0085,8)),'#ffffff',.0045); cn.p('borracha',esp(fio([(.192,-.074,-.690),(.166,-.030,-.735),(.146,-.034,-.775)],.0085,8)),'#ffffff',.0045); cn.faz()
    braco(m,'pele',PE,(.066,.056,.041),(.156,.335,0),mao=PE,mat_mao='pele',tipo='mao',dobras=0,pele=PE,enfeite=manga_curta('#d8342c','#f6f1e4',r=(.084,.080)))
    cn=no_cabeca(m,.51,.17,.0064); f=cranio(PE,1.0,.90,1.10,(.026,.028)); f.t(corado('#c9573f',(.120,.120,-.190),.075,.34)); orelha(f,.232,.180,.02); base=Vol(f.o[0][1],PE); base.o=list(f.o)
    la,_,_=sorriso(cn,f,.074,.088,.030,.050,'#a24a40',lambda P:np.where(((P[:,0]>-.020)&(P[:,0]<.004))[:,None],lin('#3a1512')[None],lin('#fffaf0')[None]),alt=.024,grosso=.0065,lado=.06); cn.p('pele',la)
    olhos_h(cn,f,.088,.222,-.156,.072,'#2a160c',cima=.40,baixo=.66,pele=PE,ab=.66,pup=.36); sobrancelha(cn,f,[(.044,.332),(.092,.352),(.140,.334)],[.007,.010,.004],HA); cn.p('pele',f)
    def cuia(P): z=P[:,2]; return .300-.055*passo(z,-.12,-.22)*0+.050*passo(-z,.05,.20)-.150*passo(z,-.02,.14)-P[:,1]
    cn.p('pelo',Vol(inter(infla(base,.030),cuia),HA).r(lambda P:.0045*np.sin(np.arctan2(P[:,0],P[:,2]-.02)*46+fbm(P,16,2)*3)).t(lambda P,C:C*(.8+.6*np.abs(ruido(P,34)))[:,None]),None,.0056)
    for x,y,z,a in((-.05,.462,-.02,.3),(.03,.470,.02,-.2),(.07,.455,.07,-.5)): cn.p('pelo',fio([(x,y-.03,z),(x+a*.04,y+.02,z+.01),(x+a*.12,y+.05,z+.03)],[.016,.010,.002],8),HA,.0050)
    cn.faz()
PIL=dict(menino=menino,passinho=passinho,governo=governo,amandinha=amandinha,mel=mel,capivara=capivara,maestro=maestro,cangaceira=cangaceira,boi=boi,ursa=ursa,sahur=sahur,passista=passista,caboclo=caboclo,boneco=boneco,galo=galo,tubarao=tubarao,caranguejo=caranguejo,papangu=papangu)
