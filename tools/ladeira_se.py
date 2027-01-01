"""Pista "Ladeira da Sé" (Olinda): altura medida da rua, casario levantado casa por casa, marcos, placas de ladeira e o mobiliário da cidade.
As casas vêm de tools/fontes/ladeira_se_casas.txt (formato em casario.py). O `s` das tabelas é o metro da rota antes do desvio (rotas.rota()['sref'])."""
import math, os, random, numpy as np, shapely
from shapely.geometry import Polygon, Point, LineString, box
from scipy.ndimage import gaussian_filter1d, map_coordinates
from scipy.spatial import cKDTree
from malha import *
import casario
K='ladeira_se'; CALC=1.5; VOLTA=2752.68
TAB=os.path.join(os.path.dirname(os.path.abspath(__file__)),'fontes','ladeira_se_casas.txt')
# Altura da rua (m acima do mar) por metro da rota.
# Medido nas fotos de rua, por reconstrução em 3D: o Carmo (76–246, quase plano), o Alto da Sé (664–950), a Misericórdia (996–1166: 28 m em 160 m, 22 a 24%) e a 15 de Novembro (1608–1792: 18 m em 184 m).
# A altitude gravada pelos celulares confere com isso no Carmo, no Alto da Sé, na Ribeira e na avenida, que sobe 5 m perto do Carmo.
# A lombada da Igreja de São Pedro (250–333: sobe 3 m e desce outro tanto) vem do chão visto contra as janelas das casas e da altura das câmeras: margem de 0,5 m.
# O vale dos Quatro Cantos (1156–1458) foi lido numa foto que olha da Ribeira para a Misericórdia: a rua desce uns 7 m do mercado até a esquina, mais forte logo depois do sobrado creme (13%), com margem de 1,5 m.
# A ladeira da Sé (410–655: 39 m em 245 m, até 19%) segue a forma do mapa de alturas de satélite, presa às alturas medidas nas duas pontas: é estimativa.
PERFIL=[(0,10.6),(20,11.6),(40,12.4),(64,13.0),(76,13.1),(124,13.3),(168,13.6),(212,14.1),(242,14.6),(250,15.0),(262,15.3),(276,16.5),(290,17.6),(298,17.9),(304,17.8),(314,16.8),(324,15.7),(333,15.0),(340,14.9),(380,14.5),(410,14.4),(425,14.7),(440,15.8),(460,18.8),(480,22.6),(500,26.5),(520,30.4),(540,34.2),
 (560,38.0),(580,41.7),(600,45.3),(620,48.6),(636,50.9),(650,52.6),(660,53.5),(670,53.8),(690,54.2),(700,54.6),(710,55.1),(720,55.5),(740,55.9),(770,56.5),(800,56.9),(840,57.3),(870,57.1),(900,56.8),(930,56.4),(950,56.0),
 (990,55.8),(996,55.7),(1001,55.5),(1006,55.0),(1016,52.6),(1026,49.6),(1036,46.9),(1046,44.4),(1056,42.3),(1066,39.8),(1076,37.7),(1086,35.5),(1096,33.5),(1106,32.1),(1116,30.9),(1126,30.1),(1136,29.6),(1146,28.7),(1156,27.6),
 (1166,26.7),(1174,26.5),(1184,26.8),(1195,27.4),(1210,28.4),(1224,29.7),(1236,31.1),(1248,32.6),(1258,33.4),(1270,33.8),(1285,33.9),(1310,33.6),(1340,32.5),(1370,31.2),(1400,29.7),(1430,28.0),(1458,26.8),(1504,26.4),(1548,25.4),(1588,23.5),(1608,21.9),(1628,19.3),(1648,16.6),(1668,13.9),(1688,11.4),(1708,9.1),(1730,7.2),(1750,5.6),(1772,4.5),
 (1792,3.5),(1830,3.3),(1958,3.4),(2100,3.5),(2300,3.6),(2440,3.7),(2500,4.2),(2550,5.6),(2600,6.9),(2644,8.0),(2676,8.6),(2710,9.5)]
sm=lambda e0,e1,x:(lambda t:t*t*(3-2*t))(np.clip((x-e0)/(e1-e0),0,1))
def perfil(sref):
    s,h=map(list,zip(*PERFIL)); return gaussian_filter1d(np.interp(sref,s+[VOLTA],h+[h[0]]),1.8,mode='wrap')
def corrige(base,C,yt,lim,passo=6.):
    """o mapa de alturas traz telhados e copas junto: encosta o terreno na altura medida da rua e desfaz a diferença longe dela"""
    x0,z0,x1,z1=lim.bounds; X_,Z_=np.meshgrid(np.arange(x0-20,x1+20+passo,passo),np.arange(z0-20,z1+20+passo,passo)); Q=C[::4]; c=(yt-base(C[:,0],C[:,1]))[::4]; P=np.c_[X_.ravel(),Z_.ravel()]; out=np.empty(len(P))
    for a in range(0,len(P),20000):
        d2=((P[a:a+20000,None,:]-Q[None])**2).sum(-1); w=1/(d2+15.**2)**1.6; out[a:a+20000]=(w*c).sum(1)/w.sum(1)*(1-sm(90,420,np.sqrt(d2.min(1))))
    g=out.reshape(X_.shape)
    def nova(x,z): x=np.asarray(x,float); z=np.asarray(z,float); return base(x,z)+map_coordinates(g,[(z-(z0-20))/passo,(x-(x0-20))/passo],order=1,mode='nearest')
    return nova
def baixada(G):
    """a parte baixa, onde as ruas são de asfalto e o chão entre as casas é cimentado: em volta da Joaquim Nabuco e da Sigismundo Gonçalves"""
    s=G['R']['sref']; q=(s>1815)&(s<2650); return LineString(G['C'][q]).buffer(150,cap_style='flat').buffer(0)
