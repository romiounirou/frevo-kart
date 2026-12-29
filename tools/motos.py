"""tools/motos.py [--rascunho] : as quatro motos da escolha de cilindrada -> modelos/moto_{50,100,150,300}.glb
São desenhos próprios de tipos comuns de moto, sem marca nem cópia de modelo. A frente aponta para -z; medidas em metros."""
import sys,os,math; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from malha import *; from esculpe import *
from malha import rotX,rotY,rotZ,cor
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); H=.011 if '--rascunho' in sys.argv else .0065
PI=math.pi
def par(f):
    for s in(-1,1): f(s)
def roda(m,z,r,l,aro,raiada=True,cravo=False,disco=True,cor_aro='#d9dde3'):
    with m.com(rotZ(PI/2),(0,r,z)):
        k=r*.80; m.torno('borracha',[(k,-l*.34),(k+(r-k)*.45,-l*.5),(r*.985,-l*.30),(r,0),(r*.985,l*.30),(k+(r-k)*.45,l*.5),(k,l*.34)],(0,0,0),'#19191b',44,duro=40)
        m.torno('metal',[(k*.93,-l*.30),(k*1.02,-l*.34),(k*1.02,l*.34),(k*.93,l*.30),(k*.93,-l*.30)],(0,0,0),cor_aro,44,duro=30); m.torno('metal',[(0,-l*.62),(.040,-l*.62),(.045,-l*.35),(.030,-l*.15),(.030,l*.15),(.045,l*.35),(.040,l*.62),(0,l*.62)],(0,0,0),'#aab0b9',18)
        if raiada:
            for i in range(32):
                a=i*2*PI/32; b=a+(.42 if i%4<2 else -.42); y=l*.30*(1 if i%2 else -1); m.tubo('metal',[(math.cos(a)*.040,y,math.sin(a)*.040),(math.cos(b)*k*.95,y*.2,math.sin(b)*k*.95)],.0024,'#e4e7ec',4,False)
        else:
            for i in range(5):
                a=i*2*PI/5
                for d in(-.16,.16): m.tubo('lataria',[(math.cos(a)*.04,0,math.sin(a)*.04),(math.cos(a+d)*k*.5,0,math.sin(a+d)*k*.5),(math.cos(a+d*.9)*k*.95,0,math.sin(a+d*.9)*k*.95)],[.019,.014,.016],cor_aro,8,False)
        if cravo:
            for i in range(30):
                a=i*2*PI/30
                for y in((-.30,.30) if i%2 else (0,)): m.caixa('borracha',(math.cos(a)*r*1.005,y*l,-math.sin(a)*r*1.005),(.026,l*.26,.034),'#141416',a)
        else:
            for i in range(40): a=i*2*PI/40; m.caixa('borracha',(math.cos(a)*r*.992,(.18 if i%2 else -.18)*l,-math.sin(a)*r*.992),(.010,l*.28,.012),'#0d0d0e',a+.5)
        if disco: m.torno('metal',[(.055,-l*.66),(.115,-l*.66),(.115,-l*.60),(.055,-l*.60),(.055,-l*.66)],(0,0,0),'#c3c8d0',30,duro=20)
        else: m.torno('metal',[(0,-l*.55),(.070,-l*.55),(.074,-l*.2),(.074,l*.2),(.070,l*.55),(0,l*.55)],(0,0,0),'#8f959e',26)
def paralama(m,z,r,a0,a1,larg,c,folga=.030,mat='lataria'):
    """arco sobre a roda; ângulos medidos do -z para cima"""
    a=np.linspace(a0,a1,18); G=[]
    for q in a:
        cy,cz=math.sin(q),-math.cos(q); G.append([(x*larg/2,r+cy*(r+folga+.018*(1-x*x)),z+cz*(r+folga+.018*(1-x*x))) for x in np.linspace(-1,1,9)])
    G=np.array(G); m.grade(mat,G,c); m.grade(mat,G[::-1]*1.0-np.array([0,.004,0]),cor(c,.55))
