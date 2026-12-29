"""Árvores, palmeiras e canteiros. Cada planta tem a versão cheia (de perto, no computador) e a leve (sufixo _l: de longe e no celular)."""
import math,random
import numpy as np
def un(v): v=np.asarray(v,float); return v/max(1e-9,np.linalg.norm(v))
def palma(m,p,a,L,el,larg,n,k=(1,1,1),queda=2.0,tor=0.,V=.34):
    """folha de palmeira em V, arqueada pelo peso, com um pouco de torção"""
    d=np.array([math.cos(a),0,math.sin(a)]); s=np.array([-d[2],0,d[0]]); t=np.linspace(0,1,n+1); e=el-queda*t**1.35; q=[np.array(p,float)]
    for i in range(n): q.append(q[-1]+L/n*(d*math.cos(e[i])+np.array([0,math.sin(e[i]),0])))
    for sg in(-1,1):
        P=[];N=[];U=[];K=[]
        for i in range(n+1):
            c,z=math.cos(tor*t[i]),math.sin(tor*t[i]); cima=np.array([0,1,0])*math.cos(e[i])-d*math.sin(e[i]); lado=s*c+cima*z; cm=cima*c-s*z; w=larg*(1 if i<n else .8); P+=[q[i],q[i]+sg*lado*w-cm*V*w*(1+.6*t[i])]; nn=un(cm+sg*lado*.30+np.array([0,.45,0])); N+=[nn,un(nn+sg*lado*.35)]; U+=[(.5,1-t[i]*.985),(.5+sg*.49,1-t[i]*.985)]; b=.72+.34*t[i]; K+=[(k[0]*b*.92,k[1]*b*.92,k[2]*b*.92,t[i]*.9),(k[0]*b*1.05,k[1]*b*1.05,k[2]*b*1.05,t[i])]
        m.add('folha_palma',np.array(P),np.array(N),np.array(U),np.array(K),np.array([x for i in range(n) for x in((2*i,2*i+1,2*i+3),(2*i,2*i+3,2*i+2))]))
def tufo(m,mat,p,z,q,centro,k,rr,bal=.6,fundo=None):
    """um ramo: quadrado de folhas de frente para z, com a luz acompanhando a forma redonda da copa"""
    z=un(z); x=un(np.cross([0,1,.013],z)); y=np.cross(z,x); an=rr.uniform(0,6.28); X=x*math.cos(an)+y*math.sin(an); Y=np.cross(z,X); P=np.array([p-X*q-Y*q,p+X*q-Y*q,p+X*q+Y*q,p-X*q+Y*q]); N=np.array([un(un(w-centro)*.75+z*.25+[0,.12,0]) for w in P]); m.add(mat,P,N,[(0,1),(1,1),(1,0),(0,0)],np.array([k[0],k[1],k[2],bal]),[0,1,2,0,2,3])
def copa(m,mat,cs,tam,n,rr,k=(1,1,1),dentro=.18,cai=.0,flor=None,pf=0.,de_pe=.55):
    """cs = nuvens de folhas (centro, raio). As de dentro e de baixo ficam na sombra; cai = quanto os ramos pendem"""
    C=np.array([c for c,_ in cs],float); W=np.array([np.prod(r) for _,r in cs]); g=(C*W[:,None]).sum(0)/W.sum(); y0=min(c[1]-r[1] for c,r in cs); y1=max(c[1]+r[1] for c,r in cs); T=sum(max(r)**2 for _,r in cs); alc=max(np.linalg.norm(np.array(c)-g)+max(r) for c,r in cs)
    for c,r in cs:
        c=np.array(c,float); r=np.array(r,float); nn=max(3,int(round(n*max(r)**2/T))); f=rr.uniform(0,6.28); vk=rr.uniform(.93,1.07)
        for i in range(nn):
            u=1-(i+.5)/nn*(1+de_pe); u=max(-.9,min(.98,u+rr.uniform(-.08,.08))); a=f+i*2.39996; s=math.sqrt(1-u*u); d=np.array([s*math.cos(a),u,s*math.sin(a)]); fundo=rr.random()<dentro; p=c+d*r*(rr.uniform(.35,.6) if fundo else rr.uniform(.82,1.04)); z=un(d+np.array([rr.uniform(-.38,.38) for _ in range(3)])+[0,.25,0]); p[1]-=cai*r[1]*s*rr.random()
            h=(p[1]-y0)/(y1-y0); rad=np.linalg.norm(p-g)/alc; b=(.40+.42*h+.30*min(1,rad))*(.70 if fundo else 1)*rr.uniform(.92,1.08)*vk; mt=flor if flor and not fundo and u>-.3 and rr.random()<pf else mat; tufo(m,mt,p,z,tam*rr.uniform(.82,1.2),c*.6+g*.4,(b*k[0],b*k[1],b*k[2]) if mt==mat else (b,b,b),rr)
