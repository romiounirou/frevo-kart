"""Céu estrelado do Recife -> texturas/ceus/astros.png (estrelas em RGB, transparência das nuvens em A), via_lactea.npy (para o 07_ceus.py) e lua.png.
Posições reais: catálogo de estrelas até a magnitude 6 do d3-celestial (BSD-3), visto de 8,05° S e 34,9° O às 20h30 de uma terça de Carnaval.
Via Láctea: panorama ESO/S. Brunier (CC BY 4.0). Lua: NASA/GSFC/Arizona State University (domínio público).
A Lua fica onde o jogo precisa da luz, não na posição astronômica do dia. O brilho das estrelas foi aumentado: a cidade de verdade apaga quase todas.
Uso: python3 10_estrelas.py via_lactea.jpg lua.jpg"""
import sys,os,json,math,numpy as np
from PIL import Image
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D=R+'/texturas/ceus'; W,H=4096,1024; LAT,LON=math.radians(-8.05),-34.9
JD=2461089.479167      # 17/02/2026, 23h30 UTC = 20h30 no Recife
T=(JD-2451545)/36525; LST=math.radians((280.46061837+360.98564736629*(JD-2451545)+.000387933*T*T+LON)%360)
def altaz(ra,de):
    h=LST-ra; el=np.arcsin(np.sin(de)*math.sin(LAT)+np.cos(de)*math.cos(LAT)*np.cos(h)); az=np.arctan2(-np.cos(de)*np.sin(h),np.sin(de)*math.cos(LAT)-np.cos(de)*math.sin(LAT)*np.cos(h)); return el,az      # azimute a partir do norte, para leste
def radec(el,az):
    de=np.arcsin(np.sin(el)*math.sin(LAT)+np.cos(el)*math.cos(LAT)*np.cos(az)); h=np.arctan2(-np.cos(el)*np.sin(az),np.sin(el)*math.cos(LAT)-np.cos(el)*math.sin(LAT)*np.cos(az)); return LST-h,de
EL=lambda v,h:math.radians(90)+(math.radians(-4)-math.radians(90))*(v+.5)/h
def cor_bv(b):      # índice B-V -> temperatura -> cor aproximada, um pouco mais saturada que a real
    t=4600*(1/(.92*b+1.7)+1/(.92*b+.62)); x=np.clip((t-3000)/9000,0,1); return np.stack([1.25-.55*x,.92+.06*np.sin(x*3.1),.55+.85*x],-1)
def estrelas():
    J=json.load(open(R+'/tools/astros/estrelas.json'))['features']; ra=np.radians([f['geometry']['coordinates'][0] for f in J]); de=np.radians([f['geometry']['coordinates'][1] for f in J]); mg=np.array([f['properties']['mag'] for f in J],float); bv=np.array([float(f['properties'].get('bv') or .5) for f in J])
    el,az=altaz(ra,de); I=np.zeros((H,W,3)); K=cor_bv(np.clip(bv,-.35,1.9)); az=(az+math.pi)%(2*math.pi)-math.pi; n=0; ordem=[]
    for e,a,m,c,f in zip(el,az,mg,K,J):
        if e<math.radians(1): continue
        n+=1; x=(a/(2*math.pi)+.5)*W; y=(math.radians(90)-e)/math.radians(94)*H; F=min(2.4,10**(-.4*(m-1.6)*.72)); ext=math.exp(-.22*(1/max(math.sin(e),.05)-1)); c=c*[1,ext**.25,ext**.6]; s=.62+.34*min(F,2)**.5; k=1/max(math.cos(e),.02); rx=int(min(W/4,math.ceil(3.2*s*k)))+1; ry=int(math.ceil(3.2*s))+1
        X=np.arange(int(x)-rx,int(x)+rx+1); Y=np.arange(max(0,int(y)-ry),min(H,int(y)+ry+1)); g=np.exp(-((X-x)/(s*k))**2)[None,:]*np.exp(-((Y-y)/s)**2)[:,None]; hal=.10*F*np.exp(-np.abs(X-x)/(s*k*1.6))[None,:]*np.exp(-np.abs(Y-y)/(s*1.6))[:,None]
        np.add.at(I,(Y[:,None],X[None,:]%W),((g*F+hal)*ext)[...,None]*c); ordem.append((m,f['id'],round(math.degrees(e)),round(math.degrees(a))))
    print(n,'estrelas acima do horizonte; as mais brilhantes (mag, HIP, altura, azimute):',sorted(ordem)[:8]); return I
def via(arq,w=1536,h=384):
    G=np.asarray(Image.open(arq).convert('RGB').resize((1920,960),Image.LANCZOS)).astype(float)/255; G=G**2.2; el=np.array([EL(v,h) for v in range(h)])[:,None]; az=((np.arange(w)+.5)/w*2-1)[None,:]*math.pi; ra,de=radec(el,np.broadcast_to(az,(h,w)))
    ag,dg,lc=math.radians(192.85948),math.radians(27.12825),math.radians(122.93192); b=np.arcsin(np.clip(np.sin(dg)*np.sin(de)+np.cos(dg)*np.cos(de)*np.cos(ra-ag),-1,1)); l=lc-np.arctan2(np.cos(de)*np.sin(ra-ag),np.sin(de)*np.cos(dg)-np.cos(de)*np.sin(dg)*np.cos(ra-ag))
    l=(l+math.pi)%(2*math.pi)-math.pi; x=(.5-l/(2*math.pi))*1920; y=(.5-b/math.pi)*960; from scipy.ndimage import map_coordinates,gaussian_filter
    from scipy.ndimage import grey_opening; S=np.stack([gaussian_filter(grey_opening(G[...,c],(9,9)),3.0,mode=('nearest','wrap')) for c in range(3)],-1); O=np.stack([map_coordinates(S[...,c],[y,x],order=1,mode='wrap') for c in range(3)],-1); O=np.maximum(O-np.percentile(O,18),0); ext=np.exp(-.30*(1/np.maximum(np.sin(el),.06)-1))[...,None]; return (O*ext).astype('f4')
if __name__=='__main__':
    V=via(sys.argv[1]); print('Via Láctea: média %.4f, máximo %.3f'%(V.mean(),V.max())); np.save(R+'/tools/astros/via_lactea.npy',V.astype('f2'))
    I=estrelas(); A=np.full((H,W),255.); q=R+'/.godot/ceu_pontes.npy'
    if os.path.exists(q):      # nuvens da noite tapam as estrelas
        t=np.load(q)[...,3]; t=np.clip(np.asarray(Image.fromarray(t.astype('f4')).resize((W,H),Image.BICUBIC)),0,1); A=t**1.6*255
    O=np.dstack([255*np.clip(I/2.6,0,1)**(1/2.2),A]); Image.fromarray(np.uint8(np.clip(O+.5,0,255)),'RGBA').save(D+'/astros.png',optimize=True)
    m=Image.open(sys.argv[2]).convert('L'); a=np.asarray(m).astype(float); lin=np.where(a.max(1)>40)[0]; col=np.where(a.max(0)>40)[0]; m=m.crop((col[0],lin[0],col[-1]+1,lin[-1]+1)).resize((256,256),Image.LANCZOS); m.save(D+'/lua.png'); print('astros.png',os.path.getsize(D+'/astros.png')//1024,'KB, lua',(col[0],lin[0],col[-1],lin[-1]))
