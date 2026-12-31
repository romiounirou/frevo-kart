import sys,os,numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter,uniform_filter
p=sys.argv[1]; nomes=sys.argv[2].split(',') if len(sys.argv)>2 else [f[:-4] for f in sorted(os.listdir(p)) if f.endswith('.png')]
def le(n): return np.asarray(Image.open(f'{p}/{n}.png').convert('RGB'),'f4')@np.array([.299,.587,.114],'f4')
base=le('base'); H,W=base.shape
def grao(a):      # ruído de um pixel: o que sobra depois de tirar o que muda devagar, só onde a imagem é lisa
    r=a-gaussian_filter(a,1.2); v=np.sqrt(uniform_filter(r*r,9)); return v
liso=np.sqrt(uniform_filter((gaussian_filter(base,3)-gaussian_filter(base,7))**2,21)); m=liso<np.percentile(liso,55)
reg={'céu':(slice(0,H//4),slice(0,W)),'meio':(slice(H//4,H*6//10),slice(W//4,W*3//4)),'rua':(slice(H*6//10,H*9//10),slice(W//3,W*2//3)),'beiras':(slice(H//4,H*9//10),np.r_[0:W//6,W*5//6:W])}
print('%-9s'%'','  '.join('%7s'%k for k in reg),'   tudo')
for n in nomes:
    g=grao(le(n)); print('%-9s'%n,'  '.join('%7.2f'%np.median(g[r][m[r]]) if m[r].any() else '   -   ' for r in reg.values()),'%7.2f'%np.median(g[m]))