def bananeira(m,y,rg,tras):
    """touceira de três pés atrás do muro: caule grosso de bainhas, folhas largas e rasgadas que passam por cima da rua e umas secas penduradas. tras = para longe da rua"""
    u=rg.uniform; lado=np.array([-tras[1],tras[0]])
    def folha(o,az,L,e0,cai,w0,c0,c1):
        d=np.array([math.cos(az),0.,math.sin(az)]); l=np.array([-d[2],0.,d[0]]); n=7; q=[np.array(o,float)]; E=[e0-cai*(i/n)**1.3 for i in range(n+1)]
        for i in range(n): q.append(q[-1]+L/n*(d*math.cos(E[i])+np.array([0,math.sin(E[i]),0])))
        W=[.05,.10,.72,.97,1.,.94,.72,.10]
        for sg in(-1,1):
            P=[]; N=[]; U=[]; K=[]
            for i in range(n+1):
                cima=np.array([0,1.,0])*math.cos(E[i])-d*math.sin(E[i]); w=w0*W[i]*(1 if i<2 else u(.86,1.05)); P+=[q[i],q[i]+l*sg*w-cima*w*.34]; N+=[cima,cima+l*sg*.45]; U+=[(0,i*.3),(w,i*.3)]; K+=[cor(c0),cor(c1,u(.86,1.08))]
            I=[x for i in range(n) for x in((2*i,2*i+1,2*i+3),(2*i,2*i+3,2*i+2))]; m.add('tecido',P,N,U,K,I if sg<0 else [t[::-1] for t in I])
    for k in(-1,0,1):
        b=lado*(k*.8+u(-.25,.25))+tras*u(0,.5); h=u(1.9,2.8); o=(float(b[0]),y,float(b[1])); t=(o[0]+u(-.12,.12),y+h,o[2]+u(-.12,.12)); m.tubo('tecido',[(o[0],y-.2,o[2]),((o[0]+t[0])/2,y+h*.5,(o[2]+t[2])/2),t],.11,rg.choice(['#8d9a58','#7f8c4c','#99905a']),7); a0=u(0,6.28)
        rua=math.atan2(-tras[1],-tras[0])
        for i in range(7): v=i<2; folha((t[0],t[1]-.08,t[2]),rua+u(-.9,.9) if v else a0+i*2.4,u(2.2,2.7) if v else u(1.6,2.2),u(.7,1.) if v else u(.95,1.35),u(2.1,2.6) if v else u(1.5,2.2),u(.24,.31),'#86ab4a',rg.choice(['#37702a','#447d2f','#528a35']))
        for i in range(3): folha((t[0],t[1]-.25,t[2]),rua+u(-1.3,1.3),u(1.3,1.9),u(.1,.5),u(1.9,2.3),u(.12,.18),'#a07f4e',rg.choice(['#7c5f38','#6b5030']))
