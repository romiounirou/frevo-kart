"""Itens da corrida esculpidos em volume contínuo -> modelos/item_*.glb.  Uso: cd tools && python3 itens.py [nomes…]
Mesmo tamanho e mesma origem dos itens antigos, porque a colisão e os ícones dependem disso."""
import sys,os,math,random,numpy as np
ARG=sys.argv[1:]; sys.argv=['x','so=pecas']
import importlib.util
sp=importlib.util.spec_from_file_location('modelos03',os.path.join(os.path.dirname(os.path.abspath(__file__)),'03_modelos.py')); M3=importlib.util.module_from_spec(sp)
try: sp.loader.exec_module(M3)
except SystemExit: pass
from malha import rotX,rotY,rotZ; from esculpe import *; import pilotos, esculpe as E
from pilotos import olho,palpebra,CO
V=lambda *a:np.array(a,float); I={}; pi=math.pi
def item(f): I[f.__name__]=f; return f
def pinta(c,k): return lambda P,C:mistura(C,np.tile(lin(c),(len(P),1)),np.clip(k(P),0,1))
def grao(e=40,a=.12): return lambda P,C:C*(1-a+2*a*fbm(P,e,2))[:,None]
def estrela2(P,R,r,n=5):      # distância aproximada de uma estrela arredondada no plano xy
    a=np.arctan2(P[:,0],P[:,1]); s=2*pi/n; t=np.abs((a+s/2)%s-s/2)/(s/2); q=np.hypot(P[:,0],P[:,1]); return (q-(R+(r-R)*(1-(1-t)**1.6)))*.62
def folha(c,dir_,L,w,cor_='#3c8f3a'):
    """folha com nervura, espessura e curva"""
    d=np.asarray(dir_,float); d/=np.linalg.norm(d); u=np.cross(d,[0,1,0]); u/=np.linalg.norm(u); n=np.cross(u,d); c=np.asarray(c,float)
    def f(P):
        q=P-c; t=q@d/L; x=q@u; h=q@n+.35*L*(np.clip(t,0,1)**2)-.35*np.abs(x)*.5; lar=w*np.sqrt(np.clip(np.sin(np.clip(t,0,1)*pi),1e-4,1))*(1-.35*np.clip(t,0,1)); return np.maximum(np.maximum((np.abs(x)-lar)*.7,np.abs(h)-.0075),np.maximum(-t,t-1)*L)
    def tinta(P,C):
        q=P-c; t=q@d/L; x=np.abs(q@u); C=C*(.80+.40*np.clip(x/w,0,1))[:,None]; C=mistura(C,np.tile(lin('#d6e88a'),(len(P),1)),np.exp(-(x/.007)**2)*.85); return mistura(C,C*1.35,np.exp(-((((t*7-x/w*1.6)%1)-.5)/.10)**2)*.5)
    return Vol(f,cor_).t(tinta)
@item
def caixa(m):
    """presente de vidro furta-cor com fita de cetim, laço e sombrinha"""
    s=.52; m.no='caixa'; m.esfera('caixa_item',(0,0,0),(s,s,s),'#ffd21a',30,22,.26); cn=Cena(m,.024)
    for a in(0,pi/2):
        with m.com(rotY(a)):
            m.caixa('tecido_pop',(0,0,0),(.19,s*2.035,s*2.035),'#e4262c')
            for k in(-1,1): m.caixa('ouro',(k*.080,0,0),(.022,s*2.046,s*2.046),'#ffd24a')
    for i,(a,c) in enumerate(((.4,CO[0]),(.4+pi/2,CO[1]),(.4+pi,CO[0]),(.4+3*pi/2,CO[1]))):
        d=V(math.cos(a),0,math.sin(a)); pt=[d*.03+[0,.55,0],d*.20+[0,.70,0],d*.34+[0,.66,0],d*.27+[0,.56,0],d*.04+[0,.55,0]]; cn.p('tecido_pop',tubo(curva(pt,18)*1.0,.030),c,.021)
    cn.p('tecido_pop',elip((0,.57,0),(.075,.055,.075)),CO[2],.021); cn.faz()
    with m.com(np.eye(3)*1.0,(0,.66,0)): M3.sombrinha(m,.42)
@item
def moeda(m):
    """moeda do frevo: borda serrilhada, sombrinha em relevo de um lado e estrela do outro"""
    m.no='moeda'; cn=Cena(m,.0115); c=V(0,.5,0)
    def f(P):
        q=P-c; r=np.hypot(q[:,0],q[:,1]); a=np.arctan2(q[:,1],q[:,0]); e=np.where(r<.258,.030,.052)-.010*passo(np.abs(r-.262),.012,.0)*0; d=np.maximum(r-.338-.0045*np.cos(a*44),np.abs(q[:,2])-e); return d*.8
    def rel(P):      # relevo: estrela na frente, sombrinha atrás
        q=P-c; est=1-passo(estrela2(q,.190,.088),-.012,.008); x,y=q[:,0],q[:,1]; r=np.hypot(x,y+.05); copa=(1-passo(r,.158,.170))*passo(y,-.052,-.040)*(1-.55*np.exp(-(((np.arctan2(y+.05,x)/(pi/4))%1-.5).__abs__()-.5)**2/.004)); cabo=(1-passo(np.abs(x),.010,.017))*passo(y,-.19,-.18)*(1-passo(y,-.05,-.04)); bol=1-passo(np.abs(r-.0)-.0,.0,.0)*1
        pt=np.exp(-((np.hypot(x,y)-.222)/.007)**2)*(np.cos(np.arctan2(y,x)*36)>0); return np.where(q[:,2]<0,est,np.maximum(copa,cabo))*.020*(np.hypot(x,y)<.25)+pt*.008*(np.hypot(x,y)<.25)
    g=Vol(f,'#ffcb2e').r(rel).t(lambda P,C:mistura(C,np.tile(lin('#fff0a0'),(len(P),1)),np.clip(rel(P)/.02,0,1)*.75)).t(lambda P,C:mistura(C,np.tile(lin('#d98a10'),(len(P),1)),np.exp(-((np.hypot(P[:,0],P[:,1]-.5)-.252)/.010)**2)*.6)); cn.p('ouro',g); cn.faz()
