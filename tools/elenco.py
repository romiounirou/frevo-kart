"""Monta docs/pilotos.jpg, a foto do elenco no README, com os retratos da interface e os nomes do jogo."""
import os,re
from PIL import Image,ImageDraw,ImageFont
B=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); CO=['#d62828','#1746a7','#219162','#f6a505','#6a2ba3','#c46a00']
# a cor de cada quadro não repete a do vizinho de cima nem a do lado
ORDEM=[[0,1,2,3,4,5],[2,3,4,5,0,1],[4,5,0,1,2,3]]; L,A,N=300,296,44; PX=2
fonte=ImageFont.truetype(f'{B}/fontes/titulo.ttf',26*PX); q=re.search(r'const PILOTOS := \{(.*?)\n\}',open(f'{B}/scripts/jogo.gd',encoding='utf8').read(),re.S).group(1)
P=re.findall(r'^\s*"(\w+)": \["([^"]+)"',q,re.M); assert len(P)==18,len(P)
im=Image.new('RGB',(6*L*PX,3*(A+N)*PX),'#101c58'); d=ImageDraw.Draw(im)
for i,(k,nome) in enumerate(P):
    c,l=i%6,i//6; x,y=c*L*PX,l*(A+N)*PX; d.rectangle([x,y,x+L*PX-1,y+A*PX-1],fill=CO[ORDEM[l][c]]); r=Image.open(f'{B}/texturas/retratos/{k}.png').convert('RGBA').resize((L*PX,L*PX),Image.LANCZOS).crop((0,0,L*PX,A*PX)); im.paste(r,(x,y),r)
    d.text((x+L*PX/2,y+(A+N/2)*PX),nome,font=fonte,fill='#ffffff',anchor='mm')
im.resize((6*L,3*(A+N)),Image.LANCZOS).save(f'{B}/docs/pilotos.jpg',quality=91,optimize=True); print('docs/pilotos.jpg',im.size,os.path.getsize(f'{B}/docs/pilotos.jpg')//1024,'KB')