class Casas:
    """põe cada linha da tabela na linha das fachadas, encostada na calçada"""
    def __init__(s,G,t=None):
        """t: em outra pista, o trecho de rua em comum (de trechos()); sem ele, a volta inteira"""
        s.G=G; s.t=t; C,NR,hw,yt=G['C'],G['NR'],G['hw'],G['yt']; k=1. if t is None else t['mao']; f=(hw+G['CALC']+.06)[:,None]*k; fecha=(lambda a:np.concatenate([a,a[:1]])) if t is None else (lambda a:a[t['i']])
        s.sref=np.r_[G['R']['sref'],VOLTA] if t is None else t['s']; s.lin=dict(d=fecha(C+NR*f),e=fecha(C-NR*f)); s.fora=dict(d=fecha(NR*k),e=fecha(-NR*k)); s.y=fecha(yt)+.17; s.itens=[]
        for d in casario.tabela(TAB):
            if t is not None and not t['s'][0]+1<=min(d['s0'],d['s1'])<=max(d['s0'],d['s1'])<=t['s'][-1]-1: continue
            A,B=(d['s1'],d['s0']) if d['lado']=='d' else (d['s0'],d['s1']); d['a'],d['b']=s.pt(d['lado'],A),s.pt(d['lado'],B); d['ya'],d['yb']=s.alt(A),s.alt(B); d['ym']=s.alt((A+B)/2); e=d['b']-d['a']; d['L']=float(math.hypot(*e)); d['e']=e/max(d['L'],1e-6)
            v=s.pt(d['lado'],(A+B)/2,s.fora); w=np.array([-d['e'][1],d['e'][0]]); d['tras']=w if w@v>0 else -w
            if 'ab' in d:      # as duas pontas no mapa, da esquerda para a direita de quem olha; o chão é o do terreno e o metro de cada vão conta da ponta esquerda
                q=np.array([float(v) for v in d['ab'].split(',')]).reshape(2,2)+(0. if t is None else t['d']); d['a'],d['b']=q; e=q[1]-q[0]; d['L']=float(math.hypot(*e)); d['e']=e/d['L']; d['tras']=np.array([d['e'][1],-d['e'][0]]); d['ya'],d['yb']=(float(G['H'](*t)) for t in q); d['ym']=(d['ya']+d['yb'])/2
            if d['tipo'] in('casa','muro') and d.get('recuo'): d['a']=d['a']+d['tras']*float(d['recuo']); d['b']=d['b']+d['tras']*float(d['recuo'])      # atrás da linha das outras
            D=float(d.get('fundo',9.5)) if d['tipo']=='casa' else .3 if d['tipo']=='muro' else float(d.get('fundo',0)); d['D']=D
            d['pol']=Polygon([d['a'],d['b'],d['b']+d['tras']*D,d['a']+d['tras']*D]) if D>0 else None
            if t is not None and G['corr'].buffer(-.5).intersects(d['pol'] if d['pol'] is not None else Point((d['a']+d['b'])/2+d['tras']*float(d.get('recuo',0)))): continue      # na ponta do trecho as duas ruas se separam, e a casa de lá ficaria no meio da pista daqui
            s.itens.append(d)
        s.vazio=shapely.union_all([d['pol'].buffer(.25,join_style='mitre') for d in s.itens if d['tipo'] in('casa','marco') and d['pol'] is not None] or [Polygon()])
    def _i(s,m): i=float(np.interp(m%VOLTA,s.sref,np.arange(len(s.sref)))); a=min(int(i),len(s.sref)-2); return a,i-a
    def pt(s,lado,m,L=None): a,t=s._i(m); q=(L or s.lin)[lado]; return q[a]*(1-t)+q[a+1]*t
    def alt(s,m): a,t=s._i(m); return float(s.y[a]*(1-t)+s.y[a+1]*t)
    def ergue(s):
        G=s.G; m=G['m']; H=G['H']; inst=G['inst']; cont=dict(casa=0,muro=0)
        for d in s.itens:
            rg=random.Random(int(d['s0']*10)+(7 if d['lado']=='d' else 0)); m.no=f"predio_{'' if s.t is None else 'v'}{d['lado']}{int(d['s0']//40)}"
            if d['tipo']=='coisa': s.coisa(d,rg); continue
            if d['tipo'] in('vao','marco'): continue
            fundo=np.array([d['a'],d['b'],d['a']+d['tras']*d['D'],d['b']+d['tras']*d['D']]); yb=max(-16.,min(-.8,float(H(fundo[:,0],fundo[:,1]).min())-d['ym']-.6)); XS=(lambda q:(q,d['ya']+(d['yb']-d['ya'])*q/d['L']-d['ym'])) if 'ab' in d else lambda q:(float((s.pt(d['lado'],q)-d['a'])@d['e']),s.alt(q)-d['ym']); rua=(d['ya']-d['ym'],d['yb']-d['ym'])
            with G['na_aresta'](m,d['a'],d['b'],d['ym']):
                if d['tipo']=='casa': casario.casa(m,d,d['L'],rua,XS,rg,yb); G['ALTOS'].append((d['pol'],d['ym']+float(d.get('h',5))+.6))
                else: casario.muro(m,d,d['L'],rua,XS,rg,yb)
            cont[d['tipo']]+=1; G['finais'].append(d['pol'].buffer(.1))
            if d['tipo']=='muro' and d.get('verde'): s.verde(d,rg)
            if d['tipo']=='casa':      # gente nas sacadas
                an=math.atan2(-d['tras'][0],-d['tras'][1])
                for v in d['vaos']:
                    if 's' in v['m'] and rg.random()<.30: x,yr=XS(v['s']); p=d['a']+d['e']*x-d['tras']*.30; G['VARD'].append([p[0],d['ym']+yr+v['y0']-float(d.get('p',0))+.05,p[1],an,max(.1,v['w']/2-.25)])
        print('casario',cont,flush=True)
    def planta(s,t,p,esc,rg,dy=0.): s.G['inst'].append([t,float(p[0]),float(p[1]),float(s.G['H'](*p))+dy,esc,rg.uniform(0,6.28)])
    def verde(s,d,rg):
        """copas e trepadeiras que passam por cima do muro"""
        t=d['verde']; passo=dict(arv=6.5,pal=6.,mato=1.7,bug=2.6)[t]; k=max(1,int(d['L']/passo))
        for i in range(k):
            x=(i+.5+rg.uniform(-.25,.25))*d['L']/k; p=lambda r:d['a']+d['e']*x+d['tras']*r
            if t=='arv': s.planta(rg.choice(['arvore','mangueira','arvore']),p(rg.uniform(3.,5.)),rg.uniform(.62,.9),rg)
            elif t=='pal': s.planta(rg.choice(['coqueiro','coqueiro','imperial']),p(rg.uniform(1.6,3.6)),rg.uniform(.7,.95),rg)
            elif t=='mato': s.planta(f'arbusto_{rg.randint(0,2)}',p(rg.uniform(.7,1.3)),rg.uniform(1.5,2.4),rg)
            else: s.bougainville(p(.45),d['ym']+float(d.get('h',2.4))-float(d.get('p',0))+(x/d['L']-.5)*(d['yb']-d['ya']),d,rg)
    def bougainville(s,p,y,d,rg,pe=None,solta=False):
        """a florada lá no alto; pe: altura do chão, para sair dele um caule encostado na parede ou, se estiver solta, três troncos e folhagem até embaixo"""
        import vegetacao
        m=s.G['m']; q=-d['tras']; cs=[((q[0]*(.25+.25*i)+d['e'][0]*rg.uniform(-.7,.7),y-.15-.42*i*rg.uniform(.6,1.2),q[1]*(.25+.25*i)+d['e'][1]*rg.uniform(-.7,.7)),(.75,.42,.75)) for i in range(3)]+[((0,y+.35,0),(1.,.5,1.))]; n=34; h=0. if pe is None else y-pe
        with m.com(None,(float(p[0]),0,float(p[1]))):
            if h>1. and solta:
                a0=rg.uniform(0,6.28); ro=lambda i,r,f:(math.cos(a0+i*2.1)*r,pe+h*f,math.sin(a0+i*2.1)*r)
                for i in range(3): m.tubo('tronco',[ro(i,.06,-.05),ro(i,.20,.40),ro(i,.55,.92)],[.10,.07,.035],'#8a7660',6,False)
                cs+=[(ro(i,.75,f),(.95,.62,.95)) for i,f in((0,.84),(1,.72),(2,.60),(3,.46))]; n=84
            elif h>1.:
                f=d['e']*rg.uniform(-.25,.25); m.tubo('tronco',[(q[0]*.26,pe-.1,q[1]*.26),(q[0]*.22+f[0],pe+h*.5,q[1]*.22+f[1]),(q[0]*.24,y-.1,q[1]*.24)],[.05,.04,.025],'#8a7660',5,False); cs+=[((q[0]*.30+f[0]*k,pe+h*k,q[1]*.30+f[1]*k),(.34,.30,.22)) for k in(.55,.78)]; n=44
            vegetacao.copa(m,'folha_tufo',cs,.42,n,rg,(1,1,.9),dentro=.05,flor='folha_flor',pf=.8,de_pe=.2)
    def coisa(s,d,rg):
        t=d['nome']; r=float(d.get('recuo',1.)); r=max(r,.9 if 'cor' in d else r) if t=='barraca' else r; c=(d['a']+d['b'])/2+d['tras']*r; G=s.G; alt=float(d.get('alt',0))
        PL=dict(arvore=('arvore',7.5),mangueira=('mangueira',8.),ficus=('ficus',8.),castanhola=('castanhola',7.),flamboyant=('flamboyant',6.),imperial=('imperial',13.),coqueiro=('coqueiro',9.))
        if t in PL and r>15 and G['MK'].visao.contains(Point(c)): return      # taparia a vista de um marco
        if t in PL: k,h=PL[t]; s.planta(k,c,min(1.5,max(.5,alt/h)) if alt else rg.uniform(.8,1.1),rg)
        elif t=='arbusto': s.planta(f'arbusto_{rg.randint(0,2)}',c,rg.uniform(1.2,2.),rg)
        elif t=='bougainville': pe=float(G['H'](*c)); dentro=any(o['tipo']=='casa' and o['pol'].contains(Point(c)) for o in s.itens); s.bougainville(c,pe+(alt or 2.2),d,rg,None if dentro else pe,r>=1)      # a que nasce no quintal de uma casa só aparece por cima do telhado
        elif t in('banco','lixeira','orelhao','quiosque'): G['inst'].append([t,float(c[0]),float(c[1]),float(G['H'](*c))+.1,1.,math.atan2(-d['tras'][0],-d['tras'][1])])
        elif t=='barraca': import barracas; G['inst'].append([barracas.qual(d['cor'],rg) if 'cor' in d else rg.choice(['coco','queijo','milho','sorvete']),float(c[0]),float(c[1]),float(G['H'](*c))+.1,1.,math.atan2(-d['tras'][0],-d['tras'][1])+rg.uniform(-.12,.12)])      # com cor: as da feira e as de tapioca
        elif t=='lampiao' and d['s0']<1810: G['inst'].append(['poste_colonial',float(c[0]),float(c[1]),float(G['H'](*c)),1.,math.atan2(-d['tras'][0],-d['tras'][1])])
        elif t in('jarro_amarelo','lampiao'):
            y=float(G['H'](*c))+.12; G['inst'].append(['jarro_amarelo' if t=='jarro_amarelo' else 'poste_duplo',float(c[0]),float(c[1]),y,1.,math.atan2(-d['tras'][0],-d['tras'][1])+math.pi/2*(t=='lampiao')])
            if t=='jarro_amarelo': G['inst'].append([f'arbusto_{rg.randint(0,2)}',float(c[0]),float(c[1]),y+.95,rg.uniform(.5,.8),rg.uniform(0,6.28)])
        elif t in('pandano','bananeira'):      # pandano: moita de folhas compridas que despenca por cima do muro; bananeira: touceira de três pés
            import vegetacao
            m=G['m']; y=float(G['H'](*c))+alt; u=lambda a,b:rg.uniform(a,b)
            with m.com(None,(float(c[0]),0,float(c[1]))):
                if t=='pandano':
                    for _ in range(8):
                        a=u(0,6.28); k=u(.1,1.1); o=(math.cos(a)*k,y+u(-.5,1.2),math.sin(a)*k)
                        for b in range(9): vegetacao.palma(m,o,b*6.283/9+u(-.2,.2),u(1.1,1.7),u(.6,1.3),.10,4,(.78,.96,.60),queda=u(2.2,3.))
                else: bananeira(m,y,rg,np.asarray(d['tras'],float))
        elif t=='frade':      # os marcos de pedra caiada que guardam a calçada; n=quantos
            k=int(float(d.get('n',1)))
            for i in range(k): q=s.pt(d['lado'],d['s0']+(d['s1']-d['s0'])*(i/(k-1) if k>1 else .5))+d['tras']*r; G['m'].torno('reboco',[(.11,-.3),(.105,.5),(.07,.62),(0,.66)],(float(q[0]),float(G['H'](*q))+.12,float(q[1])),'#e9e5d8',7)
        elif t=='placa':      # placa marrom de atrativo turístico, em dois postes
            from marcos import texto
            m=G['m']; h=alt or 3.2; an=math.atan2(-d['tras'][0],-d['tras'][1]); cr=casario.hexa(d.get('cor','5a3a34'))
            with m.com(rotY(an),(float(c[0]),float(G['H'](*c))+.1,float(c[1]))):
                for x in(-.55,.55): m.tubo('metal',[(x,-.4,-.05),(x,h,-.05)],.036,'#b9bfc2',8,True)
                m.caixa('plastico',(0,h-.45,0),(1.7,.86,.03),cr,faces='xXYyzZ')
                L_=d.get('txt','').replace('_',' ').split('/')      # txt=Alto_da_Sé/Mirante
                for k,l in enumerate(L_):
                    with m.com(np.eye(3),(0,h-(.36+.34*k if len(L_)>1 else .53),.018)): texto(m,'plastico',l,min(.17,2.45/max(1,len(l))),.004,'#f4f1ea')
        elif t=='poste': G['inst'].append(['poste' if d['s0']<1810 else 'poste_colonial',float(c[0]),float(c[1]),float(G['H'](*c)),1.,math.atan2(-d['tras'][0],-d['tras'][1])])
