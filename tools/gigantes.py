"""Os bonecos gigantes que atravessam a rua nas pistas de Olinda: cabeça de papel machê, corpo de pano, braços soltos e, embaixo, as pernas de quem carrega. Uns 4,6 m de altura, com a cartola.
O de fraque tem o rosto do piloto Boneco (pilotos.py). Medidas em unidades do piloto; K leva para metros."""
import math,numpy as np
from malha import rotX,rotZ
from esculpe import *
import esculpe
from pilotos import cena,tronco,cranio,corado,orelha,olhos_h,sorriso,sobrancelha,cabelo_cachos,cola,toro_eixo,vinco,peito_boneco,cabeca_boneco,fraque
K=2.0; CHAO=1.03; I3=np.eye(3)      # escala e quanto o quadril fica acima do chão
BR='#fbfaf5'; OURO='#f2c230'
def palco(m,h,y=0.,z=0.): c=cena(m,h); c.fundo=.5; return c
def carregador(cn,pele='#7c4a2c',tenis='#e9e9ea',sola='#22252c',x=.125,y=-.68):
    """as pernas de quem está lá embaixo, suado, levando o boneco"""
    cn.p('pele',Vol(esp(tubo(curva([(x,y,.0),(x+.004,-.80,.012),(x+.002,-.935,.016)],10),raios([.056,.060,.036],10))),pele),None,.0085)
    cn.p('tecido_pop',esp(tubo([(x+.002,-.905,.016),(x+.002,-.950,.012)],[.040,.042])),BR,.0080)
    cn.p('couro',Vol(esp(elip((x+.002,-.972,-.002),(.044,.040,.058))),tenis).u(esp(elip((x+.004,-.984,-.074),(.045,.032,.062))),.03).i(lambda P:-(P[:,1]+1.008),.008),None,.0075); cn.p('borracha',esp(inter(elip((x+.003,-1.0,-.038),(.054,.052,.116)),lambda P:np.abs(P[:,1]+1.015)-.012)),sola,.0080)
def bracos(cn,mat,manga,pele,mat_mao,r=(.088,.078,.066),punho=BR,bufa=None,ombro=(.185,.345)):
    """braços de pano, soltos do ombro para baixo, e a mão aberta, mole"""
    a=curva([(ombro[0],ombro[1],0),(ombro[0]+.095,.205,.004),(ombro[0]+.130,.010,-.004),(ombro[0]+.132,-.175,-.022)],16); dob=lambda P:.0055*np.sin(P[:,1]*52+fbm(P,10,2)*2.6)*passo(-P[:,1],-.26,-.10)
    if bufa: cn.p(mat,Vol(esp(elip((ombro[0]+.030,ombro[1]-.020,0),(.110,.098,.104))),manga).r(lambda P:.0060*np.sin(np.arctan2(P[:,2],P[:,1]-ombro[1])*13))); cn.p(mat,esp(toro_eixo((ombro[0]+.080,.250,.003),(.55,-.83,0),.066,.014)),bufa); cn.p(mat_mao,esp(tubo(a,raios([.060,.056,.046,.036],16))),pele)
    else: cn.p(mat,Vol(esp(tubo(a,raios(r,16))),manga).r(dob).i(lambda P:-(P[:,1]+.190),.006))
    x,y,z=a[-1]; w=.040 if bufa else .060; cn.p('metal' if bufa else mat,esp(toro_eixo((x,y+(.012 if bufa else -.008),z),(0,1,.10),w,.0085 if bufa else .0165)),punho,.0060)
    f=Vol(esp(tubo([(x,y+.02,z),(x,y-.045,z-.006)],[.034,.034])),pele).u(esp(elip((x,y-.082,z-.008),(.027,.056,.050))),.02)
    for k in range(4): q=z-.046+k*.026; f.u(esp(tubo([(x,y-.110,q),(x+.004,y-.155-.010*(k in(1,2)),q-.006),(x-.006,y-.196-.016*(k in(1,2)),q-.010)],[.0155,.0145,.0110])),.006)
    f.u(esp(tubo([(x-.004,y-.060,z-.046),(x-.014,y-.102,z-.074),(x-.016,y-.136,z-.078)],[.0165,.0150,.0115])),.010); cn.p(mat_mao,f,None,.0062)