def motor(m,z,y,e=1.0,c='#8d939c',inc=0.0):
    """cárter, cilindro aletado e cabeçote; inc inclina o cilindro para a frente"""
    cn=Cena(m,H); cn.p('metal',Vol(caixa((0,y,z),(.21*e,.17*e,.27*e),.05*e),c).u(gira(torno([(.095*e,-.125*e),(.100*e,-.115*e),(.100*e,.115*e),(.095*e,.125*e)]),rotZ(PI/2),(0,y+.005,z+.045*e)),.02).u(gira(torno([(.070*e,-.120*e),(.074*e,.0),(.070*e,.120*e)]),rotZ(PI/2),(0,y-.005,z-.085*e)),.02)); cn.faz()
    with m.com(rotX(-inc),(0,y+.055*e,z-.055*e)):
        m.caixa('ferro',(0,.095*e,0),(.085*e,.17*e,.095*e),'#50555e')
        for i in range(9): m.caixa('metal',(0,(.030+i*.0165)*e,0),(.150*e,.0065*e,.160*e),'#a9afb8')
        m.caixa('metal',(0,.195*e,0),(.120*e,.050*e,.130*e),'#8b919a'); m.tubo('ferro',[(.060*e,.195*e,-.03*e),(.095*e,.215*e,-.05*e),(.05*e,.30*e,.06*e)],.006*e,'#17181b',6)
    par(lambda s:[m.esfera('metal',(s*.112*e,y+.005+.07*e*math.cos(a),z+.045*e+.07*e*math.sin(a)),(.004,.007,.007),'#5a5f68',8,5) for a in np.linspace(0,2*PI,6,endpoint=False)])
def escape(m,pts,p2,r=.020,rm=.042,c='#c9ced6',capa=None):
    q=curva(pts,22); m.tubo('metal',q,r,c,12); a,b=map(np.array,p2); u=b-a; m.tubo('metal',[a,a+u*.06,a+u*.94,b],[rm*.55,rm,rm*.96,rm*.62],c,18); m.tubo('ferro',[b,b+u*.05],rm*.34,'#111214',12)
    if capa: m.tubo('ferro',[a+u*.22+[.010,.006,0],a+u*.72+[.010,.006,0]],rm*1.02,capa,16)
def garfo(m,z,r,topo,larg=.085,rt=.020,sanfona=None):
    t=np.array(topo,float); e=np.array([0,r,z]); u=t-e
    for s in(-1,1): d=np.array([s*larg,0,0]); m.tubo('metal',[e+d,e+d+u*.52],rt*1.35,'#6d737c',12); m.tubo('metal',[e+d+u*.5,t+d],rt*.9,'#e6e9ee',12); sanfona and m.tubo('borracha',[e+d+u*(.50+i*.025) for i in range(11)],[rt*(1.75 if i%2 else 1.3) for i in range(11)],sanfona,12)
    for k in(.72,.97): c=e+u*k; m.caixa('ferro',c,(larg*2+.06,.028,.060),'#1b1c20')
    return u/np.linalg.norm(u)
def guidao(m,c,larg=.34,alt=.09,recuo=.10,maos=False,cor_='#c9ced6',punho='#17181b'):
    x,y,z=c
    for s in(-1,1):
        m.tubo('metal',curva([(0,y,z),(s*.07,y+.005,z),(s*.15,y+alt,z+.02),(s*larg,y+alt+.008,z+recuo)],14),.0115,cor_,10); d=np.array([s,0,.32]); d/=np.linalg.norm(d); p=np.array([s*larg,y+alt+.008,z+recuo]); m.tubo('borracha',[p-d*.055,p-d*.04,p+d*.045,p+d*.055],[.017,.0185,.0185,.022],punho,12)
        m.tubo('metal',[p-d*.06+[0,0,-.02],p-d*.045+[0,-.004,-.055],p+d*.05+[0,-.008,-.052]],[.006,.0055,.005],'#d9dde3',7)
        q=p-d*.085; m.tubo('metal',[q,q+[s*.02,.10,.0],q+[s*.07,.155,.01]],.0055,'#c9ced6',7); m.esfera('ferro',q+np.array([s*.085,.185,.006]),(.058,.040,.013),'#17181b',18,10); m.esfera('brilho',q+np.array([s*.085,.185,.0125]),(.050,.033,.010),'#b9d3e6',16,8)
        if maos: G=curva([p+d*.075+[0,.0,.0],p+d*.06+[0,.01,-.085],p-d*.05+[0,.005,-.085]],10); m.grade('plastico',np.array([[g+[0,h_,-.012*math.cos(h_*20)] for h_ in np.linspace(-.045,.050,6)] for g in G]),maos); m.grade('plastico',np.array([[g+[0,h_,-.008*math.cos(h_*20)] for h_ in np.linspace(-.045,.050,6)] for g in G])[::-1],cor(maos,.7))