@item
def bolo(m):
    """bolo de rolo: rocambole fininho de goiabada, com açúcar por cima e uma fatia deitada"""
    m.no='bolo'; cn=Cena(m,.0165); o=V(0,.42,0); R=.40
    def rolo(o,z0,z1,R):
        def f(P): q=P-o; r=np.hypot(q[:,0],q[:,1]); return np.maximum(r-R-.006*np.cos(np.arctan2(q[:,1],q[:,0])),np.maximum(z0-q[:,2],q[:,2]-z1))
        def cor_(P,C):
            q=P-o; r=np.hypot(q[:,0],q[:,1]); face=passo(np.maximum(-(q[:,2]-z0),q[:,2]-z1),-.012,-.004); C=C*(.90+.18*fbm(P,30,2))[:,None]; C=mistura(C,np.tile(lin('#c98a3c'),(len(P),1)),passo(r,R-.03,R)*.55)
            return mistura(C,np.tile(lin('#fffaf0'),(len(P),1)),passo(q[:,1]+.10*fbm(P,12,2),R*.62,R*.82)*(1-face)*.92)
        return Vol(infla(f,-.012),'#f3cf86').r(lambda P:.012+.006*fbm(P,26,2)).t(cor_)
    cn.p('massa',rolo(o,-.40,.42,R)); cn.p('massa',rolo(V(0,.40,0),-.56,-.455,.385)); cn.faz()
    for zz,oy,RR in((-.561,.40,.365),(.421,.42,.380),(-.401,.42,.380)):
        t=np.linspace(.9,7.0*2*pi,170); r=RR*t/t[-1]; m.tubo('lataria',np.c_[np.cos(t)*r,oy+np.sin(t)*r,np.full(len(t),zz)],.0125,'#a5182a',6)
@item
def coco(m):
    """coco verde aberto, com polpa, água, canudo listrado e guarda-solzinho"""
    m.no='coco'; cn=Cena(m,.0105)
    f=Vol(elip((0,.38,0),(.37,.42,.37)),'#58a83a').r(lambda P:.020*np.cos(3*np.arctan2(P[:,2],P[:,0]))*np.clip(1-((P[:,1]-.38)/.42)**2,0,1)+.004*fbm(P,16,2)).t(lambda P,C:mistura(C,np.tile(lin('#b9cf5a'),(len(P),1)),passo(P[:,1],.10,.72)*.45+.25*fbm(P*[1,.3,1],22,3))).t(pinta('#7a5a2a',lambda P:(1-passo(P[:,1],-.01,.05))*.8+.35*passo(fbm(P,9,3),.60,.72)))
    f.i(plano((0,1,0),(0,.735,0)),.010).s(elip((0,.75,0),(.150,.12,.150)),.010,'#fffdf4',.003).t(pinta('#f6efd8',lambda P:passo(P[:,1],.712,.728)*(np.hypot(P[:,0],P[:,2])>.15))); cn.p('pele',f); cn.p('vidro_simples',elip((0,.690,0),(.128,.010,.128)),'#eafaff',.012)
    c=curva([(.02,.62,.02),(.07,.92,.0),(.10,1.02,0),(.22,1.09,0)],20); cn.p('plastico',Vol(tubo(c,.024),'#ffffff').t(lambda P,C:np.where((np.sin((P[:,1]+P[:,0]*.6)*70)>0)[:,None],lin('#e4262c')[None],C)),None,.0085)
    def pal(P): q=P-V(-.17,.99,-.02); r=np.hypot(q[:,0],q[:,2]); a=np.arctan2(q[:,2],q[:,0]); return np.maximum(np.abs(q[:,1]+r*.46+.010*np.abs(np.cos(a*4)))-.0075,r-.205)*.8
    cn.p('tecido_pop',Vol(pal,'#ff5a8a').t(lambda P,C:np.where((np.cos(np.arctan2(P[:,2]+.02,P[:,0]+.17)*8)>0)[:,None],lin('#ffe14a')[None],C)),None,.0085); cn.p('madeira',tubo([(-.07,.60,.0),(-.17,1.03,-.02)],.009),'#d9b27a',.0085); cn.faz()
@item
def manga(m):
    """manga-rosa madura com brilho de cera, pintinhas e duas folhas"""
    m.no='manga'; cn=Cena(m,.0095)
    def f(P): q=P-V(0,.42,0); x=q[:,0]-.10*np.sin(q[:,1]*2.6); return (np.sqrt((x/.305)**2+(q[:,1]/.39)**2+(q[:,2]/.262)**2)-1)*.255
    r=Vol(f,'#ffb52a').s(elip((.105,.835,0),(.050,.040,.050)),.030).t(lambda P,C:mistura(C,np.tile(lin('#d63a2c'),(len(P),1)),passo(P[:,1]*1.0+P[:,0]*1.2+.22*fbm(P,5,3),.42,.86))).t(pinta('#6fae3a',lambda P:passo(-P[:,0]*1.1-P[:,1]*.7+.25*fbm(P,6,3),.02,.32)*.65)).t(pinta('#7a3a1a',lambda P:passo(ruido(P,46),.80,.90)*.55)); cn.p('lataria',r); cn.p('madeira',Vol(tubo(curva([(.10,.79,0),(.115,.86,0),(.10,.94,.02)],10),raios([.022,.017,.021],10)),'#6a4a2a'),None,.0085)
    cn.p('plastico',folha((.105,.90,.01),(.95,.30,-.25),.40,.085)); cn.p('plastico',folha((.10,.89,.01),(-.75,.42,-.45),.32,.075,'#4fa03c')); cn.faz()