def babado(m,y,R_,A,n,c_,cai=.85,onda=.017,fz=.92,mat='tecido_pop'):
    """fita franzida em volta da saia: cada onda tem seis passos, e o pano aparece dos dois lados"""
    q=n*6; a=np.arange(q+1)*2*math.pi/q; v=np.array([0,.35,.70,1.]); Q,V_=np.meshgrid(a,v,indexing='ij'); on=np.sin(Q*n); r=R_+A*V_*(.80+.20*np.cos(Q*n))+.010*on*V_; P=np.stack([r*np.sin(Q),y-cai*A*V_**1.15+onda*on*V_,-r*fz*np.cos(Q)],-1); N=np.cross(np.gradient(P,axis=0),np.gradient(P,axis=1)); N/=np.linalg.norm(N,axis=-1,keepdims=True)+1e-9; N*=np.sign((N*P*[1,0,1]).sum()); ix=lambda i,j:i*len(v)+j
    I=np.array([k for i in range(q) for j in range(len(v)-1) for k in((ix(i,j),ix(i+1,j),ix(i+1,j+1)),(ix(i,j),ix(i+1,j+1),ix(i,j+1)))]); som=(.80+.20*V_*(.75+.25*on)).reshape(-1,1); X=P.reshape(-1,3); M=N.reshape(-1,3); fn=np.cross(X[I[:,1]]-X[I[:,0]],X[I[:,2]]-X[I[:,0]]); I=np.where(((fn*M[I[:,0]]).sum(1)<0)[:,None],I[:,[0,2,1]],I)
    for s,k in((1,1.),(-1,.62)): m.add(mat,X-M*(.003 if s<0 else 0),M*s,np.c_[Q.ravel()*R_,V_.ravel()*A],np.tile(lin(c_),(len(X),1))*som*k,I if s>0 else I[:,[0,2,1]])
def homem(m):
    """o de cartola e fraque: o rosto do piloto, calça branca comprida e as abas até a curva do joelho"""
    with m.com(I3*K,(0,CHAO*K,0)):
        cn=palco(m,.0092); peito_boneco(cn)
        f=Vol(elip((0,.040,0),(.214,.125,.160)),'#f3f1ea').u(esp(tubo(curva([(.104,.02,0),(.120,-.24,.0),(.127,-.52,.004),(.130,-.90,.0)],16),raios([.112,.113,.107,.112,.118],16))),.045)
        f.r(lambda P:.0060*np.sin(P[:,1]*30+fbm(P,7,2)*3.0)*passo(-P[:,1],.25,.70)).i(lambda P:-(P[:,1]+.790),.006); f.s(esp(tubo([(.130,-.72,0),(.130,-.95,0)],[.070,.104])),.008,'#5d5a54'); cn.p('tecido_gala',f,None,.0105)
        carregador(cn); bracos(cn,'tecido_gala','#0f6b3c',BR,'tecido_gala'); cn.faz(); fraque(m)
    with m.com(I3*K*1.06,(0,(CHAO+.495)*K,-.03*K)): cn=palco(m,.0080); cabeca_boneco(cn); cn.faz()