def farol(m,c,r,aro='#d9dde3',corpo='#1c1d21'):
    x,y,z=c; m.esfera('ferro' if corpo=='#1c1d21' else 'lataria',(x,y,z+.035),(r*1.02,r*1.02,r*.95),corpo,24,14)
    with m.com(rotX(-PI/2),(x,y,z)): m.torno('metal',[(r*.86,-.004),(r*1.06,-.004),(r*1.06,.016),(r*.92,.020)],(0,0,0),aro,30,duro=25); m.esfera('farol',(0,.004,0),(r*.92,.022,r*.92),'#fff6dc',24,8)
def piscas(m,y,z,x,c='#ff9a1f'): par(lambda s:(m.tubo('ferro',[(s*.03,y,z),(s*(x-.02),y,z)],.007,'#17181b',7),m.esfera('lanterna',(s*x,y,z),(.030,.022,.026),c,14,8)))
def traseira(m,y,z,sup='#17181b'):
    m.caixa('ferro',(0,y,z-.02),(.10,.05,.03),sup); m.esfera('lanterna',(0,y,z),(.052,.028,.020),'#e8201c',16,8); m.caixa('metal',(0,y-.115,z+.012),(.17,.115,.006),'#eceff2'); m.tubo('ferro',[(0,y-.02,z-.01),(0,y-.10,z+.006)],.012,sup,7)
    for i,k in enumerate((-.055,-.033,-.011,.011,.033,.055)): m.caixa('ferro',(k,y-.120,z+.0165),(.013,.044,.003),'#23262d')
def balanca(m,z,r,zp,yp,mola=None):
    par(lambda s:m.tubo('ferro',[(s*.075,yp,zp),(s*.085,r+.0,z)],[.020,.016],'#26282d',10)); m.tubo('metal',[(-.12,r,z),(.12,r,z)],.011,'#c3c8d0',10); m.tubo('ferro',[(-.070,yp,zp),(-.088,r+.010,z)],[.040,.052],'#202226',12)
    if mola:
        def f(s):
            a=np.array([s*.105,r+.035,z-.02]); b=np.array([s*.105,mola[0],mola[1]]); m.tubo('metal',[a,b],.010,'#d9dde3',9); t=np.linspace(.18,.86,70); q=a+(b-a)*t[:,None]; w=t*2*PI*11; m.tubo('metal',q+np.c_[np.cos(w)*.021,0*w,np.sin(w)*.021],.0045,mola[2],6)
        par(f)
def banco(m,pts,larg,alt,c='#1d1e22',costura='#5a5e66'):
    cn=Cena(m,H); q=curva(pts,16); f=Vol(tubo(q*[1,1/alt,1],raios(larg,16)),c); g=lambda P:f(P*[1,1/alt,1])*min(alt,1); cn.p('couro',desl(g,lambda P:.0025*np.clip(np.sin(P[:,2]*95),.6,1)-.0015),c); cn.faz()
def quadro_(m,*fios_):
    for pts,r in fios_: m.tubo('ferro',curva(pts,14),r,'#1a1b1f',10)
def pedais(m,z,y,x=.17): par(lambda s:(m.tubo('ferro',[(s*.07,y,z),(s*x,y,z)],.009,'#26282d',8),m.tubo('borracha',[(s*(x-.03),y,z),(s*(x+.055),y+.004,z)],.017,'#131416',10)))
def descanso(m,z): m.tubo('ferro',[(-.09,.27,z),(-.17,.10,z+.03),(-.235,.012,z+.02)],.010,'#26282d',8)
def bagageiro(m,y,z0,z1,x=.095): par(lambda s:m.tubo('metal',curva([(s*x*.8,y-.10,z0),(s*x,y,z0+.05),(s*x,y,z1)],10),.008,'#c9ced6',8)); [m.tubo('metal',[(-x,y,z0+.05+(z1-z0-.05)*k),(x,y,z0+.05+(z1-z0-.05)*k)],.007,'#c9ced6',8) for k in(0,.33,.66,1)]