@item
def caldo(m):
    """caldo de cana gelado: copo americano, gelo, espuma, limão na borda e um pedaço de cana"""
    m.no='caldo'; cn=Cena(m,.0095); n=16
    liq=Vol(torno([(0,.045),(.215,.045),(.287,.675),(0,.675)]),'#a9bf3a').t(lambda P,C:C*(.85+.5*np.clip(P[:,1],0,.7))[:,None]).t(pinta('#dbe58a',lambda P:passo(ruido(P,34),.78,.88)*.8)); cn.p('plastico',liq,None,.0110)
    esp_=Vol(torno([(0,.66),(.285,.66),(.292,.70),(.25,.735),(0,.745)]),'#f6f8dc').r(lambda P:.012*fbm(P,20,2)).t(pinta('#d3dfa0',lambda P:passo(ruido(P,44),.70,.84)*.7)); cn.p('massa',esp_,None,.0105)
    for c,R in((V(-.09,.735,-.10),rotY(.5)@rotX(.4)),(V(.10,.745,.08),rotY(-.3)@rotZ(.5)),(V(.02,.74,-.17),rotY(1.1)@rotX(-.3))): m.no='caldo'; cn.p('vidro_simples',E.caixa(c,(.13,.12,.13),.02,R),'#ffffff',.0115)
    lim=Vol(lambda P:(lambda q:np.maximum(np.hypot(q[:,0],q[:,1])-.165,np.abs(q[:,2])-.020))((P-V(-.29,.80,-.02))@rotY(.45)),'#7ab82e')
    def gom(P,C):
        q=(P-V(-.29,.80,-.02))@rotY(.45); r=np.hypot(q[:,0],q[:,1]); a=np.arctan2(q[:,1],q[:,0]); C=np.where((r<.150)[:,None],lin('#f6fbd8')[None],C); g=(r<.136)&(r>.014)&(np.abs(((a/(2*pi/8))%1)-.5)<.44-.004/np.maximum(r,.02)); return np.where(g[:,None],lin('#cfe45a')[None]*(.9+.2*ruido(P,60))[:,None],C)
    cn.p('plastico',lim.t(gom),None,.0085)
    ca=V(.15,.0,.09); d=V(.16,1.0,.02); d/=np.linalg.norm(d); cn.p('plastico',Vol(tubo([ca+d*.35,ca+d*1.08],.046),'#9dbb4a').r(lambda P:.007*np.exp(-((((P[:,1]*5.2)%1)-.5)/.07)**2)).t(pinta('#5f7a2a',lambda P:np.exp(-((((P[:,1]*5.2)%1)-.5)/.06)**2)*.8)).t(pinta('#f4f0c8',lambda P:passo((P-ca)@d,1.068,1.074))),None,.0085); cn.faz()
    ang=np.linspace(0,2*pi,n,False); m.torno('vidro_simples',[(0,0),(.235,.0),(.245,.03),(.325,.80),(.332,.815),(.318,.815),(.310,.79)],(0,0,0),'#e6f7ea',32)
    for i in range(n): a=ang[i]; m.tubo('vidro_simples',[(math.cos(a)*.246,.05,math.sin(a)*.246),(math.cos(a)*.296,.50,math.sin(a)*.296)],[.012,.006],'#ffffff',5)
@item
def tapioca(m):
    """tapioca dobrada, recheada de coco e queijo coalho, em folha de bananeira"""
    m.no='tapioca'; r=random.Random(9); cn=Cena(m,.0110)
    cn.p('pele',Vol(lambda P:np.maximum(np.abs(P[:,1]-.020-.10*(np.hypot(P[:,0]/.70,P[:,2]/.56)**3)*(.6+.4*np.sin(P[:,0]*7)))-.012,np.hypot(P[:,0]/.70,P[:,2]/.56)*.56-.56)*.75,'#3f8f3a').t(lambda P,C:C*(.8+.35*(np.cos(P[:,0]*70+P[:,2]*10)>.2))[:,None]).t(pinta('#c9dc7a',lambda P:np.exp(-(P[:,2]/.014)**2))))
    def meia(P,s):      # massa dobrada: duas abas que se abrem para a frente
        q=P-V(0,.10,.22); b=.62 if s>0 else .06; y=q[:,1]-(-q[:,2])*b*1.5*1.0-.030*np.sin(q[:,0]*9+s)*(-q[:,2])*1.5-(.060 if s>0 else 0)*np.sqrt(np.clip(-q[:,2]/.5,0,1)); return np.maximum(np.maximum(np.abs(y)-.022,np.hypot(q[:,0]/1.12,np.minimum(q[:,2],0))-.50),q[:,2]-.004)*.72
    t=Vol(lambda P:meia(P,-1),'#fbf7ec').u(lambda P:meia(P,1),.02).u(tubo([(-.50,.12,.22),(.50,.12,.22)],.040),.03).r(lambda P:.007*fbm(P,34,3)).t(pinta('#d9b478',lambda P:passo(fbm(P,7,3),.56,.74)*.65)).t(grao(60,.05)); cn.p('pele',t,ao=.35)
    for i in range(30): x=r.uniform(-.42,.42); z=r.uniform(-.27,.03)-.02; R=rotY(r.uniform(0,3))@rotX(r.uniform(-.4,.4)); cn.p('massa',Vol(E.caixa((x,.155+.26*(-z)+r.uniform(-.01,.05),z),(.090,.045,.060),.010,R),r.choice(['#ffe08a','#f7cf62','#ffd977'])).t(pinta('#b8702a',lambda P:passo(P[:,1]+.05*ruido(P,50),.300,.330)*.8)),None,.0115,ao=.4)
    cn.faz()
    for i in range(170): a=r.uniform(-.44,.44); z=r.uniform(-.34,.0); y=.180+.30*(-z)+r.uniform(-.02,.06); t=r.uniform(0,6.28); d=V(math.cos(t),r.uniform(-.3,.3),math.sin(t))*r.uniform(.025,.05); p=V(a,y,z); m.tubo('massa',[p-d,p+[0,.010,0],p+d],[.004,.0075,.003],'#ffffff',4)