def moca(m):
    """a de saia rodada: brincos de argola, flor no cabelo, colar de contas e babados"""
    PE='#a9683f'; VM='#d9202f'; AM='#ffc61a'; AZ='#1d5ad0'; VD='#179a4b'; ang=lambda P:np.arctan2(P[:,0],-P[:,2]); LS=np.array([lin(c) for c in(AM,VD,AZ,BR)])
    with m.com(I3*K,(0,CHAO*K,0)):
        cn=palco(m,.0092); f=tronco(VM,.96,.98).r(vinco()); f.t(lambda P,C:mistura(C,np.tile(lin(PE),(len(P),1)),passo(P[:,1]-.10*np.abs(P[:,0])*(P[:,2]<0),.352,.358)*(1-passo(np.abs(P[:,0]),.150,.158)))); cn.p('tecido_pop',f,ao=.5); g=Vol(f.o[0][1],VM); g.o=list(f.o); cn.p('louca',tubo([(0,.36,0),(0,.50,-.01)],[.090,.074]),PE)
        # saia em três andares, cada um com o babado dele; o pano dobra cada vez mais para baixo
        sai=torno([(.190,.110),(.232,.02),(.262,-.10),(.300,-.26),(.342,-.44),(.392,-.62),(.420,-.745),(.400,-.760),(.0,-.700)],(0,0,0),(1,.92)); dob=lambda P:(.0135*np.sin(ang(P)*15+.9*np.sin(P[:,1]*6))+.006*np.sin(ang(P)*29+2))*passo(-P[:,1],-.02,.42)
        sf=Vol(sai,VM).r(dob); cn.p('tecido_pop',sf,VM,.0125)
        for fila,(y,n) in enumerate(((-.05,10),(-.125,11),(-.285,13),(-.360,14),(-.520,16),(-.600,17))):      # flores miúdas aplicadas no pano: cinco pétalas brancas e o miolo amarelo
            a=(np.arange(n)+(fila%2)*.5)*2*math.pi/n; D=np.c_[np.sin(a),np.zeros(n),-np.cos(a)]; r=np.full(n,.60)
            for _ in range(50): r-=np.clip(sf(D*r[:,None]+[0,y,0]),-.02,.05)*.8
            c=D*r[:,None]+[0,y,0]; N=grad(sf,c,.01); u=np.cross([0,1,0],N); u/=np.linalg.norm(u,axis=1,keepdims=True); w=np.cross(N,u); q=np.linspace(0,2*math.pi,21)[:-1]
            for g in range(n):
                for raio,e,c_,pe in((.030,.0045,BR,.34),(.0100,.0085,AM,0.)):
                    R_=raio*(1+pe*np.cos(q*5+g)); X=np.r_[c[g:g+1]+N[g]*(e+.002),c[g]+N[g]*e+u[g]*(R_*np.cos(q))[:,None]+w[g]*(R_*np.sin(q))[:,None]]; I=np.array([(0,1+k,1+(k+1)%20) for k in range(20)]); fn=np.cross(X[2]-X[0],X[1]-X[0]); I=I if fn@N[g]<0 else I[:,[0,2,1]]
                    m.add('tecido_pop',X,np.tile(N[g],(21,1)),X[:,[0,1]],np.tile(lin(c_),(21,1)),I)
        for y,R_,A,n,c_ in((-.172,.281,.062,22,AM),(-.412,.338,.066,26,BR),(-.668,.400,.072,30,AM)): babado(m,y,R_,A,n,c_)
        cn.p('tecido_pop',desl(toro((0,.118,0),.196,.021,1,(1,.82)),lambda P:.004*np.sin(ang(P)*26)),AZ,.0080); cn.p('tecido_pop',Vol(elip((.085,.108,-.176),(.055,.034,.020),rotZ(.35)),AZ).u(elip((-.015,.108,-.184),(.055,.034,.020),rotZ(-.35)),.004).u(elip((.035,.110,-.194),.020),.004),None,.0065)
        babado(m,.384,.118,.082,14,BR,cai=.42,onda=.010,fz=.84)
        for k in range(22): a=k*2*math.pi/22; cn.p('brilho',elip((math.sin(a)*.118,.418-.034*max(0,math.cos(a)),-math.cos(a)*.108-.012),.0165),[AM,VM,AZ,VD][k%4],.0070,0)
        carregador(cn,'#8d5a38','#e4262c',BR,.115,-.66); bracos(cn,'tecido_pop',VM,PE,'louca',punho=OURO,bufa=BR,ombro=(.170,.335)); cn.faz()
    with m.com(I3*K*1.12,(0,(CHAO+.490)*K,-.03*K)):
        cn=palco(m,.0078); f=cranio(PE,1.08,.94,1.10,(.028,.026)); f.t(corado('#e0544a',(.128,.125,-.198),.080,.55)); f.r(lambda P:.0014*fbm(P,24,2)); orelha(f,.250,.185,.02)
        olhos_h(cn,f,.098,.238,-.140,.086,'#3d2012',.80,.90,-.05); la,_,_=sorriso(cn,f,.096,.080,.036,.058,'#c9182b',alt=.026,grosso=.0098,mat='louca'); cn.p('louca',la)
        b=Vol(f.o[0][1],PE); b.o=[o for o in f.o if o[0]=='+']; q=cola(b,[(-.030,.062)],-.010)[0]; cn.p('brilho',caixa(q+[0,.010,-.004],(.022,.024,.012),.005),'#ffc91a',.0040)
        sobrancelha(cn,f,[(.046,.350),(.100,.374),(.162,.350)],[.006,.0100,.003],'#1b0f0b'); [sobrancelha(cn,f,p,[.0062,.0036,.0012],'#120a08',e=.007) for p in([(.150,.292),(.178,.306),(.200,.326)],[(.166,.268),(.196,.276),(.220,.290)])]; cn.p('louca',f)
        H1='#21120e'; cabelo_cachos(cn,H1,[((0,.300,.065),(.258,.205,.225)),((.130,.378,-.070),(.120,.078,.090)),((-.130,.378,-.070),(.120,.078,.090)),((.256,.170,.055),(.088,.190,.125)),((-.256,.170,.055),(.088,.190,.125)),((.262,.005,.060),(.082,.120,.105)),((-.262,.005,.060),(.082,.120,.105)),((0,.090,.170),(.235,.240,.115))],.0084,.0115,34)
        cn.p('metal',esp(toro((.268,.040,-.052),.050,.0085,2)),OURO,.0055)
        c=V(.205,.400,-.085); n=V(.52,.38,-.76); n/=np.linalg.norm(n); u=np.cross([0,1,0],n); u/=np.linalg.norm(u); w=np.cross(n,u)      # hibisco
        for k in range(5): t=k*2*math.pi/5+.3; d=u*math.cos(t)+w*math.sin(t); R=np.stack([d,np.cross(n,d),n],1); cn.p('tecido_pop',elip(c+d*.052+n*.006,(.056,.040,.013),R),AM,.0062)
        cn.p('tecido_pop',elip(c+n*.014,.021),VM,.0055); cn.p('tecido_pop',tubo([c+n*.010,c+n*.072+w*.018],[.006,.0045]),AM,.0045); cn.faz()
def leve(f):
    """menos triângulos que um piloto: eles são grandes, mas passam depressa, e são três por pista"""
    def g(m):
        a=esculpe.ALVO,esculpe.ERRO,esculpe.PN; esculpe.ALVO,esculpe.ERRO,esculpe.PN=.08,.0036,.0016; f(m); esculpe.ALVO,esculpe.ERRO,esculpe.PN=a
    return g
def monta(prop): prop('boneco_a')(leve(homem)); prop('boneco_b')(leve(moca))