# ------------------------------------------------------------------ marcos com modelo próprio (marcos_olinda.py), no lugar e na direção do mapa
# p: meio da fachada e n: para onde ela olha, em metros da pista; L, D: frente e fundo (ou x0 e x1, quando a frente não é simétrica); z1: quanto avança para a rua (zp: até onde vai o chão nivelado, se for menos); rec: para que lado recua se encostar na pista;
# plato: altura do chão, onde o terreno precisa ser nivelado; largo: metros de calçamento na frente; mod: o arquivo do modelo
MARCOS=[
 dict(f='carmo',mod='igrejas_olinda',p=(198.4,74.9),n=(.01,-1.),L=25.7,x0=-17.,x1=13.,D=57.,z1=36.,zp=7.,H=17.,plato=18.,borda=5.,cai=26.,segue=1,arg=dict(portao=True),vis=(-14,0,14,30),nome='Igreja do Carmo',txt='A igreja do alto da escadaria, de frente para a praça.',placa=(204.,30.)),
 dict(f='pedro',mod='igrejas_olinda',p=(-18.9,25.1),n=(.65,-.76),L=13.6,D=44.6,z1=5.4,H=14.,nome='Igreja de São Pedro',txt='Uma torre só, na Praça João Alfredo.'),
 dict(f='se',mod='alto_da_se',p=(186.9,-284.),n=(-.98,.21),L=33.4,x1=22.,D=56.,z1=16.5,H=18.,plato=53.0,borda=9.,cai=22.,largo=24.,nome='Catedral da Sé',txt='A igreja do ponto mais alto da volta, com Recife e o mar no horizonte.'),
 dict(f='caixa_dagua',mod='alto_da_se',p=(113.66,-331.3),n=(.95,.32),rec=(.32,-.95),L=15.2,x1=13.4,D=6.,H=25.,nome="Caixa d'Água da Sé",txt='A lâmina de cobogós que virou mirante, com elevador de vidro.'),
 dict(f='museu',mod='alto_da_se',p=(77.5,-343.2),n=(-.54,.84),L=40.6,D=16.1,H=11.,nome='Museu de Arte Sacra',txt='O casarão das sacadas de treliça, no Alto da Sé.'),
 dict(f='observatorio',mod='alto_da_se',p=(30.2,-348.7),n=(.906,.423),L=8.2,D=8.2,H=13.2,nome='Observatório da Sé',txt='A torrezinha de cúpula prateada, de frente para o casario.'),
 dict(f='misericordia',mod='igrejas_olinda',p=(-126.2,-381.1),n=(.91,.41),L=14.4,quinas=[(-24.3,-11.5),(-24.1,-6.1),(-21.3,-4.),(-18.7,1.4),(-16.5,2.6),(-12.,3.3),(-6.,3.8),(-3.1,3.9),(-3.,.1),(14.,.1)],D=27.1,H=20.3,nome='Igreja da Misericórdia',txt='No alto da ladeira que leva o nome dela. Daqui para a frente, só descida.'),
 dict(f='prefeitura',p=(-140.95,195.5),n=(1.,-.021),L=23.4,D=21.,H=11.5,sy=1.15,fora=[(-141.4,187.6),(-162.4,188.1),(-161.5,223.2),(-140.5,211.6)],nome='Prefeitura de Olinda',txt='O Palácio dos Governadores, na Rua de São Bento.'),
 dict(f='bento',p=(-110.8,344.05),n=(-.261,-.966),L=61.7,D=63.7,H=14.,plato=21.8,borda=7.,cai=24.,fora=[(-136,322),(-117,319),(-113,347),(-131,350),(-137,336)],nome='Mosteiro de São Bento',txt='A igreja de cantaria e volutas que fecha a rua de mesmo nome.',placa=(-118.,322.)),
 dict(f='sebastiao',p=(-301.4,311.4),n=(.43,.90),L=11.2,D=14.9,H=12.,sy=1.1,nome='Igreja de São Sebastião',txt='A igrejinha de uma torre só, no pé da Quinze de Novembro.'),
 dict(f='eufrasio',p=(-276.,408.9),n=(-.910,.415),L=121.3,quinas=[(-62.7,-2.2),(-60.3,.1),(-24.6,-2.),(-24.5,-1.7),(-3.8,.1),(39.8,.1),(44.1,.7),(52.7,-1.1),(60.7,-4.8)],D=24.,H=9.6,largo=15.,nome='Mercado Eufrásio Barbosa',txt='Arcadas, óculos e oitões de frente para o Largo do Varadouro.'),
 dict(f='ribeira',mod='ribeira_olinda',p=(-200.6,-69.88),n=(.97,-.24),L=25.2,D=23.,H=6.,nome='Mercado da Ribeira',txt='Duas galerias de colunas em volta do pátio, hoje com lojas de artesanato.'),
 dict(f='senado',mod='ribeira_olinda',p=(-194.55,-87.5),n=(-.94,.34),L=9.,D=1.6,H=4.6,z1=1.2,nome='Ruínas do Senado',txt='A parede que sobrou do Senado da Câmara, com a estrela de mármore.'),
 dict(f='academia',p=(-98.1,-404.6),n=(.49,.87),L=49.6,D=22.,H=12.,fora=[(-76.,-406.),(-95.,-440.),(-125.,-420.),(-139.,-402.),(-120.,-391.)]),
]
# praças do Alto da Sé: lado, metro inicial e final, fundo a partir do meio da rua e se terminam em parapeito, com a encosta caindo atrás (como nas fotos aéreas)
PRACAS=[('e',672.,828.,23.,True),('e',873.,940.,18.,False),('d',664.,690.,13.,False)]
PISOS=[('e',34.,74.,14.)]      # calçadão da Praça do Carmo
TIRA=[(-41.1,8.2),(51.,-142.9),(121.8,-302.9),(24.,-351.5),(125.,-327.),(138.,-323.),(5.5,-378.5),(1.,-372.),(-6.5,-374.5),(10.,-376.)]      # contornos do mapa que não são casas de dois andares: a varanda do chalé de São Pedro, a coberta ao lado do sobrado rosa da ladeira, o quiosque, o observatório, as lojinhas atrás do muro da caixa d'água e a casa verde (que está na tabela)
# as outras duas pistas que passam pela Cidade Alta usam os mesmos modelos: as Ladeiras cruzam o Alto da Sé e viram na Misericórdia, a Travessia termina nele
SE_LADO=dict(recl=(1,0))      # lá a rua passa ao lado da Sé, e não na frente: se faltar espaço, a igreja sai de lado (recl: direita e frente de quem olha a fachada)
EMPRESTA={'olinda':dict(carmo={},pedro={},se=SE_LADO,caixa_dagua={},museu={},observatorio={},misericordia=dict(quinas=None,x0=-13.9,x1=14.,arg=dict(adro=False,muro=False),recl=(1,-1)),academia={}),
    'travessia':dict(se=SE_LADO,caixa_dagua={},museu={},observatorio={},eufrasio={},carmo=dict(degrau=9.1))}