@item
def rojao(m):
    """rojão de São João com bico de ogiva, papel enrolado, asas arredondadas, pavio aceso e carinha brava"""
    m.no='rojao'; cn=Cena(m,.0100); R=rotX(-pi/2+.30); o=V(0,.45,.05); L=lambda P:(P-o)@R      # eixo local y = frente
    corpo_=Vol(lambda P:torno([(0,-.44),(.180,-.44),(.205,-.36),(.215,.10),(.205,.34),(.165,.52),(.095,.68),(.030,.77),(0,.78)])(L(P)),'#fff4e0')
    def lis(P,C):
        q=L(P); y=q[:,1]; a=np.arctan2(q[:,0],q[:,2]); u=((a/(2*pi)*2+y*2.6)%1); C=np.where(((y<.30)&(u<.5))[:,None],lin('#1f64d6')[None],C); C=np.where((y>.36)[:,None],lin('#e4262c')[None],C); return np.where((np.abs(y-.33)<.034)[:,None],lin('#ffd21a')[None],C)
    corpo_.t(lis).r(lambda P:.010*np.exp(-((L(P)[:,1]-.33)/.030)**2)+.008*np.exp(-((L(P)[:,1]+.40)/.03)**2)); cn.p('lataria',corpo_)
    for i in range(4):
        a=i*pi/2+pi/4; d=V(math.cos(a),0,math.sin(a)); n=V(-d[2],0,d[0])
        def asa(P,d=d,n=n): q=L(P); x=q@d; y=q[:,1]; h=np.abs(q@n)-.022; return np.maximum(np.maximum(h,np.maximum(.15-x,x-.40+.55*np.clip(y+.28,0,1))),np.maximum(-.56+(-.0)-y+.35*(.40-x),y+.05-.2*(.40-x)))*.72
        cn.p('lataria',Vol(infla(asa,.010),'#ffd21a').t(lambda P,C,d=d:mistura(C,np.tile(lin('#ff7a1a'),(len(P),1)),passo(L(P)@d,.28,.38)*.8)))
    cn.p('ferro',lambda P:torno([(.09,-.54),(.165,-.54),(.150,-.42),(.09,-.42)])(L(P)),'#3a3d46')
    G=lambda p:o+R@np.asarray(p,float); f0=corpo_
    for s in(-1,1): c=G((s*.098,.36,.165)); mi=R@V(s*.25,.75,1); e,t=olho(c,.062,mi,'#2a1408',.70,.42); cn.p('olho',e,t,.0055,2,.45)
    q=[G(p) for p in((-.080,.500,.150),(-.035,.530,.150),(.035,.530,.150),(.080,.500,.150))]; cn.p('couro',fio(q,.012,12),'#2a1420',.0065)
    for s in(-1,1): cn.p('couro',fio([G((s*.035,.345,.236)),G((s*.10,.300,.236)),G((s*.165,.270,.200))],[.010,.016,.006],10),'#2a1420',.0065)
    cn.faz()
    for i in range(16): a=i*.73; k=1+.3*(i%3); m.tubo('farol',[G((math.cos(a)*.07,-.50,math.sin(a)*.07)),G((math.cos(a)*.11,-.62-.03*k,math.sin(a)*.11)),G((math.cos(a+.5)*.035,-.70-.10*k,math.sin(a+.5)*.035))],[.045,.050,.003],('#fff0a0','#ffb02a','#ff6a1a')[i%3],7)
@item
def caranguejo(m):
    """guaiamum bravo: casco granulado, pinças de verdade e pernas dobradas"""
    m.no='caranguejo'; cn=Cena(m,.0100); c='#dd4a28'; cl='#ffb48a'
    casco=Vol(lambda P:(np.sqrt((P[:,0]/(.44*(1-.25*np.clip(P[:,2],-.4,.4))))**2+((P[:,1]-.36)/np.where(P[:,1]>.36,.225,.15))**2+(P[:,2]/.335)**2)-1)*.16,c).r(lambda P:.012*passo(ruido(P,20),.62,.82)*(P[:,1]>.36)-.014*np.exp(-((np.abs(P[:,0])-.13-.10*P[:,2])/.020)**2)*(P[:,1]>.40)).t(pinta(cl,lambda P:1-passo(P[:,1],.25,.36))).t(pinta('#8a1f1a',lambda P:passo(P[:,1]+.20*fbm(P,7,3),.52,.70)*.65)).t(pinta('#ffe0b8',lambda P:passo(ruido(P,20),.74,.86)*(P[:,1]>.42)*.6)); cn.p('plastico',casco)
    for s in(-1,1):
        for i in range(4): z=-.13+i*.125; k=[1,1.08,1.05,.9][i]; j=fio([(s*.34,.33,z),(s*(.50*k),.50,z+(i-1.3)*.08),(s*(.66*k),.36,z+(i-1.3)*.14),(s*(.76*k),.02,z+(i-1.3)*.17)],[.050,.058,.045,.010],16); cn.p('plastico',Vol(j,c).t(pinta('#5a1a18',lambda P:1-passo(P[:,1],.02,.16))).t(pinta(cl,lambda P:np.exp(-((P[:,1]-.40)/.03)**2)*.5)))
        b=1.0 if s<0 else 1.28; o=V(s*.40,.50,-.52); cn.p('plastico',fio([(s*.29,.36,-.20),(s*.46,.44,-.32),(s*.44,.48,-.46)],[.070,.080,.060],14),c)
        gar=Vol(elip(o,(.135*b,.125*b,.150*b)),c).u(fio([o+V(-s*.02,.02,-.10)*b,o+V(-s*.10,.05,-.26)*b,o+V(-s*.17,.02,-.36)*b],[.080*b,.062*b,.014],12),.05).u(fio([o+V(s*.05,-.05,-.10)*b,o+V(s*.02,-.09,-.24)*b,o+V(-s*.10,-.07,-.34)*b],[.066*b,.050*b,.012],12),.04).r(lambda P:.008*passo(ruido(P,24),.66,.84)); gar.t(pinta('#fff0dc',lambda P,o=o,b=b:passo(o[2]-P[:,2],.17*b,.33*b))).t(pinta('#8a1f1a',lambda P:passo(P[:,1],.55,.68)*.45)); cn.p('plastico',gar)
        cn.p('plastico',fio([(s*.105,.50,-.24),(s*.115,.62,-.29)],[.036,.030],8),c); e,t=olho((s*.120,.700,-.305),.088,(s*.05,-.05,-1),'#3a1a0c',.62,.36); cn.p('olho',e,t,.0065,2,.45); cn.p('plastico',palpebra((s*.120,.700,-.305),.088,.62,1.15,-.35,.010),c,.0070)
    cn.p('couro',fio([(-.10,.300,-.312),(-.04,.272,-.330),(.04,.272,-.330),(.10,.300,-.312)],.013,12),'#5a1418',.0070); cn.faz()