def m50(m):      # a Cinquentinha: escudo de perna, cestinha com o pão e cor de geladeira antiga
    A='#59c3bd'; B='#fbf1d8'; rf=.265; zf=-.575; zt=.545; roda(m,zf,rf,.062,None,disco=False); roda(m,zt,rf,.066,None,disco=False)
    t=(0,.735,-.335); garfo(m,zf,rf,t,.062,.015); paralama(m,zf,rf,.35,2.75,.105,A); paralama(m,zt,rf,.55,3.0,.125,A)
    cn=Cena(m,H); q=curva([(0,.80,-.325),(0,.60,-.255),(0,.405,-.10),(0,.375,.10),(0,.46,.30),(0,.53,.52)],22); cn.p('lataria',Vol(tubo(q,raios([.062,.066,.070,.082,.098,.060],22)),A).u(elip((0,.47,.36),(.120,.115,.225)),.05).i(lambda P:P[:,1]-.60+.0*P[:,2],.02))
    esc=inter(lambda P:np.abs(P[:,2]+.250-.42*(.62-P[:,1])*1.0-1.7*P[:,0]**2+.03)-.011,elip((0,.545,-.25),(.215,.265,.40))); cn.p('lataria',Vol(tira(esc,elip((0,.20,-.25),(.10,.20,.40))),B)); cn.faz()
    motor(m,-.005,.265,.74,inc=1.15); escape(m,[(.05,.30,-.18),(.09,.21,-.16),(.11,.185,.02)],((.115,.185,.02),(.135,.235,.60)),.014,.034,capa=None); balanca(m,zt,rf,.13,.27,(.50,.40,B))
    banco(m,[(0,.625,.10),(0,.640,.25),(0,.655,.40)],[.095,.125,.105],.42,'#7a4a2c'); bagageiro(m,.60,.44,.74,.090); traseira(m,.545,.735); piscas(m,.545,.70,.125)
    guidao(m,(0,.835,-.345),.285,.055,.13); farol(m,(0,.86,-.435),.074,corpo=A); piscas(m,.80,-.44,.135); pedais(m,.02,.215); descanso(m,.10)
    # cestinha trançada com pães
    y0,y1=.585,.755; zc=-.655
    for k in range(9): y=y0+(y1-y0)*k/8; a=np.linspace(0,2*PI,33); e=.118+.022*k/8; m.tubo('palha',np.c_[np.sign(np.cos(a))*np.abs(np.cos(a))**.6*(e+.012),0*a+y,zc+np.sign(np.sin(a))*np.abs(np.sin(a))**.6*e*.80],.0085,'#d9ac62' if k%2 else '#c3934a',6,False)
    for i in range(26): a=i*2*PI/26; f=lambda e:(np.sign(math.cos(a))*abs(math.cos(a))**.6*(e+.012),0,np.sign(math.sin(a))*abs(math.sin(a))**.6*e*.80); p,q=f(.118),f(.142); m.tubo('palha',[(p[0],y0,zc+p[2]),(q[0],y1,zc+q[2])],.006,'#a97a38',5)
    m.caixa('palha',(0,y0,zc),(.25,.008,.185),'#b98842'); par(lambda s:m.tubo('metal',[(s*.05,.60,-.56),(s*.05,.76,-.40)],.006,'#c9ced6',6))
    for x,z,a,b in((-.055,-.67,.28,.1),(.0,-.63,.40,-.12),(.055,-.68,.33,.16)): m.tubo('madeira',curva([(x,.60,z),(x+b*.3,.72,z-.01),(x+b*.8,.60+a*.75,z+.02)],9),[.018,.030,.033,.034,.034,.034,.032,.026,.012],'#d79a4e',12); [m.tubo('madeira',[(x+b*.3*k*2-.022,.70+k*.12,z-.030),(x+b*.3*k*2+.022,.715+k*.12,z-.030)],.0055,'#f0cf94',5) for k in(.0,.4,.8)]
