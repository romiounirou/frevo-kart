"""Karts, pilotos, itens, vegetação e mobiliário urbano -> modelos/*.glb"""
import sys, os, math, random, time, numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from malha import *; from marcos import sombrinha, cruz, texto
DEST=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'modelos'); os.makedirs(DEST,exist_ok=True)
I3=np.eye(3); PELE=['#8d5a3a','#c68a5c','#5f3a26','#e0ac7e']
CO=['#e4262c','#ffd21a','#1f64d6','#1fa34a']
def loft(m,mat,S,col,n=20):
    """S: [(z,cx,cy,rx,ry,e)] seções superelípticas ao longo de z"""
    a=np.linspace(0,2*math.pi,n+1); G=[]
    g=lambda w,q:np.sign(w)*np.abs(w)**q
    S=[(S[0][0],S[0][1],S[0][2],1e-4,1e-4,1)]+S+[(S[-1][0],S[-1][1],S[-1][2],1e-4,1e-4,1)]
    for z,cx,cy,rx,ry,e in S: G.append(np.c_[cx+g(np.cos(a),e)*rx,cy+g(np.sin(a),e)*ry,np.full(n+1,z)])
    m.grade(mat,np.array(G),col)
def roda(m,nome,p,r,l,cor_):
    m.no=nome; m.pivos[nome]=p
    with m.com(rotZ(math.pi/2)):
        m.torno('borracha',[(r*.62,-l/2),(r*.9,-l/2),(r*.985,-l*.38),(r,-l*.2),(r,l*.2),(r*.985,l*.38),(r*.9,l/2),(r*.62,l/2)],(0,0,0),'#1b1b1d',22,duro=28)
        for s in(-1,1):
            m.torno('metal',[(r*.64,0),(r*.6,.02),(r*.52,-.03),(r*.2,-.01),(r*.16,.035),(0,.045)] if s>0 else [(0,-.045),(r*.16,-.035),(r*.2,.01),(r*.52,.03),(r*.6,-.02),(r*.64,0)],(0,s*l*.44,0),'#e8e8ec',22,duro=25)
            for i in range(5): a=i*2*math.pi/5; m.esfera('lataria',(math.cos(a)*r*.36,s*l*.45,math.sin(a)*r*.36),(r*.1,.03,r*.1),cor_,8,5)
        for i in range(22):
            a=i*2*math.pi/22; m.caixa('borracha',(math.cos(a)*r*.995,0,-math.sin(a)*r*.995),(.02,l*.7,.035),'#0f0f10',a)
# ---- volante: nó próprio, centro VC, eixo VN voltado para o piloto. No referencial local, +y aponta para o piloto e -z para cima ----
VC=np.array([0,.752,-.235]); VT=1.012; VM_=rotX(VT); VN=VM_@np.array([0,1.,0]); VR=.165; PULSO=np.array([.197,.062,.022])
def aro(a,k=1.0):
    """contorno do aro, com a base achatada dos volantes de corrida"""
    z=np.cos(a)*-VR*k; x=np.sin(a)*VR*k; lim=.80*VR*k; w=.022; z=np.where(z>lim-w,lim-w+w*np.tanh((z-lim+w)/w),z); return x,z
def coluna(m,c1,c2):
    v=lambda x,y,z:tuple(VC+VM_@np.array([x,y,z],float)); pre='#17171a'
    # coluna fixa ao chassi: tubo, mancal, luva e dois braços de apoio
    m.tubo('metal',[v(0,-.06,0),v(0,-.44,0)],.017,'#b9bec6',14); m.tubo('ferro',[v(0,-.20,0),v(0,-.29,0)],.032,'#24262b',16); m.tubo('lataria',[v(0,-.225,0),v(0,-.265,0)],.036,c2,16)
    for s in(-1,1): m.tubo('metal',[v(s*.03,-.245,0),(s*.17,.47,-.50)],.012,'#b9bec6',8); m.esfera('metal',v(s*.034,-.245,0),(.016,)*3,'#e6e8ec',8,6)
    m.no='volante'; m.pivos['volante']=tuple(VC)
    with m.com(VM_):
        a=np.linspace(0,2*math.pi,61); x,z=aro(a); m.tubo('couro',np.c_[x,0*a,z],.0195,pre,12,False)
        for q0,q1 in((.98,2.02),(4.26,5.30)): a=np.linspace(q0,q1,15); x,z=aro(a); m.tubo('tecido_pop',np.c_[x,0*a,z],[.0205]+[.0245]*13+[.0205],'#2a2b30',12)      # empunhadura camurça às 9 e às 3
        a=np.linspace(-.13,.13,6); x,z=aro(a); m.tubo('tecido_pop',np.c_[x,0*a,z],.0212,c2,12)      # marca do ponto central
        for i in range(56):      # costura
            q=i*2*math.pi/56; x,z=aro(np.array([q-.028,q+.028]),.905); m.tubo('tecido_pop',np.c_[x,[.0105,.0145],z],.0022,c2,4)
        P=shapely.Point(0,0).buffer(.050)
        for q in(math.pi/2,-math.pi/2,math.pi):
            d=np.array([math.sin(q),math.cos(q)]); n=np.array([d[1],-d[0]]); L=.150 if q!=math.pi else .125; P=P.union(Polygon([tuple(n*.030),tuple(d*L+n*.021),tuple(d*L-n*.021),tuple(-n*.030)]))
            for t in(.072,.096,.118): 
                if t<L-.02: P=P.difference(shapely.Point(*(d*t)).buffer(.0085))
        m.perfil('metal',P,(0,-.006,0),(1,0,0),(0,0,-1),(0,1,0),.010,'#5a5f69')
        m.torno('ferro',[(.020,-.075),(.030,-.07),(.030,-.045),(.022,-.04),(.022,-.02),(.047,-.012),(.047,-.004)],(0,0,0),'#2a2c31',20,duro=25)      # engate rápido
        m.torno('metal',[(.050,.004),(.050,.012),(.044,.018),(.036,.018),(.036,.012)],(0,0,0),'#c9ced6',26,duro=25)
        for i in range(6): q=i*math.pi/3+.3; m.esfera('metal',(math.cos(q)*.043,.018,math.sin(q)*.043),(.0045,.003,.0045),'#6b7078',7,5)
        for i in range(8):      # tampa central em gomos, como uma sombrinha de frevo
            q0,q1=i*math.pi/4,(i+1)*math.pi/4; qm=(q0+q1)/2; p=lambda r,q,y:(math.cos(q)*r,y,math.sin(q)*r); m.tris('lataria',np.array([[p(0,0,.026),p(.036,q1,.014),p(.037,qm,.014)],[p(0,0,.026),p(.037,qm,.014),p(.036,q0,.014)]]),CO[i%4])
        m.caixa('ferro',(0,-.002,-.082),(.096,.012,.030),'#101114')      # luzes de giro
        for i in range(7): m.esfera('farol' if i<3 else 'lanterna' if i>4 else 'brilho',((i-3)*.0125,.0115,-.082),(.0046,.003,.0046),('#39e06a','#39e06a','#39e06a','#ffd21a','#ffd21a','#ff3a2a','#ff3a2a')[i],7,5)
        for s in(-1,1):
            m.caixa('ferro',(s*.094,-.026,-.006),(.075,.004,.034),'#1d1f24'); m.caixa('lataria',(s*.118,-.026,-.006),(.030,.005,.036),c1)      # borboletas
            for z,c in((-.026,'#e4262c' if s<0 else '#1fa34a'),(.026,'#1f64d6' if s<0 else '#ffd21a')): m.torno('ferro',[(.0098,0),(.0098,.004)],(s*.062,.004,z),'#15161a',12); m.torno('plastico',[(.0075,.004),(.0075,.0085),(.005,.0105),(0,.0108)],(s*.062,.004,z),c,12)
    m.no='chassi'
def mao_vol(m,s,mat,c,tipo='luva'):
    """mão fechada no aro (vai no nó do volante, por isso nunca solta)"""
    m.no='mao_'+('e' if s<0 else 'd'); m.pivos[m.no]=tuple(VC); e=c; e2=cor(c,.88)
    with m.com(VM_):
        if tipo=='garra':
            m.esfera(mat,(s*(VR+.055),.040,.01),(.075,.060,.085),c,16,11); m.tubo(mat,[(s*(VR+.075),.045,-.05),(s*(VR+.055),.035,-.115),(s*(VR-.005),.030,-.130),(s*(VR-.035),.025,-.105)],[.042,.036,.022,.006],c,10); m.tubo(mat,[(s*(VR+.02),.052,-.035),(s*(VR-.012),.050,-.075),(s*(VR-.02),.038,-.10)],[.030,.020,.005],cor(c,1.12),9); return
        m.esfera(mat,(s*(VR+.026),.024,.004),(.030,.028,.046),e,14,10)      # palma
        for k in range(4):
            z=-.036+k*.0245; q=np.array([.35,-.35,-1.1,-1.9,-2.55]); rr=np.array([.036,.036,.035,.034,.033]); m.tubo(mat,np.c_[s*(VR+np.cos(q)*rr),np.sin(q)*rr,np.full(5,z)],[.0135,.0135,.013,.0125,.0105],e if k%2 else e2,8); m.esfera(mat,(s*(VR+.036),.014,z),(.0135,.0135,.0125),e,8,6)
        m.tubo(mat,[(s*(VR+.022),.036,.012),(s*(VR+.002),.041,-.022),(s*(VR-.012),.036,-.052)],[.015,.0145,.011],e,9)      # polegar sobre o aro
        if tipo=='luva': m.tubo('tecido_pop',[(s*(VR+.026),.042,.012),(s*PULSO[0],PULSO[1]+.004,PULSO[2])],[.029,.032],cor(c,.72),10)
        else: m.esfera(mat,(s*PULSO[0],PULSO[1]-.008,PULSO[2]-.004),(.026,.026,.026),e,10,8)
def bracos(m,mat,manga,mao,ra=(.075,.062,.044),omb=(.17,.34,0),comp=(.225,.245),mat_mao=None,tipo='luva',raios=None):
    """ombro->cotovelo ('braco_*') e cotovelo->pulso ('ante_*'): o jogo dobra os dois para a mão seguir o volante"""
    volta=m.no
    for s,l in((-1,'e'),(1,'d')):
        O=np.array([s*omb[0],omb[1]+.5,omb[2]+.2]); W=VC+VM_@(PULSO*[s,1,1]); D=W-O; d=np.linalg.norm(D); a,b=comp; d=min(d,(a+b)*.998); u=D/np.linalg.norm(D); x=(a*a-b*b+d*d)/(2*d); h=math.sqrt(max(a*a-x*x,0)); H=np.array([s*.8,-1,.15]); H=H-u*H.dot(u); H/=np.linalg.norm(H); E=O+u*x+H*h
        m.no='braco_'+l; m.pivos[m.no]=tuple(O); m.esfera(mat,(0,0,0),(ra[0]*1.04,)*3,manga,12,9); m.tubo(mat,[(0,0,0),(E-O)*.5,E-O],[ra[0],(ra[0]+ra[1])/2*1.03,ra[1]],manga,12,False)
        m.no='ante_'+l; m.pivos[m.no]=tuple(E); m.esfera(mat,(0,0,0),(ra[1]*1.02,)*3,manga,12,9); w=W-E; m.tubo(mat,[(0,0,0),w*.35,w*.8,w],[ra[1],ra[1]*1.02,ra[2]*1.08,ra[2]*.82],manga,12)
        if raios: raios(m,s,E,W)
        mao_vol(m,s,mat_mao or('pele' if mat!='pelo' else mat),mao,tipo)
    m.no=volta