@item
def toro(m):
    """toró: nuvem gorda e zangada, com raio e pingos"""
    m.no='toro'; cn=Cena(m,.0140); B=[(-.34,.60,.02,.24),(-.12,.76,.06,.28),(.16,.72,.04,.30),(.38,.58,.02,.22),(.02,.56,-.10,.27),(-.20,.52,-.08,.20),(.24,.53,-.06,.21)]
    f=Vol(elip(B[0][:3],(B[0][3],B[0][3]*.86,B[0][3]*.9)),'#8ea0b8')
    for x,y,z,r in B[1:]: f.u(elip((x,y,z),(r,r*.86,r*.90)),.055)
    f.r(lambda P:.030*fbm(P,7,3)).t(lambda P,C:mistura(np.tile(lin('#4a566e'),(len(P),1)),np.tile(lin('#d5deea'),(len(P),1)),passo(P[:,1]+.06*fbm(P,6,2),.40,.92))); b=Vol(f.o[0][1],'#fff'if False else '#ffffff'); b.o=list(f.o)
    for s in(-1,1): e,t=olho((s*.115+.02,.62,-.325),.072,(s*.05,-.12,-1),'#1f3f7a',.64,.36); cn.p('olho',e,t,.0070,2,.45); f.u(palpebra((s*.115+.02,.62,-.325),.072,.50,1.0,-.45,.010),.014,'#56627a')
    cn.p('couro',fio([(-.05,.475,-.362),(.02,.500,-.366),(.09,.475,-.362)],.014,12),'#232a3c',.0075); cn.p('tecido_felpa' if False else 'massa',f)
    def raio(P): q=P-V(.02,.12,-.05); x,y=q[:,0],q[:,1]; e=np.where(y>.05,.10-.55*(y-.05)*0+(-.35*(y-.05)),0)*0; a=np.maximum(np.abs(x+.02-.42*(y-.12))-.062,np.abs(y-.14)-.15); d=np.maximum(np.abs(x-.02-.42*(y+.10))-.066+.30*np.clip(-y-.02,0,1)*.62,np.abs(y+.13)-.17); t=np.maximum(np.abs(x-.0)-.115,np.abs(y+.002)-.026); return np.maximum(np.minimum(np.minimum(a,d),t),np.abs(q[:,2])-.032)*.75
    cn.p('lataria',Vol(infla(raio,.008),'#ffd21a')); g=random.Random(3)
    for i in range(11): x=(i-5)*.085; y=.06+.13*(i*3%4)/1.6; z=.10*math.sin(i*2.1); cn.p('lataria',Vol(elip((x,y,z),(.030,.036,.030)),'#4fb4f2').u(tubo([(x,y,z),(x,y+.075,z)],[.022,.002]),.016),None,.0100)
    cn.faz()
@item
def tubarao(m):
    """tubarão-cabeça-chata: corpo inteiro com cauda em foice, guelras, gengiva e duas fileiras de dentes"""
    m.no='tubarao'; E.LIM=1.8; cn=Cena(m,.0155); AZ='#4a7896'
    z=np.linspace(-1.46,1.42,40); prof=np.interp(z,[-1.46,-1.36,-1.10,-.55,.0,.55,1.0,1.42],[.10,.235,.375,.465,.445,.31,.165,.075]); yc=np.interp(z,[-1.46,-1.0,0,1.42],[.68,.645,.62,.74]); base=tubo(np.c_[0*z,yc,z],prof)
    f=Vol(lambda P:base(P*[.94,1,1]),AZ)
    f.u(tira(lambda P:(np.maximum(np.maximum(-.33-(P[:,2]+.10)+.60*(P[:,1]-1.0),(P[:,2]-.42)+.10*(P[:,1]-1.0)),np.maximum(.80-P[:,1],P[:,1]-1.50+.35*np.abs(P[:,2]-.45)))*.75).clip(np.abs(P[:,0])-.055+.03*np.clip(P[:,1]-1.0,0,1)),lambda P:np.ones(len(P))),.07)
    def cauda(P): y=P[:,1]-.74; zz=P[:,2]-1.30; ab=np.abs(y); L=np.where(y>0,.72,.50); return np.maximum(np.maximum(np.abs(P[:,0])-.045*(1-ab/L*.7),ab-L),np.maximum(-(zz)+.62*ab,zz-.62*ab-.30*(1-ab/L)-.02))*.62
    f.u(cauda,.05); f.u(esp(lambda P:(lambda q:np.maximum(np.maximum(np.abs(q[:,1])-.045*(1-np.clip(q[:,0]/.80,0,1)*.7),q[:,0]-.72),np.maximum(-.22+.75*q[:,0]-q[:,2],q[:,2]-.26-.35*q[:,0]))*.62)((P-V(.30,.46,-.18))@rotZ(-.32))),.06)
    boca=lambda P:(np.sqrt((P[:,0]/.270)**2+((P[:,1]-.455-.10*(P[:,0]/.27)**2)/.105)**2+((P[:,2]+1.28)/.30)**2)-1)*.10
    f.t(lambda P,C:mistura(C,np.tile(lin('#f4f7f6'),(len(P),1)),1-passo(P[:,1]-.05*np.sin(P[:,2]*5)-.03*fbm(P,6,2),.46,.53))).t(lambda P,C:C*(.88+.2*fbm(P*[1,1,.4],14,3))[:,None]).t(pinta('#2f5672',lambda P:passo(P[:,1],.86,1.15)*.55)); f.s(boca,.020,'#b8303c',.010)
    for i in range(4): f.s(esp(elip((.415-.004*i,.62,-.72+i*.085),(.05,.13,.013))),.012,'#274a63')
    f.s(esp(elip((.105,.78,-1.395),(.022,.016,.03))),.01,'#20303c'); cn.p('plastico',f)
    for s in(-1,1): e,t=olho((s*.325,.775,-1.045),.085,(s*.85,.10,-1),'#14222c',.72,.44); cn.p('olho',e,t,.0085,2,.45); cn.p('plastico',palpebra((s*.325,.775,-1.045),.085,.80,1.25,-.30,.010),'#3a6680',.0090)
    cn.p('pele',elip((0,.405,-1.24),(.17,.040,.20)),'#ef7f8c',.0110); cn.faz()
    for k,(y0,d,n) in enumerate(((.545,-.085,13),(.375,.065,11))):
        for i in range(n):
            a=(i-(n-1)/2)/((n-1)/2); x=a*.225; zz=-1.50+.215*a*a+(.045 if k else 0); y=y0+(.055 if k==0 else .08)*a*a; m.torno; w=.020
            for lado in(0,1):
                p=[V(x-w,y,zz),V(x+w,y,zz),V(x,y,zz+.03),V(x,y+d,zz+.006)]; 
            for t in((0,3,1),(1,3,2),(2,3,0)): tr=np.array([[p[j] for j in t]]); m.tris('brilho',np.concatenate([tr,tr[:,::-1]]),'#ffffff')
