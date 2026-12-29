"""Peças da cena viva: objetos que tombam quando o kart bate, bichos, capim e folhas soltas no chão.
O alfa da cor diz ao shader bicho.gdshader o que cada parte faz: 1 e 2 pernas em compasso trocado, 3 rabo, 4 cabeça, 5 asa, 16 corpo."""
import math, random, numpy as np
from malha import *
def q(h,n=16,k=1.0): c=cor(h,k); return (c[0],c[1],c[2],n/16)
def monta(prop,PELE):
    # ---- objetos soltos: a origem fica no meio do corpo, para girar no ar ----
    @prop('solto_cone')
    def _(m):
        m.caixa('plastico',(0,-.36,0),(.44,.05,.44),'#20232a'); L=[(.185,0),(.142,.20),(.118,.31),(.075,.51),(.045,.66),(.028,.70),(0,.70)]; m.torno('plastico',L,(0,-.34,0),'#f2601a',18)
        for a,b in((.20,.31),(.46,.56)):
            r=lambda y:.187-.215*y; m.torno('plastico',[(r(a)+.006,a),(r(b)+.006,b)],(0,-.34,0),'#f7f5ef',18)
    @prop('solto_coco')
    def _(m):
        m.esfera('plastico',(0,0,0),(.17,.20,.17),'#5f9e36',16,12); m.torno('plastico',[(.052,0),(.030,.05),(0,.055)],(0,.18,0),'#a98a4a',9)
        for i in range(3): a=i*2.09; m.esfera('plastico',(math.cos(a)*.045,-.012,math.sin(a)*.045),(.145,.185,.145),'#6fae3f',12,9)
    @prop('solto_caixote')
    def _(m):
        r=random.Random(3); C=['#b98a55','#a87a48','#c79a63']
        for y in(-.17,-.02,.13):
            for s in(-1,1): m.caixa('madeira',(0,y,s*.235),(.66,.115,.022),r.choice(C)); m.caixa('madeira',(s*.32,y,0),(.022,.115,.45),r.choice(C))
        for x in(-.21,0,.21): m.caixa('madeira',(x,-.215,0),(.17,.02,.46),r.choice(C))
        for a in(-1,1):
            for b in(-1,1): m.caixa('madeira',(a*.30,-.02,b*.21),(.045,.42,.045),C[1])
        for i in range(15): m.esfera('plastico',(-.24+(i%5)*.12+r.uniform(-.02,.02),.10+.035*(i%2),-.14+(i//5)*.14),(.075,.065,.062),['#f2a01e','#e8612a','#9cb43a','#f4c430'][i%4],9,7)
    @prop('solto_papelao')
    def _(m):
        m.caixa('concreto',(0,0,0),(.60,.44,.46),'#c49a63'); m.caixa('plastico',(0,.222,0),(.60,.006,.07),'#d9c08c'); m.caixa('plastico',(.0,.05,.232),(.24,.13,.006),'#f4efe2'); m.caixa('plastico',(0,.05,-.232),(.24,.13,.006),'#f4efe2')
        for s in(-1,1):
            with m.com(rotZ(s*-.5),(s*.30,.22,0)): m.caixa('concreto',(s*.11,0,0),(.22,.012,.45),'#b78c56')
    @prop('solto_cadeira')
    def _(m):      # a cadeira de plástico de todo bar
        c='#f4c21a'; m.caixa('plastico',(0,.0,0),(.46,.035,.44),c)
        for a in(-1,1):
            for b in(-1,1): m.tubo('plastico',[(a*.20,.0,b*.19),(a*.24,-.42,b*.24)],[.028,.020],c,8)
            m.tubo('plastico',[(a*.22,.0,.19),(a*.225,.24,.23),(a*.21,.44,.30)],.024,c,8); m.tubo('plastico',[(a*.225,.20,.22),(a*.25,.21,-.05),(a*.225,.0,-.19)],.020,c,7)
        for i in range(5): m.tubo('plastico',[(-.15+i*.075,.02,.21),(-.14+i*.07,.42,.295)],.018,c,6)
        m.tubo('plastico',[(-.22,.43,.295),(0,.50,.31),(.22,.43,.295)],.030,c,8)
    @prop('solto_bola')
    def _(m):
        C=['#e4262c','#ffffff','#1f64d6','#ffffff','#ffc713','#ffffff','#1fa34a','#ffffff']; R=.24
        for g in range(8):
            a=np.linspace(g*math.pi/4,(g+1)*math.pi/4,4); v=np.linspace(-math.pi/2,math.pi/2,11); P=np.array([[(R*math.cos(e)*math.cos(t),R*math.sin(e),R*math.cos(e)*math.sin(t)) for t in a] for e in v]).reshape(-1,3); I=[]
            for i in range(10):
                for j in range(3): k=i*4+j; I+=[(k,k+4,k+5),(k,k+5,k+1)]
            m.add('plastico',P,P/R,P[:,:2],np.tile(cor(C[g]),(len(P),1)),np.array(I))
    @prop('solto_alfaia')
    def _(m):      # tambor do maracatu
        m.torno('madeira',[(.27,-.24),(.275,0),(.27,.24)],(0,0,0),'#8a4a24',20); m.torno('couro',[(.272,.235),(.262,.262),(0,.266)],(0,0,0),'#efe2c4',20); m.torno('couro',[(0,-.266),(.262,-.262),(.272,-.235)],(0,0,0),'#efe2c4',20)
        for y in(-.21,.21): m.torno('plastico',[(.285,y-.03),(.292,y),(.285,y+.03)],(0,0,0),'#e4262c',20)
        P=[(math.cos(i*math.pi/8)*.292,.2 if i%2 else -.2,math.sin(i*math.pi/8)*.292) for i in range(17)]; m.tubo('tecido_pop',P,.010,'#f7f1dc',5,False)
    # ---- bichos ----
    B='bicho'
    @prop('pombo')
    def _(m):      # branco no arquivo; o shader pinta de cinza (pombo) ou deixa branco (garça)
        c='#ffffff'; m.esfera(B,(0,.17,.02),(.085,.085,.17),q(c,16,.80),12,9); m.esfera(B,(0,.235,-.12),(.055,.075,.062),q(c,4,.62),10,8); m.esfera(B,(0,.30,-.155),(.045,.043,.052),q(c,4,.70),10,8); m.esfera(B,(0,.292,-.212),(.012,.012,.030),q('#e0a030',4),6,4)
        for s in(-1,1): m.esfera(B,(s*.034,.312,-.172),(.011,.011,.011),q('#e4572a',4),6,4); m.tubo(B,[(s*.035,.10,.0),(s*.038,.0,-.01)],.009,q('#d9604a',1 if s>0 else 2),4,False)
        m.tris(B,np.array([[(0,.16,.14),(.075,.15,.36),(-.075,.15,.36)]]),q(c,16,.45))
        for s in(-1,1):
            A=[(s*.05,.21,-.10),(s*.32,.21,-.13),(s*.62,.21,.02),(s*.34,.21,.11),(s*.05,.21,.16)]; k=[.85,.80,.42,.62,.75]
            for i in(1,2,3): m.tris(B,np.array([[A[0] if i<3 else A[0],A[i],A[i+1]]]),q(c,5,k[i]))
    @prop('caramelo_corre')
    def _(m):
        c,d='#c98a45','#a96f30'; m.esfera(B,(0,.50,.02),(.125,.135,.30),q(c),14,10); m.esfera(B,(0,.52,-.18),(.13,.15,.16),q(c),12,9); m.esfera(B,(0,.44,-.16),(.10,.10,.13),q('#e2b57c'),10,8)
        m.tubo(B,[(0,.56,-.26),(0,.72,-.36)],[.085,.075],q(c,4),9); m.esfera(B,(0,.76,-.41),(.092,.088,.10),q(c,4),12,9); m.esfera(B,(0,.73,-.52),(.047,.045,.085),q(d,4),9,7); m.esfera(B,(0,.755,-.60),(.022,.019,.018),q('#17100e',4),6,5); m.tubo(B,[(0,.695,-.50),(.0,.655,-.56)],[.022,.016],q('#ef7d8b',4),6)
        for s in(-1,1):
            m.esfera(B,(s*.085,.80,-.38),(.026,.075,.045),q(d,4),7,6); m.esfera(B,(s*.040,.785,-.485),(.015,.017,.012),q('#17100e',4),6,5)
            for z,f in((-.20,1 if s>0 else 2),(.22,2 if s>0 else 1)): m.tubo(B,[(s*.075,.46,z),(s*.08,.24,z+.02),(s*.08,.03,z-.01)],[.058,.036,.028],q(c,f),7); m.esfera(B,(s*.08,.03,z-.03),(.034,.026,.050),q('#e2b57c',f),7,5)
        m.tubo(B,[(0,.55,.28),(0,.68,.40),(0,.84,.42),(0,.92,.36)],[.036,.032,.026,.014],q(c,3),7); m.torno(B,[(.092,0),(.096,.032)],(0,.60,-.30),q('#e4262c',4),12)
    @prop('capivara')
    def _(m):
        c,d='#8d6238','#6f4b2a'; m.esfera(B,(0,.52,.06),(.255,.255,.44),q(c),16,12); m.esfera(B,(0,.52,.28),(.245,.25,.25),q(d),14,10); m.esfera(B,(0,.56,-.26),(.20,.20,.22),q(c),12,9)
        m.esfera(B,(0,.70,-.44),(.135,.135,.18),q(c,4),12,9); m.esfera(B,(0,.675,-.60),(.105,.112,.125),q(d,4),12,9); m.caixa(B,(0,.69,-.715),(.13,.085,.02),q('#3a2617',4))
        for s in(-1,1):
            m.esfera(B,(s*.10,.835,-.37),(.036,.042,.024),q(d,4),7,5); m.esfera(B,(s*.110,.765,-.50),(.018,.018,.018),q('#120c08',4),6,5)
            for z,f in((-.24,1 if s>0 else 2),(.34,2 if s>0 else 1)): m.tubo(B,[(s*.14,.36,z),(s*.145,.05,z-.01)],[.075,.050],q(d,f),8); m.esfera(B,(s*.145,.035,z-.04),(.052,.032,.072),q('#3a2617',f),7,5)
    @prop('guaiamum')
    def _(m):      # o caranguejo azul do mangue: anda de lado, com uma pinça maior
        c,d='#4a86b8','#335f8c'; m.esfera(B,(0,.17,0),(.18,.10,.145),q(c),14,9); m.esfera(B,(0,.15,-.05),(.165,.07,.11),q('#6fa9cf'),12,8)
        for s in(-1,1):
            m.tubo(B,[(s*.05,.22,-.12),(s*.06,.30,-.15)],.012,q(d),5); m.esfera(B,(s*.06,.305,-.152),(.022,.022,.022),q('#15161a'),7,5); g=1.35 if s>0 else .85
            m.tubo(B,[(s*.13,.16,-.09),(s*.24,.18,-.20),(s*.20,.19,-.30)],[.034,.036,.030],q('#e3d5b0',4),7); m.esfera(B,(s*.16,.20,-.36),(.052*g,.045*g,.088*g),q('#efe3c2',4),9,7); m.esfera(B,(s*.115,.21,-.42),(.018*g,.018*g,.065*g),q('#e3d5b0',4),6,5)
            for i in range(4): z=-.07+i*.055; m.tubo(B,[(s*.14,.15,z),(s*.27,.22,z*1.6),(s*.37,.0,z*2.2)],[.022,.018,.008],q('#5d4a8a' if i%2 else d,1 if (i+(s>0))%2 else 2),5)
    @prop('tainha')
    def _(m):
        m.esfera(B,(0,0,0),(.055,.10,.32),q('#c9d6dd'),12,10); m.esfera(B,(0,.045,.0),(.045,.065,.29),q('#5b7886'),10,8); m.esfera(B,(.040,.02,-.24),(.012,.014,.014),q('#111111'),5,4); m.esfera(B,(-.040,.02,-.24),(.012,.014,.014),q('#111111'),5,4)
        m.tris(B,np.array([[(0,0,.28),(0,.15,.46),(0,.02,.38)],[(0,0,.28),(0,.02,.38),(0,-.13,.46)],[(0,.09,-.02),(0,.19,.07),(0,.09,.12)]]),q('#8fa6b0',3))
    # ---- chão: capim e folhas (o shader chao_vivo.gdshader deita e levanta) ----
    for v,(sem,n,alt,esp) in enumerate(((1,22,.34,.20),(2,30,.20,.30))):
        @prop(f'capim_{v}')
        def _(m):
            r=random.Random(sem); C=['#5f7f34','#7a9a3e','#4c6e2c','#93a44e','#a99b55']
            for i in range(n):
                a=r.uniform(0,6.283); d=math.sqrt(r.random())*esp; o=np.array([math.cos(a)*d,0,math.sin(a)*d]); b=r.uniform(0,6.283); w=np.array([math.cos(b),0,math.sin(b)])*r.uniform(.010,.018); h=alt*r.uniform(.55,1.15); f=np.array([math.cos(a),0,math.sin(a)])*h*r.uniform(.15,.6); c=cor(r.choice(C),r.uniform(.85,1.1)); p=[o-w,o+w,o+w*.7+f*.35+[0,h*.6,0],o-w*.7+f*.35+[0,h*.6,0],o+f+[0,h,0]]
                m.add('chao_vivo',np.array(p),np.tile([0,1.,0],(5,1)),np.tile([0.,0.],(5,1)),np.array([(c[0]*k,c[1]*k,c[2]*k,e) for k,e in((.55,0),(.55,0),(.9,.5),(.9,.5),(1.1,1.))]),np.array([(0,1,2),(0,2,3),(3,2,4)]))
    for v,C in enumerate((['#8a6a2c','#b5893f','#6f7f34','#9a5a28','#c7a24a'],['#e4262c','#ffd21a','#1f64d6','#1fa34a','#ffffff','#ff5fa2'])):
        @prop(f'folhas_{v}')
        def _(m):
            r=random.Random(7+v)
            for i in range(34 if v==0 else 44):
                a=r.uniform(0,6.283); d=r.random()**.7*1.15; o=np.array([math.cos(a)*d,r.uniform(.012,.03),math.sin(a)*d]); b=r.uniform(0,6.283); x=np.array([math.cos(b),r.uniform(-.12,.12),math.sin(b)]); z=np.array([-math.sin(b),r.uniform(-.12,.12),math.cos(b)]); l,w=(r.uniform(.055,.10),r.uniform(.024,.040)) if v==0 else (r.uniform(.022,.04),r.uniform(.018,.03)); c=cor(r.choice(C),r.uniform(.8,1.1)); p=[o-x*l,o+z*w,o+x*l,o-z*w] if v==0 else [o-x*l-z*w,o-x*l+z*w,o+x*l+z*w,o+x*l-z*w]
                m.add('chao_vivo',np.array(p),np.tile([0,1.,0],(4,1)),np.tile([.1+i/64,1.],(4,1)),np.array([(c[0],c[1],c[2],1.)]*4),np.array([(0,1,2),(0,2,3)]))
    @prop('bueiro')
    def _(m):
        m.torno('ferro',[(.40,0),(.40,.014),(.37,.016),(.36,.010),(.31,.010),(.30,.016),(0,.016)],(0,0,0),'#6a6c70',26)
        for i in range(12):
            a=i*math.pi/6; m.caixa('ferro',(math.cos(a)*.2,.017,math.sin(a)*.2),(.13,.006,.028),'#54565a',-a)