def kart(m,c1,c2,c3='#f4f4f4'):
    m.no='chassi'
    loft(m,'lataria',[(-1.12,0,.30,.10,.05,.8),(-1.05,0,.30,.26,.10,.8),(-.8,0,.33,.33,.15,.75),(-.45,0,.36,.37,.18,.7),(-.1,0,.33,.42,.15,.6),(.45,0,.31,.44,.13,.6),(.85,0,.36,.40,.16,.7),(1.02,0,.38,.30,.12,.8)],c1,24)
    loft(m,'lataria',[(-1.0,0,.415,.08,.03,1),(-.8,0,.475,.1,.025,1),(-.45,0,.54,.11,.02,1)],c2,14)
    for s in(-1,1):
        loft(m,'lataria',[(-.42,s*.55,.27,.05,.05,.8),(-.32,s*.57,.28,.15,.11,.7),(.1,s*.58,.30,.19,.15,.65),(.45,s*.57,.31,.18,.15,.65),(.62,s*.55,.32,.08,.08,.8)],c2,18)
        m.tubo('metal',[(s*.52,.24,-.42),(s*.6,.26,-.6),(s*.62,.26,-.72)],.035,'#c9ccd2',8)
        m.tubo('metal',[(s*.27,.5,.78),(s*.3,.52,1.0),(s*.31,.6,1.18),(s*.32,.66,1.28)],[.07,.07,.075,.09],'#d6d9de',12); m.tubo('ferro',[(s*.32,.655,1.27),(s*.32,.665,1.285)],.07,'#111111',12)
        m.esfera('farol',(s*.17,.40,-1.0),(.075,.07,.06),'#fff6d8',12,8); m.esfera('lanterna',(s*.24,.40,1.0),(.08,.05,.05),'#ff2a1a',12,8)
        m.tubo('metal',[(s*.35,.3,-.72),(s*.66,.29,-.72)],.035,'#8b9098',8); m.tubo('metal',[(s*.35,.33,.72),(s*.62,.33,.72)],.045,'#8b9098',8)
    m.tubo('metal',[(-.62,.24,-1.0),(-.45,.23,-1.17),(0,.22,-1.24),(.45,.23,-1.17),(.62,.24,-1.0)],.045,'#d6d9de',10); m.tubo('metal',[(-.6,.32,1.12),(0,.3,1.2),(.6,.32,1.12)],.045,'#d6d9de',10)
    # banco, motor, volante, aerofólio
    m.esfera('couro',(0,.47,.18),(.31,.09,.28),'#26242a',18,10,.7); 
    with m.com(rotX(.22),(0,.73,.46)): m.esfera('couro',(0,0,0),(.30,.33,.09),'#26242a',18,12,.7); m.esfera('lataria',(0,.02,.05),(.315,.35,.08),c2,18,12,.7)
    m.caixa('metal',(0,.52,.82),(.36,.2,.3),'#7d828a'); 
    for i in range(5): m.caixa('ferro',(0,.63,.71+i*.055),(.4,.05,.02),'#2b2d31')
    m.torno('metal',[(.09,0),(.11,.03),(.11,.09),(.07,.13),(0,.14)],(0,.66,.83),'#d9b23c',14)
    coluna(m,c1,c2)
    for s in(-1,1): m.caixa('metal',(s*.26,.78,1.02),(.03,.34,.1),'#8b9098')
    m.esfera('lataria',(0,.96,1.05),(.52,.028,.15),c1,20,6,.6)
    for s in(-1,1): m.esfera('lataria',(s*.52,.97,1.05),(.025,.1,.18),c2,10,8,.6)
    # número
    m.perfil('tinta',shapely.Point(0,0).buffer(.13),(0,.555,-.62),(1,0,0),(0,.12,-.99),(0,.99,.12),.012,c3)
    for no,x,z,r,l in(('roda_fe',-.66,-.72,.25,.22),('roda_fd',.66,-.72,.25,.22),('roda_te',-.67,.72,.29,.30),('roda_td',.67,.72,.29,.30)): roda(m,no,(x,r,z),r,l,c2)
def olhos(m,x,y,z,r,esc=1,mat='plastico',iris='#1a1410'):
    for s in(-1,1): m.esfera(mat,(s*x,y,z),(r*.8,r*esc,r*.5),'#ffffff',12,8); m.esfera(mat,(s*x*.96,y-.005,z-r*.36),(r*.42,r*.52*esc,r*.24),iris,10,8); m.esfera('farol_off',(s*x*.96-.012,y+r*.22,z-r*.56),(r*.13,)*3,'#ffffff',6,5)
def corpo(m,roupa,mao,manga=None,gordo=1.0,mat='tecido_pop',br=True):
    """tronco sentado + braços ao volante (nó 'piloto', pivô no quadril)"""
    m.no='piloto'; m.pivos['piloto']=(0,.5,.2); manga=manga or roupa
    m.torno(mat,[(.17*gordo,0),(.215*gordo,.08),(.22*gordo,.2),(.2*gordo,.33),(.13,.42),(.07,.46)],(0,0,0),roupa,18,esc=(1,.82),duro=60)
    for s in(-1,1):
        m.tubo(mat,[(s*.11,.05,-.02),(s*.20,.085,-.32),(s*.15,-.03,-.62)],[.09,.080,.058],roupa,10); m.esfera('couro',(s*.14,-.05,-.68),(.06,.055,.11),'#ffffff',10,8)
    if br: bracos(m,mat,manga,mao)
def cab(m,y=.52): m.no='cabeca'; m.pivos['cabeca']=(0,.5+y,.18)
def boca(m,y,z,w,c='#5a1d18',sor=.35): a=np.linspace(-1,1,9); m.tubo('plastico',np.c_[a*w,y+(a*a)*w*sor*2-.0,z+a*a*w*.45],.014,c,6)
def rosto(m,pele,r=.25,ol=.07):
    m.esfera('pele',(0,.18,0),(r,r*1.06,r*.96),pele,22,16); olhos(m,.09,.2,-r*.88,ol); m.esfera('pele',(0,.13,-r*.99),(.035,.03,.035),cor(pele,.93),10,8); boca(m,.055,-r*.9,.08)
    for s in(-1,1): m.esfera('pele',(s*r*.98,.17,0),(.03,.055,.045),pele,8,6); m.tubo('pelo',[(s*.045,.3,-r*.86),(s*.09,.315,-r*.84),(s*.135,.295,-r*.76)],.013,'#1c1210',6)
def passista(m):
    corpo(m,'#ffd21a',PELE[1],'#e4262c'); 
    for i in range(12): a=i*math.pi/6; m.tubo('tecido_pop',[(math.cos(a)*.17,.39,math.sin(a)*.14),(math.cos(a)*.25,.36,math.sin(a)*.21)],[.05,.035],CO[i%4],8)
    cab(m); rosto(m,PELE[1]); m.esfera('pelo',(0,.24,.045),(.268,.235,.24),'#241512',18,12)
    for i in range(9): a=-math.pi*.95+i*math.pi*.9/8; m.esfera('pelo',(math.cos(a)*.2,.36,-math.sin(a)*.05-.12+.1),(.09,.08,.09),'#241512',10,8)
    with m.com(rotZ(-.18)@rotX(-.1)*.62,(.03,.50,.02)): sombrinha(m,.42,False)
def caboclo(m):
    corpo(m,'#1f64d6',PELE[0],'#e4262c')
    for k in range(4):
        for i in range(16): a=i*math.pi/8+k*.2; r=.17+k*.055; m.esfera('brilho',(math.cos(a)*r,.41-k*.055,math.sin(a)*r*.85),(.034,.02,.034),CO[(i+k)%4],7,5)
    cab(m); rosto(m,PELE[0]); rr=random.Random(2)
    m.caixa('vidro_escuro',(0,.205,-.235),(.36,.085,.05),'#0c0c10'); m.tubo('tecido_pop',[(.05,.06,-.23),(.13,.05,-.33)],.012,'#1fa34a',6); m.esfera('tecido_pop',(.14,.055,-.34),(.045,.045,.03),'#ffffff',8,6)
    for i in range(230):     # cabeleira de fitas de papel celofane
        a=rr.uniform(0,6.283); e=rr.uniform(-.12,1.35); d=np.array([math.cos(a)*math.cos(e),math.sin(e),math.sin(a)*math.cos(e)]); 
        if d[2]<-.45 and d[1]<.62: continue
        L=rr.uniform(.23,.31); p=np.array([0,.2,.02]); c=CO[rr.randrange(4)] if i%6 else '#f26a1b'; m.tubo('brilho',[p+d*.22,p+d*(.22+L*.6)+[0,.01,0],p+d*(.22+L)-[0,.09,0]],[.024,.03,.012],c,4)
def boneco(m):
    corpo(m,'#137a43',PELE[3],'#137a43'); m.caixa('tecido_pop',(0,.27,-.165),(.12,.24,.03),'#ffffff'); 
    for s in(-1,1): m.esfera('tecido_pop',(s*.05,.4,-.17),(.05,.035,.02),'#e4262c',8,6)
    cab(m); P='#e9b48c'; m.esfera('ceramica',(0,.23,0),(.31,.33,.28),P,24,18,.85); olhos(m,.115,.28,-.25,.085); m.esfera('ceramica',(0,.18,-.29),(.06,.075,.07),cor(P,.95),12,9)
    for s in(-1,1): m.tubo('pelo',[(0,.095,-.29),(s*.08,.1,-.3),(s*.16,.135,-.26)],[.028,.032,.008],'#17100e',8); m.tubo('pelo',[(s*.05,.4,-.255),(s*.12,.42,-.24),(s*.19,.385,-.2)],.018,'#17100e',7); m.esfera('ceramica',(s*.31,.22,.0),(.04,.08,.06),P,8,6); m.esfera('ceramica',(s*.2,.15,-.2),(.055,.045,.03),'#e88a7a',8,6)
    boca(m,.035,-.262,.1,'#8a1f1c'); m.caixa('brilho',(.03,.045,-.275),(.03,.03,.015),'#ffd21a')
    m.torno('tecido_pop',[(.42,0),(.43,.025),(.265,.04),(.25,.06),(.235,.34),(.27,.42),(0,.43)],(0,.45,0),'#137a43',26); m.torno('brilho',[(.258,0),(.256,.06)],(0,.51,0),'#ffd21a',26)