@item
def galo(m):
    """Galo da Madrugada em miniatura: o mesmo boneco do piloto, gordinho, com gola de frevo e cauda de plumas"""
    m.no='galo'; cn=Cena(m,.0135); AM='#ffc21a'; pena=lambda P:.010*np.clip(np.sin(P[:,1]*46+2.2*np.sin(np.arctan2(P[:,0],P[:,2])*7)),0,1)
    b=Vol(elip((0,.46,.06),(.30,.31,.36)),AM).u(elip((0,.72,-.05),(.19,.20,.18)),.10).u(elip((0,.98,-.14),(.165,.170,.170)),.07).r(pena).t(pinta('#fff3dc',lambda P:passo(P[:,1]+P[:,2]*.2,.83,.90))).t(pinta('#ff8a1a',lambda P:(1-passo(P[:,1],.18,.42))*.6)); cn.p('pelo',b)
    for i,(y,r,c) in enumerate(((.62,.285,CO[0]),(.695,.260,CO[1]),(.765,.232,CO[2]),(.830,.205,CO[3]))): cn.p('tecido_pop',Vol(lambda P,y=y,r=r:(lambda q:np.maximum(np.abs(P[:,1]-y+(q-r+.06)*.75+.016*np.sin(np.arctan2(P[:,0],P[:,2]+.05)*16))-.011,np.maximum(q-r-.045,r-.09-q))*.72)(np.hypot(P[:,0],P[:,2]+.055)),c))
    for s in(-1,1): cn.p('pelo',Vol(elip((s*.285,.47,.08),(.060,.175,.235),rotX(-.35)),'#e4262c').r(lambda P:.012*np.sin((P[:,1]-P[:,2]*.6)*52)).t(pinta('#ffd21a',lambda P:1-passo(P[:,1]-P[:,2]*.5,.24,.36))).t(pinta('#1f64d6',lambda P:passo(P[:,2],.18,.28)))); e,t=olho((s*.090,1.02,-.255),.064,(s*.18,0,-1),'#5a2a0c',.66,.38); cn.p('olho',e,t,.0055,2,.45); cn.p('plastico',tubo([(s*.12,.22,.05),(s*.12,.05,.03)],.030),'#f28a1a'); cn.p('plastico',une(*[tubo([(s*.12,.035,.03),(s*.12+d*.085,.022,-.09+abs(d)*.03)],[.030,.014]) for d in(-1,0,1)]+[tubo([(s*.12,.035,.03),(s*.12,.022,.12)],[.028,.012])]),'#f28a1a')
    cn.p('plastico',Vol(elip((0,.960,-.330),(.062,.045,.125),rotX(-.18)),'#ffa21a').s(elip((0,.935,-.43),(.09,.006,.10)),.004,'#a5480c').u(elip((0,.918,-.300),(.045,.026,.075)),.006,'#f0860c'),None,.0070); cn.p('tecido_pop',Vol(elip((-.026,.865,-.295),(.030,.060,.026)),'#e4262c').u(elip((.026,.865,-.295),(.030,.060,.026)),.012),None,.0080)
    cr=[elip((0,1.195+.050*math.sin(i*.9+.4),-.255+i*.080),(.034,.090+.012*math.sin(i*1.1),.050)) for i in range(5)]; f=Vol(cr[0],'#e4262c'); [f.u(q,.018) for q in cr[1:]]; cn.p('tecido_pop',f)
    for i in range(11):
        a=(i-5)*.20; k=1-.10*abs(i-5)/5; p=curva([(math.sin(a)*.05,.52,.30),(math.sin(a)*.30,.95*k+.03,.48),(math.sin(a)*.56,1.18*k,.62),(math.sin(a)*.76,1.02*k,.86)],16); c=CO[i%4]; cn.p('pelo',Vol(tubo(p,raios([.030,.060,.078,.055,.010],16)),c).t(lambda P,C,a=a:mistura(C,np.tile(lin('#fff4d0'),(len(P),1)),np.exp(-(((P[:,1]*20)%1-.5)/.12)**2)*.22)).t(pinta('#ffe37a',lambda P:passo(P[:,2],.76,.86)*.8)))
    cn.faz()