def tronco(m,h,r,col,cs,g0,rr,n=10,sapopema=0,curva=.12):
    """tronco com raiz alargada e um galho para cada nuvem de folhas"""
    p1=np.array([rr.uniform(-curva,curva),h,rr.uniform(-curva,curva)]); m.tubo('tronco',[(0,-.25,0),(0,.12,0),(p1[0]*.3,h*.35,p1[2]*.3),tuple(p1)],[r*1.75,r*1.28,r,r*.86],col,n)
    for i in range(sapopema): a=i*6.283/sapopema+rr.uniform(-.3,.3); m.tubo('tronco',[(math.cos(a)*r*2.3,-.12,math.sin(a)*r*2.3),(math.cos(a)*r*1.25,.18,math.sin(a)*r*1.25),(math.cos(a)*r*.7,.9,math.sin(a)*r*.7)],[r*.22,r*.40,r*.2],col,5,False)
    for i in range(g0):
        c=np.array(cs[i%len(cs)][0],float); mid=p1+(c-p1)*.5+np.array([0,(c[1]-h)*.10+.1,0]); m.tubo('tronco',[tuple(p1-[0,.25,0]),tuple(mid),tuple(p1+(c-p1)*.96)],[r*.62,r*.34,r*.10],col,max(4,n//2),False)
def nuvens(rr,R,H,y,n,r,rv,topo=1.0):
    """distribui nuvens numa cúpula de raio R e altura H, mais uma no meio"""
    L=[((0,y+H*.62*topo,0),(R*.62,H*.42,R*.62))]
    for i in range(n): a=i*2.39996+rr.uniform(-.25,.25); q=math.sqrt((i+.7)/n); d=R*(1-r/R*.72)*q; h=y+H*(.70*(1-q**2.2)+.16)+rr.uniform(-.06,.06)*H; f=rr.uniform(.85,1.18); L.append(((math.cos(a)*d,h,math.sin(a)*d),(r*f,rv*f,r*f)))
    return L
def monta(prop):
    def par(nome,fn):      # a mesma planta duas vezes: cheia e leve
        prop(nome)(lambda m:fn(m,False)); prop(nome+'_l')(lambda m:fn(m,True))
    def coqueiro(h,incl,sem,nf):
        def f(m,l):
            rr=random.Random(sem); t=np.linspace(0,1,6 if l else 13); xs=incl*t**1.9; an=np.cumsum(np.ones(len(t))); m.tubo('tronco',np.c_[xs,h*t-.1,.4*np.sin(t*2.2)*incl/1.5],.155*(1-.38*t)+.17*np.exp(-t*15)+(0 if l else .010*(an%2)),'#a39079',6 if l else 10); top=np.array([incl,h-.1,.4*math.sin(2.2)*incl/1.5]); N=13 if l else nf
            for i in range(N): q=i/N; el=1.22-1.75*q+rr.uniform(-.12,.12); vk=rr.uniform(.88,1.10); palma(m,top+[0,.10-.16*q,0],i*2.39996+rr.uniform(-.15,.15),rr.uniform(3.2,3.9)*(.86+.14*min(1,q*3)),el,.80 if l else .70,4 if l else 7,(vk*(1.05 if q<.2 else 1),vk,vk*.95),1.35+.55*rr.random()+.4*(1-q),rr.uniform(-.5,.5))
            if l: return
            for i in range(3): palma(m,top-[0,.22,0],i*2.1+.7,rr.uniform(2.3,2.8),-1.05,.42,4,(1.5,.92,.55),.55,.3)      # folhas secas penduradas
            for i in range(9): a=i*2.4; q=.17+.10*(i%3); m.esfera('plastico',top+[math.cos(a)*q*1.35,-.20-.13*(i%3),math.sin(a)*q*1.35],(.125,.155,.125),['#6f9a35','#86a83c','#b5893f'][i%3 if i%4 else 0],8,6)
        return f
    par('coqueiro',coqueiro(8.8,1.5,4,26)); par('coqueiro_b',coqueiro(10.8,2.7,14,24)); par('coqueiro_c',coqueiro(6.6,.6,24,24))
    def imperial(m,l):
        rr=random.Random(5); m.torno('tronco',[(.62,-.2),(.50,.15),(.43,.9),(.33,2.2),(.35,5),(.39,8),(.31,12.2),(.25,14)] if l else [(.66,-.2),(.60,.06),(.50,.22),(.45,.9),(.35,2.0),(.33,3.4),(.35,5),(.385,7.2),(.39,8.4),(.36,10.4),(.31,12.2),(.27,13.4),(.25,14)],(0,0,0),'#cbc6ba',9 if l else 18); m.torno('plastico',[(.25,0),(.31,.35),(.24,1.5),(.13,2.5)],(0,14,0),'#7d9d55',8 if l else 14); N=11 if l else 21
        for i in range(N): q=i/N; vk=rr.uniform(.86,1.08); palma(m,(0,16.25-.15*q,0),i*2.39996,rr.uniform(3.5,4.2),1.30-1.45*q+rr.uniform(-.08,.08),.86 if l else .74,4 if l else 7,(vk,vk,vk),1.35+.5*(1-q),rr.uniform(-.7,.7),.22)
        if not l:
            for i in range(4): a=i*1.57+.4; m.tubo('palha',[(math.cos(a)*.24,14.05,math.sin(a)*.24),(math.cos(a)*.55,13.75,math.sin(a)*.55),(math.cos(a)*.75,13.05,math.sin(a)*.75)],[.05,.09,.03],'#b9a65c',5,False)
    par('imperial',imperial)
    def arvore(sem,R,H,y,mat,n,tam,k,h,r,col,**kw):
        nl=kw.pop('nl',34); sap=kw.pop('sap',0); nv=kw.pop('nv',9)
        def f(m,l):
            rr=random.Random(sem); cs=nuvens(rr,R,H,y,4 if l else nv,R*(.62 if l else .44),H*(.40 if l else .30)); tronco(m,h,r,col,cs[1:] if not l else cs,3 if l else min(7,nv),rr,6 if l else 11,0 if l else sap); copa(m,mat,cs,tam*(1.62 if l else 1),nl if l else n,rr,k,dentro=.10 if l else .20,**({**kw,'flor':kw.get('flor'),'pf':kw.get('pf',0.)}))
        return f
    par('arvore',arvore(11,2.75,3.0,3.0,'folha_tufo',190,.74,(1.0,1.04,.92),2.7,.23,'#8a7a66'))                          # oitizeiro: copa redonda e fechada
    par('mangueira',arvore(12,4.4,5.2,3.1,'folha_tufo',300,1.02,(.80,.92,.84),2.9,.42,'#6a5c4c',nl=44,sap=5,nv=12))     # mangueira velha: larga, escura, quase sem ver o céu
    par('ficus',arvore(15,3.6,2.9,3.0,'folha_tufo',240,.70,(.92,1.02,.80),2.6,.40,'#958a7c',nl=38,sap=6,nv=11,cai=.5))
    def castanhola(m,l):      # amendoeira-da-praia: galhos em andares, folhas largas que avermelham
        rr=random.Random(16); cs=[]; 
        for a_,(y,R,n) in enumerate(((3.5,3.0,6),(4.7,2.3,5),(5.8,1.4,3))):
            for i in range(n if not l else max(2,n//2)): a=i*6.283/(n if not l else max(2,n//2))+a_*.7+rr.uniform(-.2,.2); cs.append(((math.cos(a)*R*.68,y+rr.uniform(-.1,.1),math.sin(a)*R*.68),(R*.46*(1.35 if l else 1),.42,R*.46*(1.35 if l else 1))))
        tronco(m,5.9,.19,'#85766a',[((0,6.3,0),(1,1,1))],1,rr,6 if l else 10,curva=.08)
        if not l:
            for c,_ in cs: m.tubo('tronco',[(0,c[1]-.35,0),(c[0]*.5,c[1]-.18,c[2]*.5),(c[0],c[1]-.06,c[2])],[.085,.06,.025],'#85766a',5,False)
        copa(m,'folha_larga',cs,1.18 if l else .78,36 if l else 170,rr,(1,1,1),dentro=.05,de_pe=.25)
    par('castanhola',castanhola)
    def flamboyant(m,l):      # copa aberta em guarda-chuva, folha miúda, coroa vermelha
        rr=random.Random(17); cs=[((0,5.0,0),(1.5,.7,1.5))]
        for i in range(5 if l else 10): a=i*2.39996; q=math.sqrt((i+.8)/(5 if l else 10)); cs.append(((math.cos(a)*3.1*q,5.1-1.15*q*q+rr.uniform(-.12,.12),math.sin(a)*3.1*q),(1.5 if l else 1.15,.55,1.5 if l else 1.15)))
        tronco(m,2.3,.27,'#8f8272',cs[1:],3 if l else 8,rr,6 if l else 11,0 if l else 4); copa(m,'folha_miuda',cs,1.35 if l else .85,40 if l else 190,rr,(1.02,1.05,.9),dentro=.12,cai=.6,flor='folha_flama',pf=.42,de_pe=.30)
    par('flamboyant',flamboyant)
    # ---- canteiros: arbusto podado, moita florida, touceira de folha larga e bromélias ----
    @prop('arbusto_0')
    def _(m): rr=random.Random(30); copa(m,'folha_tufo',[((0,.34,0),(.42,.34,.42)),((.30,.26,.18),(.28,.25,.28)),((-.27,.24,-.20),(.28,.24,.28))],.27,30,rr,(1.02,1.08,.86),dentro=.1,de_pe=.35)
    @prop('arbusto_1')
    def _(m): rr=random.Random(31); copa(m,'folha_tufo',[((0,.42,0),(.40,.42,.40)),((.28,.30,-.22),(.30,.29,.30)),((-.30,.32,.15),(.30,.30,.30))],.29,32,rr,(.95,1.02,.84),dentro=.05,flor='folha_flor',pf=.62,de_pe=.35)
    @prop('arbusto_2')
    def _(m):
        rr=random.Random(32)
        for i in range(13): a=i*2.39996; palma(m,(math.cos(a)*.06,.02,math.sin(a)*.06),a,rr.uniform(.7,1.05),1.35-.07*i,.17,4,(1.05,1.1,.9),1.5,rr.uniform(-.4,.4),.25)
        for i in range(4): a=i*1.7; p=np.array([math.cos(a)*.20,.62+.07*i,math.sin(a)*.20]); tufo(m,'folha_flama',p,[math.cos(a),1.1,math.sin(a)],.13,p-[0,.2,0],(1,1,1),rr)