def tufos(m,c,r,col,n,sem,L=.07,frente=False):
    rr=random.Random(sem)
    for i in range(n):
        u=rr.uniform(-1,1); a=rr.uniform(0,6.283); s=math.sqrt(1-u*u); d=np.array([s*math.cos(a),u,s*math.sin(a)])
        if not frente and d[2]<-.55: continue
        p=np.asarray(c)+d*np.asarray(r); m.tubo('pelo',[p-d*.02,p+d*L*.6+[0,-.012,0],p+d*L+[0,-.04,0]],[.034,.024,.004],cor(col,rr.uniform(.78,1.18)),4,False)
def ursa(m):
    c='#7a4a26'; corpo(m,c,c,mat='pelo',gordo=1.15); tufos(m,(0,.22,0),(.23,.2,.19),c,90,1); cab(m); m.esfera('pelo',(0,.2,0),(.28,.27,.26),c,20,14); tufos(m,(0,.2,0),(.27,.26,.25),c,170,2)
    m.esfera('pelo',(0,.12,-.24),(.13,.1,.12),'#d9b083',14,10); m.esfera('plastico',(0,.17,-.35),(.05,.035,.03),'#15100d',10,8); olhos(m,.11,.25,-.235,.06); boca(m,.055,-.335,.06)
    for s in(-1,1): m.esfera('pelo',(s*.2,.43,0),(.085,.09,.05),c,12,9); m.esfera('pelo',(s*.2,.43,-.03),(.05,.055,.035),'#d9b083',10,8)
    m.torno('tecido_pop',[(.23,0),(.25,.04),(.2,.09)],(0,-.04,0),'#e4262c',18)
def galinho(m):
    corpo(m,'#1f64d6','#ffb01f','#e4262c',1.1)
    for s in(-1,1):
        for i in range(4): m.tubo('tecido_pop',[(s*.2,.34-i*.05,.02),(s*.36,.24-i*.05,.14),(s*.42,.12-i*.04,.28)],[.06,.06,.015],CO[i],8)
    for i in range(7): a=(i-3)*.28; m.tubo('tecido_pop',[(0,.1,.16),(math.sin(a)*.25,.42,.36),(math.sin(a)*.5,.62,.46),(math.sin(a)*.62,.52,.62)],[.05,.075,.07,.01],CO[i%4],8)
    cab(m); 
    for k in range(4): m.torno('tecido_pop',[(.24-k*.02,0),(.26-k*.02,.03),(.19,.12)],(0,-.1+k*.07,0),CO[k],20,duro=60)
    m.esfera('tecido_pop',(0,.25,0),(.225,.24,.22),'#fff6e2',20,14); olhos(m,.1,.3,-.18,.075)
    with m.com(rotX(-math.pi/2),(0,.22,-.18)): m.torno('plastico',[(.085,0),(.07,.08),(.035,.16),(0,.21)],(0,0,0),'#ffb01f',14,duro=60)
    for i in range(5): m.esfera('plastico',(0,.49+math.sin(i*.9)*.05,-.12+i*.075),(.035,.1,.055),'#e4262c',10,8)
    for s in(-1,1): m.esfera('plastico',(s*.05,.08,-.21),(.035,.08,.03),'#e4262c',9,7)
def tubarao(m):
    c='#5c7f9c'; corpo(m,'#f26a1b',c,c); cab(m)
    def f(P): Q=P.copy(); k=np.clip(-P[...,2]/.42,-1,1); Q[...,0]*=1-.45*np.clip(k,0,1)**1.5; Q[...,1]=Q[...,1]*(1-.35*np.clip(k,0,1))+.05*np.clip(k,0,1); return Q
    n,mm=28,20; u=np.linspace(-math.pi,math.pi,n+1); v=np.linspace(-math.pi/2,math.pi/2,mm+1); U,V=np.meshgrid(u,v); P=f(np.stack([np.cos(V)*np.cos(U)*.27,np.sin(V)*.26,-np.cos(V)*np.sin(U)*.42],-1)); K=np.where((P[...,1]<-.04)[...,None],cor('#eef3f5'),cor(c)); m.grade('plastico',P+[0,.22,-.02],K,np.stack([U,V],-1))
    m.caixa('vidro_escuro',(0,.3,-.21),(.4,.09,.1),'#0c0c10')
    for i in range(9): a=(i-4)/4; m.tris('plastico',np.array([[(a*.13-.018,.125,-.33+a*a*.13),(a*.13,.075,-.34+a*a*.13),(a*.13+.018,.125,-.33+a*a*.13)]]),'#ffffff'); m.tris('plastico',np.array([[(a*.13+.018,.125,-.33+a*a*.13),(a*.13,.075,-.34+a*a*.13),(a*.13-.018,.125,-.33+a*a*.13)]]),'#ffffff')
    a=np.linspace(-1,1,11); m.tubo('plastico',np.c_[a*.15,.13+0*a,-.325+a*a*.14],.012,'#7a1c1c',6)
    m.perfil('plastico',Polygon([(-.16,0),(.14,0),(.2,.12),(.24,.3),(.06,.2)]),(-.02,.42,0),(0,0,1),(0,1,0),(1,0,0),.04,c)
def caranguejo(m):
    c='#d8472a'; m.no='piloto'; m.pivos['piloto']=(0,.5,.2); m.esfera('plastico',(0,.24,0),(.36,.23,.26),c,24,14,.9); m.esfera('plastico',(0,.17,-.02),(.32,.16,.25),'#f7c79a',20,12,.9)
    for s in(-1,1):
        for i in range(3): m.tubo('plastico',[(s*.28,.16,.02+i*.08),(s*.46,.24-i*.02,.06+i*.11),(s*.54,.02,.1+i*.14)],[.045,.04,.012],c,8)
    bracos(m,'plastico',c,c,(.058,.055,.046),(.28,.27,-.10),(.20,.20),'plastico','garra'); m.no='cabeca'; m.pivos['cabeca']=(0,.92,.12)
    for s in(-1,1): m.tubo('plastico',[(s*.1,-.02,-.05),(s*.12,.16,-.08)],.026,c,8); m.esfera('plastico',(s*.12,.24,-.09),(.1,.11,.09),'#ffffff',14,10); m.esfera('plastico',(s*.115,.24,-.155),(.05,.06,.035),'#14100e',10,8); m.esfera('farol_off',(s*.115-.015,.27,-.185),(.014,)*3,'#ffffff',6,5)
    boca(m,-.12,-.36,.1); m.torno('tecido_pop',[(.16,0),(.17,.01),(.1,.02),(.095,.14),(0,.15)],(0,.0,.08),'#f3dfae',18); m.torno('tecido_pop',[(.1,0),(.1,.035)],(0,.02,.08),'#e4262c',18)
def papangu(m):
    corpo(m,'#8e2fc4','#ffffff','#f26a1b',1.2)
    for i in range(26): a=i*2.399; m.esfera('brilho',(math.cos(a)*.24,.05+i*.012,math.sin(a)*.2),(.035,.035,.02),CO[i%4],7,5)
    m.torno('tecido_pop',[(.34,-.06),(.3,.05),(.12,.12)],(0,.36,0),'#ffd21a',20,duro=60)
    cab(m); m.esfera('tecido_pop',(0,.18,.04),(.28,.3,.26),'#17b6c4',20,14); m.esfera('ceramica',(0,.19,-.06),(.24,.27,.2),'#fff3dd',22,16)
    for s in(-1,1):
        m.esfera('ceramica',(s*.1,.25,-.225),(.075,.055,.03),'#1f64d6',12,8); m.esfera('ceramica',(s*.1,.25,-.245),(.035,.03,.02),'#101010',8,6); m.esfera('ceramica',(s*.14,.12,-.2),(.05,.05,.03),'#ff5fa2',10,8)
        m.tubo('tecido_pop',[(s*.12,.42,.02),(s*.3,.56,.04),(s*.42,.42,.06)],[.1,.075,.02],CO[0 if s<0 else 3],10); m.esfera('brilho',(s*.43,.39,.06),(.04,)*3,'#ffd21a',8,6)
    with m.com(rotX(-1.35),(0,.17,-.24)): m.torno('ceramica',[(.045,0),(.04,.1),(.02,.2),(0,.23)],(0,0,0),'#e4262c',10,duro=60)
    a=np.linspace(-1,1,9); m.tubo('ceramica',np.c_[a*.11,.055+a*a*.05,-.235+a*a*.05],.022,'#e4262c',7)