def m100(m):     # Pipoca 100: seca, sem carenagem, banco comprido e o carrinho de pipoca na garupa
    A='#e02a22'; rf=.285; zf=-.600; zt=.590; roda(m,zf,rf,.066,None,disco=False); roda(m,zt,rf,.074,None,disco=False)
    garfo(m,zf,rf,(0,.775,-.345),.066,.017); paralama(m,zf,rf,.45,2.60,.110,A); paralama(m,zt,rf,.75,2.95,.130,'#1c1d21',mat='plastico')
    cn=Cena(m,H); q=curva([(0,.80,-.33),(0,.655,-.245),(0,.55,-.06),(0,.565,.14)],18); cn.p('lataria',Vol(tubo(q,raios([.052,.070,.078,.060],18)),A).u(elip((0,.565,.20),(.112,.075,.24)),.05).u(elip((0,.60,.52),(.080,.050,.25)),.05).u(esp(elip((.092,.50,-.12),(.028,.135,.12),rotX(.5))),.03)); cn.p('plastico',esp(elip((.108,.500,.16),(.016,.072,.115))),'#f4f4ee'); cn.faz()
    quadro_(m,([(0,.66,-.25),(0,.42,-.10),(0,.33,.06),(0,.36,.22),(0,.55,.36)],.020)); motor(m,.0,.300,.80,inc=1.05); escape(m,[(.05,.34,-.20),(.10,.22,-.18),(.115,.195,.02)],((.118,.195,.02),(.140,.255,.68)),.015,.038,capa='#1c1d21')
    balanca(m,zt,rf,.16,.30,(.565,.42,'#1c1d21')); banco(m,[(0,.655,-.02),(0,.660,.20),(0,.690,.42),(0,.695,.58)],[.075,.112,.112,.085],.42); bagageiro(m,.665,.56,.90,.100); traseira(m,.560,.840); piscas(m,.565,.80,.135)
    guidao(m,(0,.875,-.355),.320,.075,.12); farol(m,(0,.895,-.440),.080,corpo='#1c1d21'); m.esfera('lataria',(0,.925,-.40),(.105,.060,.075),A,20,12); piscas(m,.840,-.44,.150); pedais(m,.05,.235); descanso(m,.12)
    # saco de pipoca listrado
    zc=.765; y0=.680; n=20
    for i in range(n):
        a0,a1=i*2*PI/n,(i+1)*2*PI/n; f=lambda a,r:(np.sign(math.cos(a))*abs(math.cos(a))**.55*r,np.sign(math.sin(a))*abs(math.sin(a))**.55*r); p,q=f(a0,.072),f(a1,.072); u,v=f(a0,.102),f(a1,.102); d=.018*(i%2); e=.018*((i+1)%2)
        m.quad('tecido_pop',(p[0],y0,zc-p[1]),(q[0],y0,zc-q[1]),(v[0],y0+.215+e,zc-v[1]),(u[0],y0+.215+d,zc-u[1]),'#ffffff' if i%2 else '#e02a22')
    rg=np.random.default_rng(4)
    for i in range(58):
        a=rg.uniform(0,2*PI); r=.088*math.sqrt(rg.uniform(0,1)); y=y0+.205+.075*(1-(r/.09)**2)+rg.uniform(-.01,.01)
        for k in range(3): d=rg.normal(0,.010,3); m.esfera('ceramica',(math.cos(a)*r+d[0],y+d[1],zc+math.sin(a)*r+d[2]),.0145,'#fff7df' if k else '#ffdf7a',8,6)
def tanque(cn,A,B,y=.77,z=-.10,e=1.0):
    f=Vol(elip((0,y,z),(.128*e,.100*e,.235*e)),A).u(elip((0,y+.035,z-.05),(.105*e,.075*e,.15*e)),.05).i(esp(lambda P:P[:,0]-.118*e),.03).s(esp(elip((.165*e,y-.045,z+.13),(.060,.075,.14))),.03); f.t(lambda P,C:mistura(C,np.tile(lin(B),(len(P),1)),passo(P[:,1]-y-.30*(P[:,2]-z),-.012,-.008)*(1-passo(P[:,1]-y-.30*(P[:,2]-z),.020,.024)))); cn.p('lataria',f)