@item
def clarim(m):
    """clarim de orquestra de frevo, com três pistos, dobras e fitas"""
    m.no='clarim'; O='#f4b62c'; o=V(0,.5,0); R=rotY(-.5)@rotX(.12); G=lambda *p:o+R@V(*p); cn=Cena(m,.0085); L=lambda P:(P-o)@R
    cn.p('ouro',Vol(tubo([G(0,.12,.60),G(0,.12,-.30)],.030),O).u(lambda P:cheia(torno([(0,0),(.034,.0),(.040,.10),(.062,.20),(.105,.29),(.175,.36),(.262,.405),(.262,.43),(0,.43)]),.0)(np.stack([L(P)[:,0],-(L(P)[:,2]+.20),L(P)[:,1]-.12],1)) if False else torno([(.022,0),(.040,.0),(.044,.12),(.066,.22),(.112,.31),(.188,.375),(.275,.405),(.283,.418),(.272,.428),(.180,.400),(.098,.335),(.050,.24),(.022,.12)])(np.stack([L(P)[:,0],-(L(P)[:,2]+.20),L(P)[:,1]-.12],1)),.012).t(pinta('#ffe89a',lambda P:passo(-L(P)[:,2],.585,.615)*.8)))
    a=np.linspace(0,2*pi,49); la=[G(0,-.055+math.sin(t)*.175,.12+max(-.33,min(.33,math.cos(t)*.44))) for t in a]; cn.p('ouro',tubo(la,.0235),O); la2=[G(.055,.02+math.sin(t)*.10,.33+max(-.16,min(.16,math.cos(t)*.22))) for t in a[::2]]; cn.p('ouro',tubo(la2,.017),O)
    for i in range(3):
        zz=.0+i*.105; cn.p('metal',Vol(tubo([G(0,-.150,zz),G(0,.235,zz)],.0445),'#e9e6de').r(lambda P:.006*(np.exp(-((L(P)[:,1]-.20)/.016)**2)+np.exp(-((L(P)[:,1]+.115)/.016)**2)+np.exp(-((L(P)[:,1]-.03)/.012)**2)))); cn.p('ouro',Vol(tubo([G(0,-.150,zz),G(0,-.178,zz)],[.047,.030]),O)); cn.p('ouro',Vol(tubo([G(0,.235,zz),G(0,.258,zz)],[.047,.038]),O)); cn.p('metal',tubo([G(0,.25,zz),G(0,.315+.02*(i%2),zz)],.012),'#ffffff'); cn.p('brilho',elip(G(0,.330+.02*(i%2),zz),(.042,.014,.042)),'#fff6e2')
    cn.p('metal',tubo([G(0,.12,.58),G(0,.12,.655),G(0,.12,.70)],[.020,.030,.052]),'#eeeef2'); cn.p('ouro',fio([G(0,.15,-.10),G(0,.23,-.13),G(0,.21,-.19),G(0,.15,-.17)],.012,14),O)
    for i,x in enumerate((-.09,-.03,.03,.09)): cn.p('tecido_pop',Vol(lambda P,x=x:(lambda q:np.maximum(np.maximum(np.abs(q[:,2]-.02-.030*np.sin(q[:,1]*13+x*30))-.0065,np.abs(q[:,0]-x*(1.2-q[:,1]*2.2)*.8)-.030),np.maximum(q[:,1]-.10,-.42-q[:,1]-.3*np.abs(q[:,0]-x)+x*.4))*.72)(L(P)),CO[i]))
    cn.p('tecido_pop',Vol(elip(G(0,.115,.02),(.055,.050,.050)),CO[1])); cn.faz()
@item
def sombrinha(m):
    """sombrinha de frevo com gomos estufados, varetas, ponteira dourada e franja"""
    m.no='sombrinha'; R=rotZ(.2); o=V(0,.45,0); L=lambda P:(P-o)@R; cn=Cena(m,.0135); ra=.72; H0=.52
    def copa(P):
        q=L(P); r=np.hypot(q[:,0],q[:,2]); a=np.arctan2(q[:,2],q[:,0]); u=np.abs(np.cos(a*4)); t=np.clip(r/ra,0,1.2); y=H0-.36*t**2.1-.015*t+.055*(1-u)**1.2*t*0+.050*t*(np.abs(np.sin(a*4))-.6); bor=ra*(1-.085*np.abs(np.sin(a*4))); return np.maximum(np.abs(q[:,1]-y)-.0115,r-bor)*.70
    def gomo(P,C):
        q=L(P); a=np.arctan2(q[:,2],q[:,0]); r=np.hypot(q[:,0],q[:,2]); k=np.floor((a+pi)/(pi/4)).astype(int)%4; C=np.array([lin(c) for c in CO])[k]; t=np.abs(np.sin(a*4)); C=C*(.80+.30*np.clip(t,0,1))[:,None]; C=np.where((q[:,1]<H0-.36*np.clip(r/ra,0,1.2)**2.1-.015*r/ra+.05*r/ra*(t-.6)-.004)[:,None],C*.62,C); return mistura(C,np.ones((len(P),3)),passo(r,ra*(1-.085*t)-.030,ra*(1-.085*t)-.020)*.92)
    cn.p('tecido_pop',Vol(copa,'#ffffff').t(gomo))
    G=lambda *p:o+R@V(*p)
    for i in range(8): a=i*pi/4; c,s=math.cos(a),math.sin(a); cn.p('metal',tubo([G(c*r_*ra,H0-.36*r_**2.1-.015*r_-.030*r_-.016,s*r_*ra) for r_ in(.04,.3,.55,.8,1.0)],.0085),'#f0e2b0',.0110); cn.p('ouro',elip(G(c*ra*1.005,H0-.41,s*ra*1.005),(.020,.020,.020)),'#ffd24a',.0100); cn.p('metal',tubo([G(0,.20,0),G(c*ra*.48,H0-.36*.48**2.1-.05,s*ra*.48)],.0065),'#d9d9de',.0100)
    cn.p('madeira',tubo([G(0,-.44,0),G(0,.52,0)],.0185),'#e8c890',.0110); cn.p('ouro',Vol(tubo([G(0,.50,0),G(0,.60,0)],[.030,.006]),'#ffd24a').u(elip(G(0,.525,0),(.052,.018,.052)),.01),None,.0100); cn.p('plastico',Vol(tubo([G(0,-.46,0),G(0,-.30,0)],[.034,.027]),'#e4262c').r(lambda P:.005*np.cos(L(P)[:,1]*120)),None,.0100); cn.p('ouro',E.toro(G(0,.20,0),.024,.012),'#ffd24a',.0100); cn.faz()