def le_glb(f):
    """lê a malha e as três texturas (cor, orm, normal) de um .glb simples"""
    import io; from PIL import Image
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; J=json.loads(b[20:20+n]); B=b[28+n:]
    def ac(i): a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; return np.frombuffer(B,{5126:'f4',5123:'u2',5125:'u4'}[a['componentType']],a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
    p=J['meshes'][0]['primitives'][0]; a=p['attributes']; im=[]
    for q in J['images']: v=J['bufferViews'][q['bufferView']]; im.append(Image.open(io.BytesIO(B[v['byteOffset']:v['byteOffset']+v['byteLength']])).convert('RGB'))
    return ac(a['POSITION']).astype(float),ac(a['NORMAL']).astype(float),ac(a['TEXCOORD_0']).astype(float),ac(p['indices']).reshape(-1,3).astype(int),im
def calibra(q):
    """mesma luz dos outros pilotos: a textura original veio clara e lavada. Só a cor muda; a forma é a do autor."""
    a=np.asarray(q.convert('RGB')).astype(float)/255; y=(a*[.30,.59,.11]).sum(2,keepdims=True); a=np.clip(y+(a-y)*1.32,0,1); a=a**1.42*.93
    from PIL import Image
    return Image.fromarray((a*255).round().astype('uint8'))
def quackbo(m):
    """o Quackbo original do autor do jogo (tools/fontes/quackbo.glb): cabeça, faixa, cartucheira e corpo são do modelo dele; aqui só os braços viram para o volante"""
    P,N,U,I,im=le_glb(os.path.join(os.path.dirname(os.path.abspath(__file__)),'fontes','quackbo.glb')); os.makedirs(f'{DEST}/../texturas',exist_ok=True)
    for q,n in zip(im,('cor','orm','nor')): (calibra(q) if n=='cor' else q).save(f'{DEST}/../texturas/quackbo_{n}.png')
    al=np.asarray(im[0]).astype(float)/255; w=al.shape[0]-1; C=al[(U[:,1]%1*w).astype(int),(U[:,0]%1*w).astype(int)]; K=.60; am='#e49d08'; la='#db4802'; sat=C.max(1)-C.min(1)
    # ---- faixa: as pontas voam para trás com o vento
    fx=(C[:,0]>.35)&(C[:,1]<C[:,0]*.42)&(P[:,1]>1.02)&((P[:,0]>.47)|(P[:,0]<-.47)|(P[:,1]<1.30)&(np.abs(P[:,0])>.40)); no=np.array([.40,1.45,.10]); P=P.copy(); N=N.copy()
    if fx.any():
        sg=np.sign(np.median(P[fx,0])); no[0]*=sg; d=P[fx]-no; t=np.clip(np.hypot(d[:,0],d[:,2])/.22,0,1)*1.12*sg; c,s_=np.cos(t),np.sin(t); r=lambda v:np.c_[v[:,0]*c+v[:,2]*s_,v[:,1],-v[:,0]*s_+v[:,2]*c]; P[fx]=no+r(d); N[fx]=r(N[fx])
    T=P[I]; ct=T.mean(1); cab_=(ct[:,1]>1.14)&(ct[:,2]>-.32)|fx[I].any(1)
    # ---- braços do modelo saem: tudo que é pena à frente do elipsoide do peito
    y=ct[:,1]; a=np.interp(y,[.55,.68,.80,.91,1.02,1.14],[.50,.485,.47,.43,.39,.31]); zf=np.interp(y,[.55,.68,.80,.91,1.02,1.14],[.52,.485,.455,.43,.385,.33]); fora=(ct[:,0]/a)**2+(np.maximum(ct[:,2],0)/zf)**2; esc=C[I].mean(1).max(1)<.36
    br=(y>.60)&(y<1.12)&(ct[:,2]>-.10)&(fora>1.10)&~(esc&(fora<1.45)); pes=y<.36
    def poe(sel,o,ach=False):
        q=I[sel]; u,iv=np.unique(q,return_inverse=True); p=P[u].copy()
        if ach: k=p[:,2]<-.12; p[k,2]=-.12+(p[k,2]+.12)*.42
        p=p*[-K,K,-K]+o; m.add('quackbo',p,N[u]*[-1,1,-1],U[u],(1,1,1),iv.reshape(-1,3))
    m.no='piloto'; m.pivos['piloto']=(0,.5,.2); oy=.52-1.14*K-.005; poe(~cab_&~br&~pes,np.array([0,oy,0]),True)
    m.esfera('pele',(0,oy+.80*K,-.10*K),(.450*K,.40*K,.36*K),am,26,18); m.esfera('pele',(0,oy+.58*K,-.02),(.45*K,.24*K,.42*K),am,22,12)
    for s in(-1,1):
        m.esfera('pele',(s*.235,.33,-.02),(.095,.105,.10),am,16,12); m.esfera('pele',(s*.10,.30,-.205),(.105,.075,.055),am,14,10)
        m.tubo('pele',[(s*.13,.04,-.10),(s*.20,.085,-.32),(s*.155,-.02,-.60)],[.085,.062,.040],[am,la,la][0],12); m.tubo('pele',[(s*.195,.075,-.36),(s*.155,-.02,-.62)],[.056,.046],la,12)
        for d in(-1,0,1): m.tubo('pele',[(s*.15,-.07,-.62),(s*.15+d*.045,-.05,-.72)],[.040,.020],la,8)
        m.tris('pele',np.array([[(s*.15,-.05,-.62),(s*.15-.05,-.045,-.715),(s*.15+.05,-.045,-.715)],[(s*.15,-.05,-.62),(s*.15+.05,-.045,-.715),(s*.15-.05,-.045,-.715)]]),cor(la,.9))
    # cartucheira cruzada, no lugar da que os braços do modelo cobriam
    EL=[((0,oy+.80*K,-.10*K),(.450*K,.40*K,.36*K)),((0,oy+.58*K,-.02),(.45*K,.24*K,.42*K))]+[((k*.235,.33,-.02),(.095,.105,.10)) for k in(-1,1)]+[((k*.10,.30,-.205),(.105,.075,.055)) for k in(-1,1)]
    def pele_(q):      # leva o ponto para a superfície do peito, na horizontal
        d=np.array([q[0],0,q[2]]); d/=np.linalg.norm(d); r=.1
        for c_,e_ in EL:
            e_=np.array(e_); o_=(np.array([0,q[1],0])-np.array(c_))/e_; v=d/e_; A_=v@v; B_=2*o_@v; D_=B_*B_-4*A_*(o_@o_-1)
            if D_>0: r=max(r,(-B_+math.sqrt(D_))/(2*A_))
        return np.array([0,q[1],0])+d*(r+.004)
    for s in(-1,1):
        L_=np.array([pele_(p0+(p1-p0)*t) for p0,p1 in zip(*(lambda Q:(Q[:-1],Q[1:]))(np.array([[s*.16,.41,-.06],[s*.12,.35,-.215],[0,.255,-.272],[-s*.13,.165,-.24],[-s*.24,.10,-.14]]))) for t in(0,.33,.66)]); m.tubo('couro',L_,.019,'#33261a',8); g=np.r_[0,np.cumsum(np.linalg.norm(np.diff(L_,axis=0),axis=1))]
        for t in np.linspace(.03,g[-1]-.02,20):
            q=np.array([np.interp(t,g,L_[:,k]) for k in range(3)]); t2=np.array([np.interp(t+.01,g,L_[:,k]) for k in range(3)])-q; t2/=np.linalg.norm(t2); nn_=np.array([q[0]*.6,0,-1. if q[2]<-.05 else -.2]); nn_/=np.linalg.norm(nn_); la_=np.cross(t2,nn_); la_/=np.linalg.norm(la_); q=q+nn_*.019
            m.tubo('metal',[q-la_*.030,q+la_*.012],.0082,'#d8a13a',7); m.tubo('metal',[q+la_*.012,q+la_*.026,q+la_*.034],[.0078,.006,.001],'#b4552a',7)
    def musc(m,s,E,W): w=W-E; m.esfera('pele',w*.34+[0,.006,0],(.072,.070,.082),am,14,10); m.tubo('couro',[w*.74,w*.93],.052,'#3a2a1c',12); m.tubo('metal',[w*.81,w*.85],.054,'#b9bec6',12)
    bracos(m,'pele',am,am,(.094,.078,.050),(.235,.34,0),(.225,.245),'pele','mao',musc)
    cab(m); poe(cab_,np.array([0,-1.14*K+.01,.02]))
def sahur(m):
    """boneco de tora de madeira com taco"""
    w='#c98a52'; e_='#9a6234'
    m.no='piloto'; m.pivos['piloto']=(0,.5,.2); m.torno('madeira',[(.15,-.02),(.185,.03),(.19,.25),(.192,.50)],(0,0,0),w,26)
    for s in(-1,1):
        m.tubo('madeira',[(s*.09,.03,-.05),(s*.15,.14,-.34),(s*.14,-.02,-.62)],[.045,.042,.038],w,9); m.esfera('madeira',(s*.15,.14,-.33),(.052,)*3,e_,9,7); m.esfera('madeira',(s*.14,-.05,-.68),(.055,.045,.11),e_,10,7)
    bracos(m,'madeira',w,e_,(.040,.038,.030),(.185,.36,0),(.225,.245),'madeira','mao')
    # taco apoiado no ombro
    m.tubo('madeira',[(.30,.12,-.02),(.335,.42,.06),(.37,.74,.14),(.40,1.02,.21),(.41,1.10,.23)],[.030,.034,.055,.078,.055],'#e0b27a',14); m.esfera('madeira',(.298,.10,-.025),(.045,.028,.045),'#8a5a30',10,7)
    for i in range(5): m.tubo('couro',[(.302+i*.004,.14+i*.034,-.012+i*.009),(.304+i*.004,.158+i*.034,-.007+i*.009)],.034,'#2b2320',10)
    m.no='cabeca'; m.pivos['cabeca']=(0,1.0,.2)
    m.torno('madeira',[(.192,0),(.194,.22),(.19,.42),(.178,.47),(.15,.50)],(0,0,0),w,26); m.torno('madeira',[(.15,.0),(0,.004)],(0,.50,0),'#e8c08c',26)
    for r_ in(.045,.085,.122): a=np.linspace(0,2*math.pi,25); m.tubo('madeira',np.c_[np.cos(a)*r_,.503+0*a,np.sin(a)*r_],.004,'#a9713e',5,False)
    olhos(m,.082,.285,-.155,.088,1.12)
    for s in(-1,1): m.tubo('madeira',[(s*.03,.405,-.19),(s*.09,.43,-.178),(s*.15,.405,-.125)],[.012,.017,.009],'#5e3a1c',7)
    m.esfera('madeira',(0,.195,-.205),(.034,.075,.05),cor(w,.93),12,9)
    a=np.linspace(-1,1,13); m.tubo('plastico',np.c_[a*.105,.085+a*a*.045,-.198+a*a*.04],.017,'#5a2a14',8); m.tubo('plastico',np.c_[a*.082,.092+a*a*.036,-.207+a*a*.032],.009,'#fff4e0',6)
PIL=dict(quackbo=(quackbo,'#4d5b34','#d3202a'),sahur=(sahur,'#8a5428','#f0c02c'),passista=(passista,'#e4262c','#ffd21a'),caboclo=(caboclo,'#1f64d6','#e4262c'),boneco=(boneco,'#137a43','#ffd21a'),ursa=(ursa,'#6b3d1e','#f2a33a'),galo=(galinho,'#ffc713','#1f64d6'),tubarao=(tubarao,'#2e5f86','#f26a1b'),caranguejo=(caranguejo,'#d8472a','#2a8f6d'),papangu=(papangu,'#8e2fc4','#17b6c4'))
def novo(): m=Malha(); m.pivos={}; return m
R=[]; SV='so=vida' in sys.argv      # só a vida das ruas
def fim(m,n): R.append((n,m.grava(f'{DEST}/{n}.glb')))
import pilotos      # os nove pilotos esculpidos; o Quackbo continua com o modelo original
pilotos.H.update(VC=VC,VM_=VM_,PULSO=PULSO,VR=VR,sombrinha=sombrinha); SO=[a for a in sys.argv[1:] if a in PIL]; pilotos.DET=1.5 if '--rascunho' in sys.argv else 1.0
for n,(fn,c1,c2) in PIL.items():
    if SV or SO and n not in SO: continue
    m=novo(); kart(m,c1,c2); t0=time.time(); pilotos.PIL.get(n,fn)(m); fim(m,f'kart_{n}'); print(n,sum(len(np.concatenate(b[4]))//3 for b in m.b.values()),'triângulos',round(time.time()-t0,1),'s',flush=True)
if SO: sys.exit()
# ---- itens ----
def item(n):
    def d(f):
        if SV: return f
        m=novo(); m.no=n; f(m); fim(m,'item_'+n); return f
    return d
@item('caixa')
def _(m):
    s=.52; m.esfera('caixa_item',(0,0,0),(s,s,s),'#ffd21a',28,20,.28)
    for a in(0,math.pi/2):
        with m.com(rotY(a)): m.caixa('tecido_pop',(0,0,0),(.2,s*2.03,s*2.03),'#e4262c')
    with m.com(np.eye(3)*1.0,(0,.62,0)): sombrinha(m,.5)
@item('bolo')
def _(m):
    with m.com(rotX(math.pi/2),(0,.42,0)):
        m.torno('massa',[(0,-.42),(.40,-.42),(.42,-.38),(.42,.38),(.40,.42),(0,.42)],(0,0,0),'#e8b765',30)
        for s in(-1,1):
            t=np.linspace(.6,7*2*math.pi,150); r=.40*t/t[-1]; m.tubo('massa',np.c_[np.cos(t)*r,np.full(150,s*.42),np.sin(t)*r],.013,'#a3301f',5)
        m.torno('brilho',[(.425,-.1),(.43,0),(.425,.1)],(0,0,0),'#f7e3bd',30)
@item('coco')
def _(m):
    m.esfera('plastico',(0,.38,0),(.36,.4,.36),'#4f9a35',22,16,f=lambda P:P*(1+.05*np.cos(3*np.arctan2(P[...,2:],P[...,:1])))); m.torno('plastico',[(.17,0),(.18,.05),(.1,.07),(.1,.03),(0,.03)],(0,.72,0),'#f3ead0',16); m.tubo('plastico',[(.03,.72,0),(.1,1.05,0),(.24,1.12,0)],.025,'#e4262c',8)
@item('caranguejo')
def _(m):
    c='#d8472a'; m.esfera('plastico',(0,.34,0),(.44,.24,.34),c,24,14)
    for s in(-1,1):
        for i in range(3): m.tubo('plastico',[(s*.34,.3,-.1+i*.14),(s*.58,.44,-.12+i*.2),(s*.7,.04,-.14+i*.24)],[.055,.05,.015],c,8)
        m.tubo('plastico',[(s*.3,.36,-.2),(s*.5,.46,-.4),(s*.34,.44,-.58)],[.075,.07,.06],c,10); m.esfera('plastico',(s*.3,.5,-.68),(.13,.12,.18),c,14,10); m.tubo('plastico',[(s*.12,.5,-.24),(s*.13,.68,-.28)],.03,c,8); m.esfera('plastico',(s*.13,.75,-.29),(.09,.1,.08),'#ffffff',12,9); m.esfera('plastico',(s*.13,.75,-.35),(.045,.055,.03),'#111111',8,6)
@item('tubarao')
def _(m):
    c='#44708f'; f=lambda P:np.stack([P[...,0]*(1-.55*np.clip(np.abs(P[...,2])/1.5,0,1)**2),P[...,1]*(1-.45*np.clip(np.abs(P[...,2])/1.5,0,1)**2)+.10*(P[...,2]/1.5)**2,P[...,2]],-1)
    n,mm=28,22; U,V=np.meshgrid(np.linspace(-math.pi,math.pi,n+1),np.linspace(-math.pi/2,math.pi/2,mm+1)); P=f(np.stack([np.cos(V)*np.cos(U)*.5,np.sin(V)*.48,-np.cos(V)*np.sin(U)*1.5],-1)); K=np.where((P[...,1]<-.08)[...,None],cor('#eef3f5'),cor(c)); m.grade('plastico',P+[0,.62,0],K,np.stack([U,V],-1))
    m.perfil('plastico',Polygon([(-.35,0),(.35,0),(.5,.3),(.55,.72),(.12,.45)]),(-.04,1.0,0),(0,0,1),(0,1,0),(1,0,0),.08,c); m.perfil('plastico',Polygon([(0,0),(.55,.7),(.38,.05),(.5,-.5)]),(-.04,.72,1.3),(0,0,1),(0,1,0),(1,0,0),.08,c)
    for s in(-1,1): m.perfil('plastico',Polygon([(0,-.25),(0,.2),(.7,.5),(.45,.1)]),(s*.4,.45,0),(s,-.25,0),(0,0,1),(0,1,0),.05,c); m.esfera('plastico',(s*.3,.78,-.92),(.07,.09,.09),'#ffffff',10,8); m.esfera('plastico',(s*.34,.79,-.95),(.035,.05,.05),'#111111',8,6)
    for i in range(11):
        a=(i-5)/5; t=[(a*.24-.03,.5,-1.2+a*a*.2),(a*.24,.38,-1.2+a*a*.2),(a*.24+.03,.5,-1.2+a*a*.2)]; m.tris('plastico',np.array([t,t[::-1]]),'#ffffff')
@item('caldo')
def _(m):
    m.torno('vidro_simples',[(0,0),(.24,0),(.33,.8),(.31,.8)],(0,0,0),'#dff3e0',22); m.torno('plastico',[(0,.03),(.225,.03),(.3,.66),(0,.67)],(0,0,0),'#b9cf4a',22); m.torno('plastico',[(0,.66),(.29,.66),(.24,.73),(0,.74)],(0,0,0),'#eef5cf',22)
    m.tubo('plastico',[(.05,.2,0),(.16,1.05,0),(.34,1.12,0)],.03,'#e4262c',8); m.torno('plastico',[(.16,-.03),(.17,0),(.16,.03),(0,.03)],(-.27,.8,0),'#ffe14a',14)
@item('sombrinha')
def _(m): 
    with m.com(rotZ(.2),(0,.45,0)): sombrinha(m,.72)
@item('galo')
def _(m):
    with m.com(I3*1.25,(0,.0,0)):
        m.pivos={}; m.esfera('tecido_pop',(0,.36,.05),(.24,.25,.3),'#ffc713',20,14)
        for k in range(4): m.torno('tecido_pop',[(.2-k*.025,0),(.21-k*.025,.03),(.15-k*.02,.1)],(0,.46+k*.06,-.1),CO[k],18,duro=60)
        m.esfera('tecido_pop',(0,.76,-.12),(.13,.14,.14),'#fff6e2',16,12); olhos(m,.07,.79,-.22,.045)
        with m.com(rotX(-math.pi/2),(0,.74,-.24)): m.torno('plastico',[(.05,0),(.03,.08),(0,.12)],(0,0,0),'#ffb01f',10,duro=60)
        for i in range(4): m.esfera('plastico',(0,.92+math.sin(i)*.03,-.18+i*.06),(.025,.065,.04),'#e4262c',8,6)
        for i in range(9): a=(i-4)*.26; m.tubo('tecido_pop',[(0,.4,.28),(math.sin(a)*.25,.75,.46),(math.sin(a)*.48,.92,.56),(math.sin(a)*.58,.82,.7)],[.05,.075,.07,.01],CO[i%4],8)
        for s in(-1,1): m.tubo('plastico',[(s*.1,.18,.05),(s*.1,0,.03)],.028,'#ffb01f',6)
@item('toro')
def _(m):
    for x,y,z,r in((-.3,.6,0,.27),(0,.7,.05,.36),(.32,.6,0,.26),(.05,.52,-.15,.28)): m.esfera('plastico',(x,y,z),(r,r*.75,r*.8),'#6d7f95',18,12)
    for i in range(7): m.esfera('plastico',((i-3)*.14,.12+.1*(i%3),(.1 if i%2 else -.06)),(.035,.07,.035),'#5cc3f2',8,7)
    m.perfil('brilho',Polygon([(0,.42),(-.16,.1),(-.02,.12),(-.1,-.2),(.16,.2),(.03,.19),(.12,.42)]),(0,.1,-.12),(1,0,0),(0,1,0),(0,0,1),.06,'#ffd21a')
@item('moeda')
def _(m):
    with m.com(rotX(math.pi/2),(0,.5,0)): m.torno('ouro',[(0,-.03),(.24,-.03),(.26,-.05),(.33,-.05),(.34,0),(.33,.05),(.26,.05),(.24,.03),(0,.03)],(0,0,0),'#ffce3a',26,duro=25)
    for s in(-1,1):
        with m.com(rotY(0 if s>0 else math.pi)): 
            import shapely as sh
            st=Polygon([(math.sin(i*math.pi/5)*(.17 if i%2==0 else .075),.5+math.cos(i*math.pi/5)*(.17 if i%2==0 else .075)) for i in range(10)]); m.perfil('ouro',st,(0,0,.03),(1,0,0),(0,1,0),(0,0,1),.02,'#ffe58a')
@item('clarim')
def _(m):      # clarim de orquestra de frevo
    c='#f2b932'; a=np.linspace(0,2*math.pi,25)
    with m.com(rotY(-.5)@rotX(.12),(0,.5,0)):
        m.tubo('ouro',[(0,.10,.55),(0,.10,-.25)],.034,c,12); m.torno_z=None
        with m.com(rotX(-math.pi/2),(0,.10,-.20)): m.torno('ouro',[(.035,0),(.045,.10),(.075,.20),(.14,.29),(.235,.35),(.245,.355),(.225,.345),(.12,.26),(.05,.12)],(0,0,0),c,28,duro=60)
        m.tubo('ouro',np.c_[0*a,-.06+np.sin(a)*.16,.16+np.clip(np.cos(a)*.34,-.30,.30)],.028,c,10,False)
        for i in range(3): m.tubo('metal',[(0,-.14,.06+i*.11),(0,.24,.06+i*.11)],.040,'#e8e2d0',12); m.esfera('ouro',(0,.29,.06+i*.11),(.042,.016,.042),c,12,6); m.tubo('metal',[(0,.24,.06+i*.11),(0,.285,.06+i*.11)],.014,'#ffffff',8)
        with m.com(rotX(math.pi/2),(0,.10,.55)): m.torno('metal',[(.022,0),(.028,.05),(.045,.10),(.04,.11),(0,.09)],(0,0,0),'#e8e8ec',14)
        for i,x in enumerate((-.06,0,.06)): m.tubo('tecido_pop',[(x*.3,.06,.0),(x+.05,-.16,.03),(x*1.6,-.36,.0)],[.02,.034,.012],CO[i],6)
@item('manga')
def _(m):
    def forma(P): Q=P.copy(); Q[...,0]+=.10*np.sin(P[...,1]*2.6); return Q
    n,mm=24,18; U,V=np.meshgrid(np.linspace(-math.pi,math.pi,n+1),np.linspace(-math.pi/2,math.pi/2,mm+1)); P=forma(np.stack([np.cos(V)*np.cos(U)*.30,np.sin(V)*.38,-np.cos(V)*np.sin(U)*.26],-1)); t=np.clip(.5+P[...,1]*1.1+P[...,0]*1.1,0,1)[...,None]; K=np.array(cor('#ffb52a'))*(1-t)+np.array(cor('#d8402a'))*t; m.grade('pele',P+[0,.42,0],K,np.stack([U*.3,V*.38],-1))
    m.tubo('madeira',[(.09,.78,0),(.12,.90,.02)],.018,'#6a4a2a',7)
    for s,h in((1,.0),(-1,.05)): m.perfil('plastico',Polygon([(0,0),(.10,.07),(.24,.07),(.36,0),(.24,-.06),(.10,-.06)]),(.12,.86+h,0),(s*.9,.25,.3),(.2,.1,-1),(0,1,0),.012,'#3f8f3a')
@item('rojao')
def _(m):      # rojão de São João
    with m.com(rotX(-math.pi/2+.35),(0,.45,.05)):
        for i in range(8): m.torno('tecido_pop',[(.17,-.42+i*.1),(.17,-.32+i*.1)],(0,0,0),CO[i%4],20)
        m.torno('lataria',[(.215,.38),(.20,.42),(.12,.62),(0,.78)],(0,0,0),'#e4262c',22); m.torno('ferro',[(.10,-.52),(.15,-.42),(.17,-.42)],(0,0,0),'#2a2a2e',16)
        for i in range(4): a=i*math.pi/2; m.perfil('lataria',Polygon([(0,0),(.20,-.18),(.20,-.30),(0,-.22)]),(math.cos(a)*.16,-.16,math.sin(a)*.16),(math.cos(a),0,math.sin(a)),(0,1,0),(-math.sin(a),0,math.cos(a)),.022,'#ffd21a')
        for i in range(9): a=i*.7; m.tubo('farol',[(math.cos(a)*.05,-.50,math.sin(a)*.05),(math.cos(a)*.10,-.62-.05*(i%3),math.sin(a)*.10),(math.cos(a)*.04,-.80-.06*(i%2),math.sin(a)*.04)],[.045,.04,.004],('#ffd24a','#ff9a2a','#ff5a1a')[i%3],6)
@item('tapioca')
def _(m):      # beiju aberto com coco e queijo
    r=random.Random(9); G=lambda P:P*(1+.05*np.sin(7*np.arctan2(P[...,2:],P[...,:1])))
    m.esfera('massa',(0,.05,0),(.62,.055,.62),'#f7f2e6',36,8,f=G); m.esfera('massa',(0,.085,0),(.52,.035,.52),'#fffdf6',30,6,f=G)
    for i in range(90): a=r.uniform(0,6.283); q=.46*math.sqrt(r.random()); m.tubo('massa',[(math.cos(a)*q-.03,.118,math.sin(a)*q),(math.cos(a)*q+.03,.128,math.sin(a)*q+r.uniform(-.03,.03))],.008,'#ffffff',4)
    for i in range(14): a=r.uniform(0,6.283); q=r.uniform(.05,.40); m.caixa('massa',(math.cos(a)*q,.135,math.sin(a)*q),(.085,.04,.06),'#f2cf6a',r.uniform(0,3))
@item('melamela')
def _(m):      # saco de goma do mela-mela de carnaval
    r=random.Random(4); f=lambda P:np.stack([P[...,0]*(1+.10*np.sin(P[...,1]*9)),P[...,1],P[...,2]*(1+.08*np.cos(P[...,1]*7))],-1)
    m.esfera('tecido',(0,.33,0),(.33,.34,.27),'#e9e0c8',26,18,.72,f); m.torno('tecido',[(.20,.56),(.13,.63),(.19,.72),(.24,.76),(.20,.755),(.10,.68)],(0,0,0),'#efe7d2',22,esc=(1,.85)); m.torno('tecido_pop',[(.145,.61),(.155,.635),(.145,.66)],(0,0,0),'#e4262c',18,esc=(1,.85))
    m.esfera('massa',(0,.74,0),(.17,.08,.14),'#ffffff',16,9); m.esfera('massa',(.38,.05,-.12),(.20,.07,.17),'#ffffff',16,8)
    for i in range(16): a=r.uniform(0,6.283); q=r.uniform(.36,.62); s=r.uniform(.02,.05); m.esfera('massa',(math.cos(a)*q,s*.6+r.random()*.25*(i%3==0),math.sin(a)*q),(s,s*.8,s),'#ffffff',7,5)
    with m.com(I3,(0,.33,-.262)): m.perfil('tecido_pop',Polygon([(-.13,.09),(-.075,.09),(0,-.0),(.075,.09),(.13,.09),(.13,-.12),(.075,-.12),(.075,.0),(0,-.09),(-.075,.0),(-.075,-.12),(-.13,-.12)]),(0,0,0),(-1,0,0),(0,1,0),(0,0,-1),.012,'#1f64d6')
@item('balao')
def _(m):      # balão de vida da batalha
    m.torno('brilho',[(0,0),(.05,.02),(.17,.18),(.215,.34),(.20,.46),(.12,.56),(0,.60)],(0,0,0),'#ffffff',18,duro=70); m.tubo('plastico',[(0,.02,0),(.02,-.25,.02),(0,-.5,0)],.008,'#f4f4f4',4)
# ---- vegetação ----
VIDA=False
def prop(n):
    def d(f):
        if SV and not VIDA: return f
        m=novo(); m.no=n; f(m); fim(m,'obj_'+n); return f
    return d
def palma(m,p,a,L,el,larg=.95,n=6,k=1.):
    """folha em V, arqueada"""
    d=np.array([math.cos(a),0,math.sin(a)]); s=np.array([-d[2],0,d[0]]); t=np.linspace(0,1,n+1); e=el-2.0*t**1.25; st=L/n; q=[np.array(p,float)]
    for i in range(n): q.append(q[-1]+st*(d*math.cos(e[i])+np.array([0,math.sin(e[i]),0])))
    for sg in(-1,1):
        G=np.array([[q[i],q[i]+sg*s*larg+np.array([0,-.32*larg,0])] for i in range(n+1)]); uv=np.array([[(.5,1-t[i]*.97),(.5+sg*.5,1-t[i]*.97)] for i in range(n+1)]); c=np.zeros((n+1,2,4)); c[...,:3]=k; c[...,3]=t[:,None]
        P=G.reshape(-1,3); I=[]
        for i in range(n): j=2*i; I+=[(j,j+1,j+3),(j,j+3,j+2)]
        N=np.tile([0,.85,0],(len(P),1))+ (P-np.array(p))*.12; N/=np.linalg.norm(N,axis=1,keepdims=True); m.add('folha_palma',P,N,uv.reshape(-1,2),c.reshape(-1,4),np.array(I))
@prop('coqueiro')
def _(m):
    h=8.6; t=np.linspace(0,1,10); m.tubo('tronco',np.c_[1.5*t**1.8,h*t,.4*np.sin(t*2)],.17*(1-.45*t)+.12*np.exp(-t*12),'#a08a6c',9); top=np.array([1.5,h,.4*math.sin(2)]); rr=random.Random(4)
    for i in range(17): palma(m,top,i*2.4,rr.uniform(3.1,3.9),rr.uniform(.15,1.15),.72,6,rr.uniform(.85,1.15))
    for i in range(5): a=i*1.25; m.esfera('plastico',top+[math.cos(a)*.26,-.24,math.sin(a)*.26],(.17,.2,.17),'#6f9a35' if i%3 else '#b5893f',9,7)
@prop('imperial')
def _(m):
    m.torno('tronco',[(.5,0),(.42,1),(.33,4),(.38,8),(.3,13),(.24,14)],(0,0,0),'#c3bcae',14); m.torno('plastico',[(.24,0),(.3,.4),(.2,2),(.1,2.4)],(0,14,0),'#6f9447',12); rr=random.Random(5)
    for i in range(16): palma(m,(0,16.1,0),i*2.4,rr.uniform(3.4,4.2),rr.uniform(.3,1.25),.7,6,rr.uniform(.85,1.1))
def copa(m,cs,tam,n,sem,k=1.0,tom=(1,1,1)):
    rr=random.Random(sem); T=sum(r[0]*r[1]*r[2] for _,r in cs)
    for c,r in cs:
        c=np.array(c,float); r=np.array(r,float)
        for i in range(max(6,int(n*r.prod()/T))):
            u=rr.uniform(-.55,1); a=rr.uniform(0,6.283); s=math.sqrt(1-u*u); d=np.array([s*math.cos(a),u,s*math.sin(a)]); p=c+d*r*rr.uniform(.62,1.0); z=d+np.array([rr.uniform(-.5,.5) for _ in range(3)]); z/=np.linalg.norm(z); x=np.cross([0,1,0.01],z); x/=np.linalg.norm(x); y=np.cross(z,x); q=tam*rr.uniform(.8,1.25); an=rr.uniform(0,6.28); X=x*math.cos(an)+y*math.sin(an); Y=np.cross(z,X)
            P=[p-X*q-Y*q,p+X*q-Y*q,p+X*q+Y*q,p-X*q+Y*q]; b=k*(.62+.42*(u*.5+.5))*rr.uniform(.88,1.12); N=[(w-c)/np.linalg.norm(w-c) for w in P]; m.add('folha_tufo',P,N,[(0,1),(1,1),(1,0),(0,0)],np.array([b*tom[0],b*tom[1],b*tom[2],.6]),[0,1,2,0,2,3])
def galhos(m,h,r,n,ab,col,sem):
    rr=random.Random(sem); m.tubo('tronco',[(0,-.2,0),(0,h*.5,.05),(.05,h,0)],[r*1.35,r,r*.8],col,10)
    for i in range(n): a=i*6.283/n+rr.uniform(-.3,.3); m.tubo('tronco',[(.05,h*.92,0),(math.cos(a)*ab*.5,h*1.25,math.sin(a)*ab*.5),(math.cos(a)*ab,h*1.6,math.sin(a)*ab)],[r*.6,r*.4,r*.15],col,7)
@prop('arvore')
def _(m): galhos(m,2.6,.22,5,1.5,'#7d6a55',1); copa(m,[((0,4.9,0),(2.5,1.7,2.5)),((1.1,4.2,.7),(1.6,1.2,1.6)),((-1.2,4.4,-.5),(1.7,1.2,1.6))],1.0,74,11)
@prop('mangueira')
def _(m): galhos(m,2.8,.38,6,2.3,'#5f5142',2); copa(m,[((0,6.4,0),(3.7,3.0,3.7)),((1.9,4.9,1),(2.3,1.7,2.3)),((-1.8,5,-1.2),(2.4,1.8,2.3))],1.35,96,12,.82,(.86,.95,.9))
def mangue(m,h,copas,n,sem,k):
    # mangue-vermelho: tronco fino erguido sobre raízes-escora em arco
    rr=random.Random(sem); m.tubo('tronco',[(0,1.15,0),(.08,h*.55,.05),(.0,h*.8,0)],[.13,.1,.06],'#8a7763',6,False)
    for i in range(9):
        a=i*6.283/9+rr.uniform(-.3,.3); R_=rr.uniform(.9,1.9); y0=rr.uniform(.9,1.7); d=(math.cos(a),math.sin(a)); m.tubo('tronco',[(0,y0,0),(d[0]*R_*.45,y0*.98,d[1]*R_*.45),(d[0]*R_*.85,y0*.5,d[1]*R_*.85),(d[0]*R_,-.35,d[1]*R_)],[.055,.05,.042,.035],'#8f7b66',4,False)
    for i in range(4): a=i*1.57+rr.uniform(-.4,.4); m.tubo('tronco',[(0,h*.5,0),(math.cos(a)*.7,h*.7,math.sin(a)*.7),(math.cos(a)*1.3,h*.9,math.sin(a)*1.3)],[.06,.045,.02],'#8a7763',4,False)
    copa(m,copas,.86,n,sem,k*.74,(.98,1.0,.74))
@prop('mangue_a')
def _(m): mangue(m,5.2,[((.3,5.1,-.2),(1.6,1.2,1.5)),((1.5,3.9,.8),(1.3,.9,1.2)),((-1.4,4.2,-.5),(1.4,1.0,1.3)),((-.3,3.6,1.5),(1.2,.8,1.1))],66,21,1.0)
@prop('mangue_b')
def _(m): mangue(m,6.8,[((.1,6.7,.2),(1.4,1.4,1.3)),((-1.2,5.4,.9),(1.3,.9,1.2)),((1.2,5.0,-1.1),(1.4,.9,1.3)),((.4,4.4,1.5),(1.1,.8,1.1))],66,22,.92)
@prop('baoba')
def _(m):
    m.torno('tronco',[(2.6,-.3),(2.1,.8),(1.85,3),(1.9,5.5),(1.5,7),(.8,8)],(0,0,0),'#9a8a7a',18,duro=60)
    for i in range(8): a=i*.785; m.tubo('tronco',[(math.cos(a)*1.1,6.6,math.sin(a)*1.1),(math.cos(a)*3,8.6,math.sin(a)*3),(math.cos(a)*4.4,9.8,math.sin(a)*4.4)],[.7,.4,.12],'#9a8a7a',8)
    copa(m,[((math.cos(i*1.05)*3.4,10.2,math.sin(i*1.05)*3.4),(2,1.1,2)) for i in range(6)]+[((0,11,0),(2.6,1.2,2.6))],1.15,110,13)
# ---- mobiliário ----
@prop('poste')
def _(m):
    m.torno('ferro',[(.14,0),(.14,.4),(.07,.5),(.05,7.6)],(0,0,0),'#6c757d',10); m.tubo('ferro',[(0,7.5,0),(.5,8.0,0),(1.7,8.1,0)],.04,'#6c757d',8); m.caixa('ferro',(1.9,8.1,0),(.75,.1,.26),'#596168'); m.caixa('lampada',(1.9,8.04,0),(.6,.03,.2),'#ffe3ad')
def lampiao(m,p,s=1.):
    x,y,z=p; m.torno('ferro',[(.07*s,0),(.13*s,.05*s),(.1*s,.08*s)],p,'#1f2a26',8); m.torno('lampada',[(.12*s,0),(.2*s,.42*s)],(x,y+.08*s,z),'#ffdf9e',6,duro=5); m.torno('ferro',[(.25*s,0),(.16*s,.13*s),(.05*s,.24*s),(.05*s,.3*s),(0,.36*s)],(x,y+.5*s,z),'#1f2a26',6)
@prop('poste_colonial')
def _(m):
    m.torno('ferro',[(.2,0),(.2,.15),(.13,.25),(.15,.7),(.08,.85),(.055,1.2),(.05,3.3),(.09,3.4),(.05,3.5)],(0,0,0),'#1f2a26',12)
    lampiao(m,(0,3.5,0),1.15)
    for s in(-1,1): m.tubo('ferro',[(0,3.0,0),(s*.3,3.1,0),(s*.5,3.3,0)],.025,'#1f2a26',6); lampiao(m,(s*.5,3.3,0),.8)
@prop('poste_ponte')
def _(m):
    m.torno('ferro',[(.26,0),(.26,.2),(.16,.35),(.18,.9),(.09,1.1),(.06,1.5),(.055,4.3),(.11,4.4),(.06,4.55)],(0,0,0),'#24423a',12); m.esfera('lampada',(0,4.8,0),(.24,.26,.24),'#ffe6b0',14,10)
    for s in(-1,1): m.tubo('ferro',[(0,3.7,0),(s*.4,3.65,0),(s*.66,3.95,0)],.032,'#24423a',7); m.esfera('lampada',(s*.66,4.18,0),(.2,.22,.2),'#ffe6b0',14,10)
@prop('guarda_sol')
def _(m):
    m.tubo('metal',[(0,0,0),(0,2.3,0)],.03,'#eeeeee',7); n=8
    for i in range(n):
        a=np.linspace(i,i+1,4)/n*6.2832; T,A=np.meshgrid(np.linspace(.02,1,4),a,indexing='ij'); P=np.stack([np.cos(A)*T*1.35,2.45-.5*T**1.8,-np.sin(A)*T*1.35],-1); c=['#e4262c','#ffffff','#ffc713','#ffffff','#1f64d6','#ffffff','#1fa34a','#ffffff'][i]; m.grade('tecido_pop',P,c); m.grade('tecido_pop',P-[0,.015,0],cor(c,.8),inv=True)
    for s in(-1,1):
        with m.com(rotY(s*.5),(s*.95,0,.3)): m.caixa('plastico',(0,.35,0),(.55,.05,.55),'#ffc713' if s>0 else '#1f64d6'); m.caixa('plastico',(0,.65,.3),(.55,.6,.05),'#ffc713' if s>0 else '#1f64d6'); [m.caixa('metal',(x,.17,z),(.03,.35,.03),'#dddddd') for x in(-.25,.25) for z in(-.25,.25)]
    m.caixa('plastico',(0,.25,-.5),(.6,.5,.42),'#f4f4f4'); m.caixa('plastico',(0,.53,-.5),(.64,.07,.46),'#1f64d6')
@prop('quiosque')
def _(m):
    m.torno('madeira',[(1.9,0),(1.9,1.05),(2.05,1.05),(2.05,1.15),(0,1.15)],(0,0,0),'#c08a4e',16); 
    for i in range(6): a=i*1.047; m.tubo('madeira',[(math.cos(a)*1.8,0,math.sin(a)*1.8),(math.cos(a)*1.8,2.7,math.sin(a)*1.8)],.07,'#8a5e34',7)
    m.torno('palha',[(3.0,2.45),(2.95,2.55),(2,3.2),(.8,3.95),(.12,4.35),(0,4.4)],(0,0,0),'#c9a25a',20,duro=60); 
    for i in range(7): m.esfera('plastico',(math.cos(i*.9)*1.6,1.32,math.sin(i*.9)*1.6),(.17,.19,.17),'#5a9a38',9,7)
@prop('placa_tubarao')
def _(m):
    m.tubo('metal',[(0,0,0),(0,2.7,0)],.045,'#cfd3d8',8)
    with m.com(I3,(0,2.35,.06)):
        m.perfil('plastico',Polygon([(0,.78),(.78,0),(0,-.78),(-.78,0)]),(0,0,0),(1,0,0),(0,1,0),(0,0,1),.03,'#ffce1a'); q=Polygon([(-.42,.02),(-.2,.13),(-.02,.16),(.07,.38),(.14,.14),(.3,.06),(.46,.22),(.42,0),(.48,-.18),(.28,-.04),(0,-.12),(-.3,-.1)]); m.perfil('plastico',q,(0,0,.03),(1,0,0),(0,1,0),(0,0,1),.02,'#141414')
    m.caixa('plastico',(0,1.38,.06),(1.0,.3,.03),'#c8202b')
    with m.com(I3,(0,1.31,.08)): texto(m,'plastico','PERIGO',.15,.02,'#ffffff')
@prop('placa_rua')
def _(m): m.tubo('metal',[(0,0,0),(0,3.0,0)],.04,'#b9bec4',8); m.caixa('plastico',(0,2.75,0),(1.7,.42,.04),'#12409c'); m.caixa('plastico',(0,2.75,0),(1.76,.48,.025),'#ffffff')
@prop('jangada')
def _(m):
    for i in range(6): m.tubo('madeira',[(-.75+i*.3,.1,-2.6),(-.75+i*.3,.08,0),(-.75+i*.3,.16,2.6)],.16,'#b98a55',8)
    m.tubo('madeira',[(0,.1,-.5),(0,5.6,-.2)],[.08,.03],'#8a5e34',7); t=np.linspace(0,1,8); P=np.array([[(0,.8+4.7*a*1.0,-.45+.25*a),(.55*math.sin(a*3.1),.9+3.6*a+(1-a)*.0,-.3+ (1-a)*3.2)] for a in t]); m.grade('tecido',P,'#ffffff')
@prop('catamara')
def _(m):
    for s in(-1,1): loft(m,'plastico',[(-6.5,s*2,.7,.05,.1,1),(-5,s*2,.5,.45,.5,.8),(0,s*2,.4,.6,.6,.7),(6,s*2,.4,.6,.55,.7)],'#ffffff',14)
    m.caixa('plastico',(0,1.1,.3),(5.4,.25,11.5),'#1f64d6'); m.caixa('tecido_pop',(0,3.6,.6),(5.4,.14,10),'#ffffff'); 
    for x in(-2.5,2.5):
        for z in(-4,0,5): m.tubo('metal',[(x,1.2,z),(x,3.6,z)],.05,'#dddddd',6)
        m.caixa('plastico',(x,1.6,.5),(.05,.8,10),'#f26a1b')
rp=random.Random(9)
def K_(c,parte,tipo):
    """cor + código no alfa: parte 0 corpo, 1 braço direito, 2 esquerdo, 3 cabeça, 4 adereço na mão direita; tipo 0 pele, 1 roupa, 2 fixo"""
    return (*cor(c)[:3],(parte*3+tipo+.5)/16)
def pessoa(m,roupa,baixo,pele,pose,cabelo='curto',chapeu=None,saia=False,fem=False,k=1.,estampa=None):
    pv,pc='tecido_pop','pele'; q=lambda c,p=0,t=2:K_(c,p,t); hx='#1d1412'
    with m.com(I3*k):
        # pernas, joelhos e tênis
        for s in(-1,1):
            x=s*.095; curta=not saia and baixo[0]=='s'; cb=baixo.lstrip('s'); ab=.05 if pose=='frevo' and s>0 else 0
            m.tubo(pc if (saia or curta) else pv,[(x,.10,.01),(x*1.05,.30,.02),(x*1.05,.48,-.005-ab),(x,.80,0)],[.042,.058,.056,.085],q(pele,0,0) if (saia or curta) else q(cb),8)
            if curta: m.tubo(pv,[(x*1.12,.50,0),(x*1.05,.70,0),(x*.95,.90,0)],[.098,.10,.105],q(cb),9,False)
            m.esfera('couro',(x*1.1,.045,-.045),(.05,.045,.115),q('#f2f2f2' if s*k>0 and pose!='palmas' else '#3a3d44' if pose=='palmas' else '#f2f2f2'),8,6); m.caixa('couro',(x*1.1,.012,-.045),(.095,.022,.225),q('#8a8a8a'))
        if saia: m.torno(pv,[(.27,.50),(.23,.70),(.155,.92),(.13,1.02)],(0,0,0),q(roupa,0,1),14,esc=(1,.8),duro=70)
        else: m.torno(pv,[(.10,.74),(.158,.80),(.168,.92),(.15,1.0)],(0,0,0),q(cb),12,esc=(1,.70),duro=70)
        L=.165 if fem else .185; cin=.125 if fem else .155
        m.torno(pv,[(.150,.93),(cin,1.08),(L,1.28),(L*.98,1.36),(.10,1.445),(.06,1.46)],(0,0,0),q(roupa,0,1),14,esc=(1.06,.66),duro=80)
        if fem:
            for s in(-1,1): m.esfera(pv,(s*.07,1.26,-.085),(.068,.062,.055),q(roupa,0,1),8,6)
        if estampa:
            for y in(1.02,1.12,1.22,1.31): m.torno(pv,[(cin*1.03+(y-1.05)*.17,0),(cin*1.05+(y-1.02)*.17,.045)],(0,y,0),q(estampa),14,esc=(1.06,.67))
        m.tubo(pc,[(0,1.42,0),(0,1.53,-.005)],[.058,.052],q(pele,0,0),8)
        # cabeça
        m.esfera(pc,(0,1.635,-.005),(.092,.122,.106),q(pele,3,0),14,10); m.esfera(pc,(0,1.575,-.03),(.068,.055,.075),q(pele,3,0),10,7); m.esfera(pc,(0,1.628,-.112),(.017,.026,.024),q(pele,3,0),7,5)
        for s in(-1,1):
            m.esfera(pc,(s*.093,1.63,.0),(.016,.032,.022),q(pele,3,0),6,5); m.esfera(pc,(s*.036,1.655,-.092),(.019,.013,.015),q('#ffffff',3),7,5); m.esfera(pc,(s*.036,1.655,-.104),(.009,.011,.007),q('#1a100c',3),6,4); m.tubo(pc,[(s*.016,1.683,-.103),(s*.038,1.69,-.099),(s*.060,1.68,-.083)],.0055,q(hx,3),4)
        a=np.linspace(-1,1,7); m.tubo(pc,np.c_[a*.036,1.567+a*a*.014,-.103+a*a*.016],.010,q('#7c2a26',3),5); m.tubo(pc,np.c_[a*.028,1.572+a*a*.010,-.108+a*a*.013],.0055,q('#ffffff',3),4)
        c_=q(hx,3)
        if cabelo=='curto': m.esfera('pelo',(0,1.675,.018),(.099,.098,.106),c_,12,8)
        elif cabelo=='black':
            m.esfera('pelo',(0,1.71,.035),(.165,.150,.150),c_,14,10)
        elif cabelo=='longo': m.esfera('pelo',(0,1.68,.018),(.103,.100,.108),c_,12,8); m.tubo('pelo',[(0,1.68,.07),(0,1.52,.095),(0,1.33,.085)],[.095,.095,.035],c_,9)
        elif cabelo=='coque': m.esfera('pelo',(0,1.675,.018),(.100,.098,.106),c_,12,8); m.esfera('pelo',(0,1.80,.05),(.055,.05,.055),c_,9,7)
        elif cabelo=='grisalho': m.esfera('pelo',(0,1.665,.026),(.099,.092,.100),q('#b9b6ae',3),12,8)
        if chapeu=='palha': m.torno('palha',[(.235,0),(.22,.012),(.108,.018),(.10,.10),(.07,.118),(0,.12)],(0,1.705,.005),q('#e3c483',3),18); m.torno('palha',[(.111,0),(.110,.028)],(0,1.722,.005),q('#c8322b',3),18)
        elif chapeu=='bone': m.esfera(pv,(0,1.70,.008),(.105,.082,.112),q(roupa,3,1),12,8); m.esfera(pv,(0,1.70,-.125),(.072,.010,.070),q(roupa,3,1),10,5)
        elif chapeu=='oculos': m.caixa(pc,(0,1.657,-.108),(.135,.036,.02),q('#101216',3))
        # braços: ombro, cotovelo, mão com polegar
        P={'viva':[((.30,1.52,-.03),(.27,1.80,-.06)),((-.31,1.50,-.03),(-.29,1.78,-.07))],'palmas':[((.27,1.17,-.10),(.075,1.27,-.31)),((-.27,1.17,-.10),(-.075,1.27,-.31))],'aceno':[((.33,1.46,-.03),(.36,1.74,-.07)),((-.31,1.17,.05),(-.17,1.00,-.06))],
           'celular':[((.25,1.19,-.17),(.085,1.50,-.33)),((-.25,1.19,-.17),(-.085,1.50,-.33))],'soco':[((.30,1.50,-.05),(.22,1.80,-.10)),((-.25,1.14,-.05),(-.17,1.18,-.27))],'andar':[((.235,1.13,.03),(.225,.92,-.05)),((-.235,1.13,.03),(-.225,.92,-.05))],'frevo':[((.31,1.50,-.03),(.35,1.80,-.05)),((-.36,1.30,.02),(-.55,1.46,-.04))],'bandeira':[((.29,1.42,-.10),(.26,1.66,-.20)),((-.27,1.14,-.10),(-.02,1.22,-.26))]}[pose]
        for (co,ma),s,pt in zip(P,(1,-1),(1,2)):
            o=np.array([s*L*1.0,1.355,0]); co,ma=np.array(co),np.array(ma); 
            m.esfera(pv,o,(.062,.064,.062),q(roupa,pt,1),9,7); m.tubo(pv,[o,o+(co-o)*.62],[.058,.060],q(roupa,pt,1),8,False); m.tubo(pc,[o,co,ma],[.043,.039,.030],q(pele,pt,0),8)
            d=(ma-co)/np.linalg.norm(ma-co); m.esfera(pc,ma+d*.045,(.034,.046,.030),q(pele,pt,0),8,6); m.tubo(pc,[ma+d*.02,ma+d*.055+[-s*.035,0,-.012]],[.013,.010],q(pele,pt,0),5)
        if pose=='celular': m.caixa('ferro',(0,1.555,-.365),(.155,.085,.012),q('#15171b')); m.caixa('ferro',(0,1.555,-.357),(.142,.074,.004),q('#7fb4e6'))
        if pose=='soco': m.torno('metal',[(.032,0),(.034,.01),(.034,.10),(.028,.115)],(-.17,1.17,-.32),q('#d9dde2',2),10)
        if pose=='frevo':
            for i in range(8):
                a0,a1=i*math.pi/4,(i+1)*math.pi/4; c=['#e4262c','#ffd21a','#1f64d6','#1fa34a'][i%4]; R=.40; ap=np.array([.40,2.26,-.07]); A=ap+[math.cos(a0)*R,-.17,math.sin(a0)*R]; B=ap+[math.cos(a1)*R,-.17,math.sin(a1)*R]; Am=ap+[math.cos(a0)*R*.6,-.05,math.sin(a0)*R*.6]; Bm=ap+[math.cos(a1)*R*.6,-.05,math.sin(a1)*R*.6]
                for t in([ap,Bm,Am],[Am,Bm,B],[Am,B,A]): m.tris('tecido_pop',np.array([t]),q(c,1))
            m.tubo('metal',[(.355,1.80,-.055),(.40,2.28,-.07)],.009,q('#e8e8e8',1),5)
        if pose=='bandeira':
            m.tubo('madeira',[(.02,1.10,-.26),(.26,1.72,-.22),(.52,2.42,-.18)],.012,q('#d8c49a',1),6); o=np.array([.36,1.99,-.205]); u=np.array([.86,-.10,.05]); v=np.array([.16,.43,.03])
            def face(a,b,c2,d,cl,dz=0):
                z=np.array([0,0,dz]); p=[o+u*x+v*y+z for x,y in((a,c2),(b,c2),(b,d),(a,d))]; T=np.array([[p[0],p[1],p[2]],[p[0],p[2],p[3]]]); m.tris('tecido_pop',T,q(cl,4))
            for n_ in range(8): a,b=n_/8,(n_+1)/8; face(a,b,.36,1,'#1b4fa8'); face(a,b,0,.36,'#ffffff')
            for dz in(-.012,.012):
                for r_,cl in((.30,'#d3202a'),(.25,'#f4c21a'),(.20,'#1f9a4a')):
                    for n_ in range(8):
                        a0,a1=math.pi*n_/8,math.pi*(n_+1)/8; pt=lambda r,a:o+u*(.5+math.cos(a)*r)+v*(.38+math.sin(a)*r*1.5)+np.array([0,0,dz]); T=np.array([[pt(r_,a0),pt(r_,a1),pt(r_-.05,a1)],[pt(r_,a0),pt(r_-.05,a1),pt(r_-.05,a0)]]); m.tris('tecido_pop',T,q(cl,4))
                face(.47,.53,.06,.30,'#d3202a',dz); face(.42,.58,.16,.21,'#d3202a',dz)
def cor_esc(c): return (c[0]*.78,c[1]*.78,c[2]*.78,c[3])
GENTE=[dict(roupa='#e4262c',baixo='s#ffffff',pele=PELE[0],pose='frevo',cabelo='curto',estampa='#ffd21a'),dict(roupa='#ffd21a',baixo='s#2f5aa8',pele=PELE[1],pose='viva',chapeu='bone'),dict(roupa='#1fa34a',baixo='#39404d',pele=PELE[2],pose='palmas',chapeu='palha'),
 dict(roupa='#f26a1b',baixo='#27408b',pele=PELE[3],pose='celular',cabelo='longo',fem=True,k=.96),dict(roupa='#ff5fa2',baixo='#ffffff',pele=PELE[0],pose='aceno',cabelo='black',saia=True,fem=True,k=.95),dict(roupa='#ffffff',baixo='s#c0392b',pele=PELE[1],pose='soco',cabelo='curto',chapeu='oculos',estampa='#1f64d6'),
 dict(roupa='#8e2fc4',baixo='#4a4a52',pele=PELE[2],pose='bandeira',cabelo='curto',k=1.02),dict(roupa='#17b6c4',baixo='s#6b7280',pele=PELE[1],pose='viva',cabelo='coque',fem=True,k=.94),dict(roupa='#f4efe2',baixo='#8a7455',pele=PELE[3],pose='palmas',cabelo='grisalho',k=.97),dict(roupa='#ffc713',baixo='s#1f64d6',pele=PELE[0],pose='aceno',cabelo='curto',k=.70)]
for i,d in enumerate(GENTE): prop(f'publico_{i}')(lambda m:pessoa(m,**d))
def bgig(m,roupa,pele,cab_,chapeu):
    m.torno('tecido_pop',[(.95,.35),(.9,.8),(.7,2.0),(.55,2.6),(.28,2.85)],(0,0,0),roupa,20,esc=(1,.75),duro=60); m.torno('couro',[(.14,0),(.12,.5)],(-.25,0,0),'#222222',8); m.torno('couro',[(.14,0),(.12,.5)],(.25,0,0),'#222222',8)
    for s in(-1,1): m.tubo('tecido_pop',[(s*.5,2.55,0),(s*.95,1.9,-.05),(s*1.05,1.1,-.1)],[.2,.18,.16],roupa,9); m.esfera('ceramica',(s*1.06,.95,-.1),(.15,.2,.12),pele,10,8)
    m.esfera('ceramica',(0,3.4,0),(.55,.62,.5),pele,22,16,.85)
    with m.com(I3*2.0,(0,2.88,.06)): olhos(m,.11,.3,-.24,.08); m.esfera('ceramica',(0,.2,-.27),(.055,.08,.07),cor(pele,.95),10,8); boca(m,.08,-.25,.1,'#a3201c')
    if chapeu: m.torno('tecido_pop',[(.78,0),(.8,.05),(.5,.08),(.46,.75),(0,.77)],(0,3.8,0),chapeu,22)
    else:
        for i in range(16): a=i*.3927; m.esfera('pelo',(math.cos(a)*.45,3.75-.25*math.sin(a)*(1 if math.sin(a)>0 else 0)*0,math.sin(a)*.3+.12),(.24,.3,.24),cab_,9,7)
        m.esfera('pelo',(0,3.85,.06),(.52,.35,.46),cab_,14,10); m.esfera('tecido_pop',(.42,3.95,-.3),(.16,.16,.1),'#ff5fa2',9,7)
prop('boneco_a')(lambda m:bgig(m,'#137a43','#e9b48c','#17100e','#137a43')); prop('boneco_b')(lambda m:bgig(m,'#e4262c','#c68a5c','#2a1710',None))
import objetos; VIDA=True; objetos.monta(prop,pessoa,loft,PELE)
print(len(R),'modelos',sum(q for _,q in R),'triângulos'); [print(' ',a,b) for a,b in R[-32:]]