DEGRAU=dict(se=.4,carmo=6.5)      # quanto o chão nivelado do marco fica acima da rua em frente
def _leva(k):
    """quanto somar a um ponto desta pista para achá-lo no referencial da pista k"""
    import rotas
    a,b=rotas.PISTAS[K]['origem'],rotas.PISTAS[k]['origem']; return np.array([(a[0]-b[0])*111320*math.cos(math.radians(b[1])),-(a[1]-b[1])*110574])
def trechos(k,C):
    """onde a pista k corre pela mesma rua: i, os pontos dela na ordem desta tabela; s, o metro desta tabela em cada um; mao, 1 se as duas vão para o mesmo lado e -1 se vão ao contrário"""
    if k not in EMPRESTA: return []
    import rotas
    A=rotas.rota(K); d=_leva(k); D,j=cKDTree(A['C']+d).query(C); s=A['sref'][j]; perto=D<4; L=[]; a=0
    while a<len(C):
        b=a
        while b+1<len(C) and perto[a] and perto[b+1] and abs(s[b+1]-s[b])<9: b+=1
        if perto[a] and b-a>15:
            i=np.arange(a,b+1); mao=1. if s[b]>s[a] else -1.; i=i[::int(mao)]; q=np.maximum.accumulate(s[i])+np.arange(len(i))*1e-6; L.append(dict(i=i,s=q,mao=mao,d=d)); print(f"trecho em comum: {a*2} a {b*2} m, na tabela {q[0]:.0f} a {q[-1]:.0f}, {'mesma mão' if mao>0 else 'mão contrária'}",flush=True)
        a=b+1
    return L
def empresta(k,C,yt,TC):
    """os marcos desta pista no referencial da pista k, com o chão na altura da rua de lá, os contornos do mapa que não são casas e o metro da tabela em cada ponto de lá (para as praças do Alto da Sé)"""
    d=_leva(k); T=cKDTree(C); L=[]; sref=np.full(len(C),-1e6)
    for t in TC:
        if t['mao']>0: sref[t['i']]=t['s']
    for q in MARCOS:
        if q['f'] not in EMPRESTA[k]: continue
        q=dict(q,**EMPRESTA[k][q['f']]); q['p']=tuple(np.array(q['p'],float)+d)
        if q.get('placa'): q['placa']=tuple(np.array(q['placa'],float)+d)
        if q.get('fora'): q['fora']=[tuple(np.array(v,float)+d) for v in q['fora']]
        if q.get('plato') is not None: q['plato']=float(yt[T.query(q['p'])[1]])+q.get('degrau',DEGRAU[q['f']])
        L.append(q)
    return L,[tuple(np.array(v,float)+d) for v in TIRA],sref