def m150(m):     # Leque 150: street de entrega, com o leque pintado no baú
    A='#1f64d6'; B='#ffd21a'; rf=.300; zf=-.665; zt=.640; roda(m,zf,rf,.085,None,raiada=False,cor_aro='#23252b'); roda(m,zt,rf,.105,None,raiada=False,cor_aro='#23252b')
    garfo(m,zf,rf,(0,.855,-.395),.080,.021); paralama(m,zf,rf,.62,2.35,.125,A); paralama(m,zt,rf,1.05,2.85,.140,'#1c1d21',mat='plastico')
    cn=Cena(m,H); tanque(cn,A,B,.795,-.115); cn.p('lataria',esp(Vol(caixa((.135,.700,-.235),(.030,.190,.215),.014,rotX(.35)@rotY(.18)),A).s(caixa((.160,.690,-.215),(.030,.070,.10),.01),.008)),None); cn.p('lataria',Vol(elip((0,.755,.60),(.082,.052,.26),rotX(.16)),A).u(esp(elip((.095,.640,.235),(.020,.090,.150))),.02)); cn.faz()
    quadro_(m,([(0,.80,-.37),(0,.50,-.33),(0,.27,-.20),(0,.24,.10),(0,.40,.24),(0,.70,.30)],.022),([(.07,.70,.12),(.09,.70,.40),(.07,.76,.74)],.015),([(-.07,.70,.12),(-.09,.70,.40),(-.07,.76,.74)],.015)); motor(m,-.055,.370,1.0,inc=.22)
    escape(m,[(.04,.60,-.235),(.075,.52,-.330),(.090,.28,-.27),(.115,.215,-.05),(.128,.225,.10)],((.130,.225,.10),(.172,.330,.70)),.019,.047,capa='#1c1d21'); balanca(m,zt,rf,.20,.36,(.700,.46,'#e02a22'))
    banco(m,[(0,.785,.09),(0,.770,.24),(0,.815,.44),(0,.850,.62)],[.082,.128,.112,.080],.40); traseira(m,.735,.875); piscas(m,.745,.83,.140); guidao(m,(0,.955,-.415),.355,.070,.11); piscas(m,.880,-.53,.165)
    cn=Cena(m,H); cn.p('lataria',Vol(elip((0,.915,-.515),(.125,.110,.105)),A).i(lambda P:P[:,2]+.470,.02)); cn.faz(); farol(m,(0,.900,-.600),.076); pedais(m,.10,.300); pedais(m,.40,.420,.155); descanso(m,.14)
    # baú de entrega com um leque de quatro cores
    y0=.905; c=(0,y0+.185,.735); bagageiro(m,.880,.52,.93,.115); cn=Cena(m,H); cn.p('plastico',Vol(caixa(c,(.40,.36,.38),.035),'#23252b').r(lambda P:-.004*passo(-np.abs(P[:,1]-(y0+.285)),-.006,-.002))); cn.faz(); CO=['#e4262c','#ffd21a','#1f64d6','#1fa34a']
    for lado,ex in((1,np.array([1.,0,0])),(-1,None)):
        for s,o,u in(((0),np.array([0,y0+.075,c[2]+.1925]),np.array([1.,0,0])),((1),np.array([.2025,y0+.075,c[2]]),np.array([0,0,-1.])),((-1),np.array([-.2025,y0+.075,c[2]]),np.array([0,0,1.]))):
            if lado<0: continue
            for i in range(8):
                a0,a1=PI*(.08+.84*i/8),PI*(.08+.84*(i+1)/8); g=lambda a,r:o+u*math.cos(a)*r+np.array([0,math.sin(a)*r,0]); P=np.array([[g(a0,.028),g(a0,.150),g(a1,.150)],[g(a0,.028),g(a1,.150),g(a1,.028)]]); m.tris('tecido_pop',P,CO[i%4]); m.tubo('madeira',[g(a0,.02),g(a0,.156)],.0032,'#fbf1d8',5)