@item
def melamela(m):
    """saco de goma do mela-mela estourando: pano amarrado, etiqueta costurada e nuvem de goma"""
    m.no='melamela'; cn=Cena(m,.0110); g=random.Random(4)
    s=Vol(lambda P:(np.sqrt((P[:,0]/.35)**2+((P[:,1]-.31)/.33)**2+(P[:,2]/.29)**2)-1)*.27,'#e6d3a6').u(torno([(0,.45),(.20,.50),(.125,.625),(.165,.68),(.245,.755),(.225,.765),(.10,.70),(0,.69)],(0,0,0),(1,.9)),.05).i(plano((0,-1,0),(0,.0,0)),.03).r(lambda P:.013*np.cos(np.arctan2(P[:,2],P[:,0])*13+P[:,1]*3)*passo(P[:,1],.36,.60)+.010*fbm(P*[1,.6,1],8,3)).t(lambda P,C:C*(.86+.22*((np.sin(P[:,0]*230)*np.sin(P[:,1]*230))>0))[:,None]).t(pinta('#ffffff',lambda P:passo(fbm(P,6,3)+.35*(P[:,1]-.4),.56,.70)*.8)); cn.p('tecido',s)
    cn.p('tecido_pop',Vol(E.toro((0,.618,0),.132,.024,1,(1,.9)),'#e4262c').r(lambda P:.006*np.sin(np.arctan2(P[:,2],P[:,0])*26+P[:,1]*190))); [cn.p('tecido_pop',fio([(.02,.615,-.135),(k*.10,.60,-.19),(k*.16,.50,-.235)],[.018,.017,.013],10),'#e4262c') for k in(-1,1)]
    et=lambda P:np.maximum(np.maximum(np.abs(P[:,0])-.165,np.abs(P[:,1]-.27)-.115),P[:,2]); cn.p('tecido_pop',Vol(inter(infla(lambda P:s(P),.012),et),'#1f64d6').t(lambda P,C:mistura(C,np.ones((len(P),3)),np.maximum(((np.abs(np.abs(P[:,0])-.146)<.005)|(np.abs(np.abs(P[:,1]-.27)-.096)<.005))&(np.sin((P[:,0]+P[:,1])*190)>-.2),(lambda x,y:((np.abs(np.abs(x)-.085)<.017)&(np.abs(y)<.066))|((np.abs(np.abs(x)*.95-.045-y*.72*1.0)<.020)&(np.abs(x)<.095)&(np.abs(y)<.066)))(P[:,0],P[:,1]-.27)).astype(float))))
    n=Vol(elip((0,.76,0),(.20,.10,.17)),'#ffffff')
    for x,y,z,r in((-.10,.83,-.03,.11),(.09,.85,.02,.12),(.0,.93,.01,.10),(.17,.94,-.02,.075),(-.17,.95,.03,.065),(.05,1.04,-.02,.07)): n.u(elip((x,y,z),(r,r*.88,r)),.035)
    n.r(lambda P:.022*fbm(P,13,3)).t(pinta('#cfd8e6',lambda P:passo(.5-fbm(P,10,3),.02,.16)*.6)); cn.p('massa',n)
    q=Vol(elip((.36,.03,-.16),(.23,.085,.20)),'#ffffff')
    for i in range(6): a=g.uniform(0,6.28); q.u(elip((.36+math.cos(a)*.2,.02,-.16+math.sin(a)*.17),(.07,.045,.07)),.03)
    cn.p('massa',q.r(lambda P:.014*fbm(P,16,3)).i(plano((0,-1,0),(0,-.01,0)),.004))
    for i in range(14): a=g.uniform(0,6.283); d=g.uniform(.36,.58); r=g.uniform(.022,.048); cn.p('massa',elip((math.cos(a)*d,r*.7+g.random()*.5*(i%2),math.sin(a)*d*.8),(r,r*.85,r)),'#ffffff')
    cn.faz()
@item
def balao(m):
    """balão de vida: látex com brilho, bico amarrado e barbante enrolado. Sai branco; o jogo pinta com a cor do piloto."""
    m.no='balao'; cn=Cena(m,.0110); q=np.linspace(0,1,22); w=np.interp(q,[0,.05,.16,.35,.52,.68,.84,.94,.985,1],[0,.075,.140,.200,.222,.214,.165,.095,.045,0]); w=np.convolve(np.r_[0,w,0],[.2,.6,.2],'valid'); w[0]=w[-1]=0; m.torno('brilho',[(a,b*.615) for a,b in zip(w,q)],(0,0,0),'#ffffff',30,duro=179); cn.p('brilho',Vol(tubo([(0,.010,0),(0,-.030,0)],[.014,.038]),'#e6e6ee').r(lambda P:.004*np.cos(np.arctan2(P[:,2],P[:,0])*9)),None,.0085); cn.faz()
    t=np.linspace(0,1,26); m.tubo('plastico',np.c_[np.sin(t*15)*.022*t,-.03-t*.47,np.cos(t*15)*.022*t],.006,'#f4f4f4',5)
if __name__=='__main__':
    import time
    for n,f in I.items():
        if ARG and n not in ARG: continue
        t=time.time(); E.LIM=1.1; m=M3.novo(); f(m); m.pivos={}; m.grava(os.path.join(M3.DEST,f'item_{n}.glb')); print(n,sum(len(np.concatenate(b[4]))//3 for b in m.b.values()),'triângulos',round(time.time()-t,1),'s',flush=True)