class Marcos:
    def __init__(s,G,itens=None,tira=None,sref=None):
        s.G=G; s.casa=itens is None; s.sref=np.asarray(G['R']['sref']) if s.casa else sref; C,hw,CALC=G['C'],G['hw'],G['CALC']; T=cKDTree(C); s.itens=[]
        for q in (MARCOS if s.casa else itens):
            q=dict(q); n=np.array(q['n'],float); n/=np.hypot(*n); p=np.array(q['p'],float); x0,x1=q.get('x0',-q['L']/2),q.get('x1',q['L']/2); ex=np.array([n[1],-n[0]]); v=np.array(q.get('rec',-n),float) if not q.get('recl') else ex*q['recl'][0]+n*q['recl'][1]; v/=np.hypot(*v); z1=q.get('z1',0.); p0=p; anda=0.; K=q.get('quinas') or [(x0,z1),(x1,z1)]; x0,x1=K[0][0],K[-1][0]      # ex: a direita de quem olha a fachada; quinas: a frente que dobra, em metros do referencial do marco
            for _ in range(6):      # recua até a frente inteira ficar atrás da calçada
                F=np.array([p+ex*(a[0]+(b[0]-a[0])*t)+n*(a[1]+(b[1]-a[1])*t) for a,b in zip(K,K[1:]) for t in np.linspace(0,1,25)]+[p+ex*x-n*z for x,z0 in(K[0],K[-1]) for z in np.linspace(-z0,q['D'],25)]); d,i=T.query(F); f=float((hw[i]+CALC+.12-d).max())
                if f<=0: break
                p=p+v*(f+.02); anda+=f
            q.update(p=p,n=n,ex=ex,pol=Polygon([p+ex*x+n*z for x,z in K]+[p+ex*x1-n*q['D'],p+ex*x0-n*q['D']]).buffer(0),anda=anda); s.itens.append(q)
            if anda>.05: print(f"marco {q['f']}: recuou {anda:.1f} m para sair da rua",flush=True)
            if not s.casa: q['era']=shapely.affinity.translate(q['pol'],*(p0-p)).buffer(1.2,join_style='mitre')      # o lugar de antes do recuo também fica sem casa do mapa
        s.faixas(tira); s.vazio=shapely.union_all([s.praca]+[q['pol'].buffer(1.2,join_style='mitre') for q in s.itens]+[Polygon(q['fora']) for q in s.itens if q.get('fora')]+[q['era'] for q in s.itens if q.get('era')] or [Polygon()])
        s.largo=shapely.union_all([Polygon([q['p']+q['ex']*x+q['n']*z for x,z in((-q['L']/2-1,-.3),(q['L']/2+1,-.3),(q['L']/2+1,q['largo']),(-q['L']/2-1,q['largo']))]) for q in s.itens if q.get('largo')] or [Polygon()])      # calçamento da rua até a porta
        s.visao=[]
        for q in s.itens:
            d,i=T.query(q['p']); n_=len(C)
            if d<150: s.visao.append(shapely.MultiPoint([C[(i+k)%n_] for k in q.get('vis',(-36,-18,0,10))]+[tuple(v) for v in np.asarray(q['pol'].exterior.coords)[:2]]+[tuple(q['p']+q['ex']*x) for x in(-q['L']/2,q['L']/2)]).convex_hull.buffer(1.5))
        s.visao=shapely.union_all(s.visao or [Polygon()])
    def faixas(s,tira=None):
        """contorno das praças e dos calçadões que saem da calçada"""
        G=s.G; C,NR,hw,CALC=G['C'],G['NR'],G['hw'],G['CALC']; k=lambda l:1. if l=='d' else -1.
        def faixa(l,a,b,f): i=np.where((s.sref>=a)&(s.sref<=b))[0]; return Polygon(np.r_[C[i]+NR[i]*k(l)*(hw[i]+CALC-.2)[:,None],(C[i]+NR[i]*k(l)*f)[::-1]]).buffer(0) if len(i)>3 else Polygon()
        s.praca=shapely.union_all([faixa(l,a,b,f) for l,a,b,f,_ in PRACAS]); s.piso=shapely.union_all([s.praca]+[faixa(*q) for q in PISOS]); s.tira=[Point(q) for q in (TIRA if s.casa else tira)]
    def fora(s,p): return any(p.intersects(q.buffer(.6)) for q in s.tira)
    def encosta(s,c):
        """metros atrás do parapeito do mirante, para as casas baixas da encosta; None fora dela"""
        d,i=s.G['tr'].query(c); lat=float((np.asarray(c)-s.G['C'][i])@s.G['NR'][i]); return -lat-23. if lat<-20 and 655<s.sref[i]<950 and d<120 else None
    def mirante(s,h,i,lat,y,d=None):
        """praça plana até o parapeito e, atrás dele, a encosta; d (em outra pista): distância até a rua, para não nivelar o que fica além da ponta do trecho"""
        r=s.sref[i]; e=-lat; D0=23.; u=1. if d is None else 1-sm(5,18,d-np.abs(lat)); a=sm(664,676,r)*(1-sm(826,842,r))*u; cai=h-2.8*(1-sm(D0+3,95.,e))*sm(D0+2,D0+6,e); w=1-sm(D0+2.5,D0+6.5,e); alvo=(y-.02)*w+cai*(1-w); h=np.where(lat<0,h*(1-a)+alvo*a,h)
        a=sm(866,876,r)*(1-sm(936,948,r))*u; w=(1-sm(19.,30.,e))*a*(lat<0); h=h*(1-w)+(y-.02)*w; a=sm(655,664,r)*(1-sm(688,700,r))*u; w=(1-sm(14.,24.,lat))*a*(lat>0); return h*(1-w)+(y-.02)*w
    def parapeito(s):
        """mureta branca do mirante, com pilares, e o muro de arrimo que segura a praça"""
        G=s.G; m=G['m']; C,NR,yt=G['C'],G['NR'],G['yt']; m.no='predio_mirante'; BR='#efece2'; CP='#d8d2c2'
        for l,a,b,f,par in PRACAS:
            if not par: continue
            i=np.where((s.sref>=a)&(s.sref<=b))[0]
            if len(i)<4: continue
            q=C[i]+NR[i]*(1. if l=='d' else -1.)*f; y=yt[i]+.14; q2=q+NR[i]*(1. if l=='d' else -1.)*.28; L=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]
            def pano(A,B,y0,y1,col,mat='reboco',inv=False): P=np.stack([np.c_[A[:,0],y0,A[:,1]],np.c_[B[:,0],y1,B[:,1]]]); m.grade(mat,P,cor(col),np.stack([np.c_[L,-y0],np.c_[L,-y1]]),inv=inv)
            pano(q,q,y-.5,y+.82,BR); pano(q2,q2,y-7.5,y+.82,'#d9d3c4',inv=True); w=.05; o=(q-q2)/.28*w; pano(q+o,q+o,y+.82,y+.92,CP); pano(q+o,q2-o,y+.92,y+.92,CP); pano(q2-o,q2-o,y+.82,y+.92,CP,inv=True)
            for t in np.arange(1.5,L[-1]-1,4.2): j=float(np.interp(t,L,np.arange(len(L)))); k=min(int(j),len(L)-2); u=j-k; p=q[k]*(1-u)+q[k+1]*u; yy=float(y[k]*(1-u)+y[k+1]*u); e=q[k+1]-q[k]; an=math.atan2(-e[1],e[0]); c=p*.5+(q2[k]*(1-u)+q2[k+1]*u)*.5; m.caixa('reboco',(c[0],yy+.28,c[1]),(.42,1.5,.42),BR,an,faces='xXzZ'); m.caixa('reboco',(c[0],yy+1.09,c[1]),(.52,.12,.52),CP,an)
            for z in(0,-1): k=0 if z==0 else len(q)-2; e=q[k+1]-q[k]; m.caixa('reboco',((q[z]+q2[z])[0]/2,y[z]-3.3,(q[z]+q2[z])[1]/2),(.5,8.6,.5),BR,math.atan2(-e[1],e[0]))
            G['finais'].append(LineString(q).buffer(.6))
    def mata(s):
        """o sítio de mangueiras e coqueiros atrás dos muros do lado de cima da Bispo Coutinho"""
        G=s.G; C,NR=G['C'],G['NR']; rg=random.Random(77); O=[]
        for i in np.where((s.sref>690)&(s.sref<1000))[0][::3]:
            for r in np.arange(17.,104.,8.5):
                p=C[i]+NR[i]*(r+rg.uniform(-3.,3.))+G['D'][i]*rg.uniform(-3.,3.); d=float(G['tr'].query(p)[0])
                if d>15 and all(math.hypot(p[0]-q[0],p[1]-q[1])>6.2 for q in O[-60:]) and G['livre'](p,2.2) and rg.random()<.86: O.append((float(p[0]),float(p[1]))); G['inst'].append([rg.choice(['mangueira','arvore','coqueiro','coqueiro_b','mangueira','ficus']),*O[-1],float(G['H'](*p)),rg.uniform(.85,1.35),rg.uniform(0,6.28)])
        print('mata do alto',len(O),'árvores',flush=True)
    def terreno(s,base):
        """nivela o chão em volta dos marcos que pedem"""
        L=[(Polygon([q['p']+q['ex']*x+q['n']*z for x,z in((q.get('x0',-q['L']/2),-q['D']),(q.get('x1',q['L']/2),-q['D']),(q.get('x1',q['L']/2),q.get('zp',q.get('z1',0.))),(q.get('x0',-q['L']/2),q.get('zp',q.get('z1',0.))))]).buffer(q.get('borda',3.)),q['plato'],q.get('cai',18.)) for q in s.itens if q.get('plato') is not None]
        if not L: return base
        def nova(x,z):
            x=np.asarray(x,float); z=np.asarray(z,float); h=base(x,z); P=shapely.points(np.c_[x.ravel(),z.ravel()])
            for g,y,c in L: w=(1-sm(0,c,shapely.distance(g,P))).reshape(h.shape); h=h*(1-w)+y*w
            return h
        return nova
    def ergue(s):
        if not s.itens: return
        import importlib
        G=s.G; m=G['m']; H=G['H']
        for q in s.itens:
            p,n,ex=q['p'],q['n'],q['ex']; F=np.array([p+ex*x+n*.3 for x in np.linspace(-q['L']/2,q['L']/2,9)]); y=q.get('y'); y=float(H(F[:,0],F[:,1]).mean())+q.get('dy',.1) if y is None else y; m.no='predio_marco_'+q['f']
            arg=dict(q.get('arg',{}))
            if q.get('segue'): arg['chao']=lambda x,z,p=p,n=n,ex=ex,y=y: float(np.asarray(H(np.array([p[0]+ex[0]*x+n[0]*z]),np.array([p[1]+ex[1]*x+n[1]*z]))).ravel()[0])-y      # o que desce com o morro (a escadaria) pergunta a altura do chão
            with m.com(np.c_[[ex[0],0,ex[1]],[0,q.get('sy',1.),0],[n[0],0,n[1]]],(p[0],y,p[1])): getattr(importlib.import_module(q.get('mod','marcos_olinda')),q['f'])(m,**arg)
            G['finais'].append(q['pol'].buffer(.5)); G['ALTOS'].append((q['pol'],y+q.get('H',8.)))
            if q.get('nome'): G['marca'](q['nome'],q['txt'],q.get('placa',p+n*2))
        s.parapeito()
        print('marcos',[q['f'] for q in s.itens],flush=True)