def m300(m):     # Barro 300: trilha alta, bico, protetor de mão e lama de ontem
    A='#f26a1b'; B='#fbf6ea'; LA='#6b4426'; rf=.345; zf=-.745; zt=.700; roda(m,zf,rf,.090,None,cravo=True,cor_aro='#23252b'); roda(m,zt,rf*.94,.120,None,cravo=True,cor_aro='#23252b')
    garfo(m,zf,rf,(0,1.050,-.420),.090,.024,sanfona='#1c1d21'); cn=Cena(m,H)
    f=Vol(tubo(curva([(0,.905,-.40),(0,.900,-.60),(0,.850,-.83),(0,.795,-1.0)],14)*[1,1,1],raios([.075,.072,.062,.024],14)),A); g=lambda P:f(P*[.72,1,1]); cn.p('lataria',inter(cheia(g,.007),lambda P:-(P[:,1]-(.905-.02-.20*np.clip(-P[:,2]-.60,0,1)))),A)      # para-lama alto
    tanque(cn,A,B,.945,-.105,1.02); cn.p('lataria',esp(Vol(caixa((.150,.830,-.250),(.028,.235,.270),.013,rotX(.42)@rotY(.20)),B).t(lambda P,C:mistura(C,np.tile(lin(A),(len(P),1)),passo(P[:,2]*.8+P[:,1],.62,.625))))); cn.p('lataria',Vol(elip((0,.945,.68),(.075,.040,.30),rotX(.20)),A).u(esp(elip((.105,.790,.26),(.018,.105,.180))),.02)); cn.faz()
    quadro_(m,([(0,1.0,-.40),(0,.64,-.36),(0,.40,-.24),(0,.36,.10),(0,.55,.24),(0,.86,.30)],.024),([(.07,.86,.10),(.09,.87,.42),(.06,.95,.84)],.016),([(-.07,.86,.10),(-.09,.87,.42),(-.06,.95,.84)],.016)); motor(m,-.055,.500,1.12,inc=.12); m.caixa('metal',(0,.385,-.10),(.22,.014,.30),'#c3c8d0')
    escape(m,[(.05,.76,-.22),(.09,.68,-.34),(.125,.60,-.22),(.135,.62,.05),(.140,.70,.22)],((.140,.70,.22),(.168,.860,.76)),.021,.052,capa='#1c1d21'); balanca(m,zt,rf*.94,.20,.48,(.86,.40,'#ffd21a')); paralama(m,zt,rf*.94,1.35,2.45,.13,'#1c1d21',.075,'plastico')
    banco(m,[(0,.945,.02),(0,.925,.22),(0,.955,.46),(0,.985,.66)],[.070,.112,.105,.070],.40); traseira(m,.905,.955); piscas(m,.915,.90,.135); guidao(m,(0,1.120,-.440),.395,.080,.10,maos=A); piscas(m,1.000,-.56,.165)
    cn=Cena(m,H); cn.p('lataria',Vol(elip((0,1.045,-.545),(.118,.130,.075)),B).u(elip((0,1.16,-.500),(.085,.060,.035),rotX(-.5)),.03,A)); cn.faz(); farol(m,(0,1.030,-.622),.068); pedais(m,.10,.400,.18); descanso(m,.16)
    rg=np.random.default_rng(8)      # respingos de barro
    for i in range(170):
        s=rg.choice((-1,1)); z=rg.uniform(-.40,.75); y=.36+abs(rg.normal(0,.17)); x={0:.125,1:.150,2:.16}[int(rg.integers(3))]; r=rg.uniform(.004,.013)
        if y<.72: m.esfera('casca',(s*x*rg.uniform(.80,.98),y,z),(r*.5,r*rg.uniform(.8,1.5),r),cor(LA,rg.uniform(.8,1.2)),7,5)
if __name__=='__main__':
    q=[a for a in sys.argv[1:] if a.isdigit()] or ['50','100','150','300']
    for n in q: m=Malha(); m.pivos={}; m.no='moto'; globals()['m'+n](m); print(n,m.grava(f'{R}/modelos/moto_{n}.glb'),'triângulos',os.path.getsize(f'{R}/modelos/moto_{n}.glb')//1024,'KB',flush=True)
