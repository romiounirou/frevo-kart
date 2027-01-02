"""Baixa ruas, prédios, água, verde e lugares de Recife/Olinda do Overture Maps (S3 público).
Uso: python3 tools/01_baixar_mapa.py pasta [--cidade]      --cidade: as duas cidades inteiras, com os limites de município e de bairro, para tools/14_cidade.py"""
import sys, os, time, pyarrow as pa, pyarrow.dataset as ds, pyarrow.compute as pc, pyarrow.parquet as pq
from pyarrow import fs
REL='2026-12-16.0'; out=sys.argv[1]
CIDADE='--cidade' in sys.argv; B=(-35.03,-8.165,-34.795,-7.92) if CIDADE else (-34.965,-8.150,-34.825,-7.985)
kw={}
p=os.environ.get('HTTPS_PROXY') or os.environ.get('https_proxy')
if p: kw['proxy_options']=p
s3=fs.S3FileSystem(anonymous=True,region='us-west-2',**kw)
want={
 ('transportation','segment'):['id','names','class','subclass','subtype','width_rules','road_flags','level_rules','connectors','access_restrictions','geometry'],
 ('buildings','building'):['id','names','height','num_floors','class','subtype','geometry'],
 ('base','water'):['id','names','class','subtype','geometry'],
 ('base','land_use'):['id','names','class','subtype','geometry'],
 ('base','land'):['id','names','class','subtype','geometry'],
 ('base','infrastructure'):['id','names','class','subtype','source_tags','geometry'],
}
if CIDADE: want.update({('divisions','division_area'):['id','names','class','subtype','country','region','geometry'],('divisions','division'):['id','names','class','subtype','population','geometry']})
for (th,ty),cols in want.items():
    f=f'{out}/{ty}.parquet'
    if os.path.exists(f): continue
    t=time.time()
    d=ds.dataset(f'overturemaps-us-west-2/release/{REL}/theme={th}/type={ty}/',filesystem=s3,format='parquet')
    cols=[c for c in cols if c in d.schema.names]
    b=pc.field('bbox','xmin'),pc.field('bbox','xmax'),pc.field('bbox','ymin'),pc.field('bbox','ymax')
    tb=d.to_table(columns=cols,filter=(b[0]<B[2])&(b[1]>B[0])&(b[2]<B[3])&(b[3]>B[1]))
    pq.write_table(tb,f); print(ty,tb.num_rows,round(time.time()-t),'s',flush=True)