# ------------------------------------------------------------------ placas de aclive e declive acentuado (sinais A-20a e A-20b do Contran) com a inclinação medida
AMARELO='#f6b81c'; PRETO='#16130f'
def placa_rampa(m,p,ang,desce,pct):
    """losango amarelo de 0,75 m de lado num poste de 3 m, com o carro na rampa e, embaixo, a plaquinha da inclinação; ang: para onde a frente olha"""
    from marcos import texto
    q=.75/math.sqrt(2); los=lambda r:Polygon([(0,-r),(r,0),(0,r),(-r,0)]).buffer(-.03).buffer(.03)
    with m.com(rotY(ang),p):
        m.tubo("metal",[(0,-.4,-.05),(0,3.0,-.05)],.036,"#b9bfc2",8,True); c=(0,2.72,0)
        m.perfil('metal',los(q),(0,c[1],-.02),(1,0,0),(0,1,0),(0,0,1),.02,'#8d9294'); m.perfil('plastico',los(q-.004),(0,c[1],0),(1,0,0),(0,1,0),(0,0,1),.006,AMARELO); m.perfil('plastico',los(q-.03).difference(los(q-.06)),(0,c[1],.006),(1,0,0),(0,1,0),(0,0,1),.004,PRETO)
        s=-1 if desce else 1; an=math.atan(.42)*s; w=.29      # o desenho exagera a rampa, como na placa de verdade
        ram=Polygon([(-w,-.21),(w,-.21),(w,-.21+(.05+w*.84 if not desce else .05)),(-w,-.21+(.05+w*.84 if desce else .05))]); y0=-.21+.05+w*.42
        car=shapely.union_all([Polygon([(-.155,.05),(.155,.05),(.155,.105),(.095,.115),(.05,.172),(-.075,.172),(-.12,.115),(-.155,.108)]),Point(-.088,.05).buffer(.038),Point(.088,.05).buffer(.038)]).difference(shapely.union_all([Polygon([(-.062,.122),(-.012,.122),(-.012,.157),(-.058,.157)]),Polygon([(.004,.122),(.072,.122),(.04,.157),(.004,.157)])]))
        car=shapely.affinity.translate(shapely.affinity.rotate(car,math.degrees(an),origin=(0,0)),0,y0); dentro=los(q-.085)
        for g in(ram,car):
            g=g.intersection(dentro).buffer(0)
            if not g.is_empty: m.perfil('plastico',g,(0,c[1]+.02,.006),(1,0,0),(0,1,0),(0,0,1),.004,PRETO)
        m.caixa('plastico',(0,1.99,-.004),(.56,.30,.02),AMARELO,faces='xXyYzZ'); m.perfil('plastico',box(-.265,1.855,.265,2.125).difference(box(-.25,1.87,.25,2.11)),(0,0,.007),(1,0,0),(0,1,0),(0,0,1),.004,PRETO)
        with m.com(np.eye(3),(0,1.905,.008)): texto(m,'plastico',f'{pct}%',.165,.004,PRETO)
def rampas(yt,passo,minimo=.055,junta=26.,curto=45.):
    """trechos (i0,i1,desnível,pior inclinação) em que a rua sobe ou desce de verdade, com os respiros curtos no meio emendados"""
    n=len(yt); g=(np.roll(yt,-3)-np.roll(yt,3))/(6*passo); g=gaussian_filter1d(g,2,mode='wrap'); R=[]; i=0
    while i<n:
        if abs(g[i])<minimo: i+=1; continue
        a=i; f=i
        while i<n and (g[i]*g[a]>0 or abs(g[i])<minimo) and i-f<junta/passo:
            if abs(g[i])>=minimo and g[i]*g[a]>0: f=i
            i+=1
        if (f-a)*passo>curto: R.append((a,f,float(yt[f]-yt[a]),float(np.abs(g[a:f+1]).max())*(1 if g[a]>0 else -1)))
        i=f+1
    return R
def placas_de_rampa(G):
    """uma placa de cada lado, uns 30 m antes de cada ladeira, viradas para quem chega; nas longas, mais uma no meio"""
    C,D,NR,hw,yt=G['C'],G['D'],G['NR'],G['hw'],G['yt']; n=len(C); passo=G['L']/n; m=G['m']; m.no='placa_rampa'; k=0
    for a,f,dh,pior in rampas(yt,passo):
        pts=[a-int(30/passo)]+([(a+f)//2] if (f-a)*passo>260 else []); pct=int(round(abs(dh)/((f-a)*passo)*100)); pc=int(round(abs(pior)*100)); print(f'rampa: s {a*passo:.0f} a {f*passo:.0f}, {dh:+.1f} m, média {pct}%, máxima {pc}%',flush=True)
        for i in pts:
            for q in(1,-1): i%=n; p=C[i]+NR[i]*q*(hw[i]+G['CALC']-.24); placa_rampa(m,(float(p[0]),float(yt[i])+.17,float(p[1])),math.atan2(-D[i][0],-D[i][1])-q*.10,dh<0,pc); k+=1
    return k
# ------------------------------------------------------------------ peças soltas da avenida: o jarro de concha amarela e o poste de dois braços do canteiro central
def jarro_amarelo(m):
    """jarro de concreto do canteiro: 1,05 m de altura e 1,2 m de boca, com quatro conchas e a beira em gomos, amarelas"""
    per=[(.40,0),(.41,.10),(.37,.16),(.36,.24),(.40,.42),(.455,.62),(.50,.80),(.525,.88)]; rh=np.array([p[1] for p in per]); rr_=np.array([p[0] for p in per]); R=lambda h:np.interp(h,rh,rr_); CO='#8f918d'; AM_='#f2b51d'
    m.torno('reboco',[(0,0)]+per,(0,0,0),CO,20); m.torno('reboco',[(.525,.88),(.60,.93),(.605,1.03),(.56,1.05),(.52,1.0),(.0,.98)],(0,0,0),AM_,28,duro=40); m.torno('grama',[(.50,1.0),(0,1.03)],(0,0,0),'#8a7a55',14)
    G_=14      # gomos da beira
    for i in range(G_):
        a0=i/G_*math.tau; w=math.tau/G_*.46; T=np.linspace(-1,1,7); top=[(a0+t*w,.95) for t in T]; bai=[(a0+t*w,.95-.12*math.sqrt(max(0,1-t*t))) for t in T]
        P=np.array([[[math.sin(a)*(R(h)+.055+(h-.83)*.35),h,math.cos(a)*(R(h)+.055+(h-.83)*.35)] for a,h in L_] for L_ in(bai,top)]); m.grade('reboco',P,AM_)
    for k in range(4):      # conchas: sete gomos em leque e o pé
        a0=k*math.pi/2+.4
        for j in range(7):
            f=(j-3)/3; an=f*.95; cp=.50-.10*abs(f); pts=[]
            for u in np.linspace(0,1,6):
                w=.028+.075*math.sin(min(1,u*1.12)*math.pi*.62)**1.3*(1 if u<.86 else math.sqrt(max(.02,1-((u-.86)/.14)**2))); L_=[]
                for v in(-1,-.4,.4,1):
                    x=math.sin(an)*u*cp+math.cos(an)*v*w*.62; h=.27+math.cos(an)*u*cp*1.05-math.sin(an)*v*w*.62; h=min(.82,max(.18,h)); r_=R(h)+.012+.03*(1-v*v*.8); a=a0+x/r_; L_.append([math.sin(a)*r_,h,math.cos(a)*r_])
                pts.append(L_)
            m.grade('reboco',np.array(pts),AM_)
        P=np.array([[[math.sin(a0+x/R(h))*(R(h)+.03),h,math.cos(a0+x/R(h))*(R(h)+.03)] for x in np.linspace(-w_,w_,5)] for h,w_ in((.10,.15),(.15,.17),(.20,.10),(.28,.07),(.36,.10))]); m.grade('reboco',P,AM_)
def poste_duplo(m):
    """poste de concreto de 9 m com dois braços, um para cada mão da avenida"""
    m.torno('concreto',[(.17,-.3),(.165,.3),(.13,5.),(.10,9.0),(.0,9.02)],(0,0,0),'#b9b6ae',12)
    for s in(-1,1): m.tubo('metal',[(0,8.75,0),(s*.7,8.92,0),(s*1.75,9.02,0)],.032,'#9aa0a3',7); m.caixa('plastico',(s*2.05,9.03,0),(.66,.09,.24),'#8f9598'); m.caixa('lampada',(s*2.08,8.978,0),(.5,.02,.19),'#fff1d0')
PECAS=dict(jarro_amarelo=jarro_amarelo,poste_duplo=poste_duplo)
if __name__=='__main__':      # python3 tools/ladeira_se.py: grava as peças soltas em modelos/
    for k_,f_ in PECAS.items():
        m_=Malha(); m_.no=k_; f_(m_); print(k_,m_.grava(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'modelos',f'obj_{k_}.glb')),'triângulos')
