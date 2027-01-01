"""Escreve materiais/*.tres (um por nome de material usado nos .glb)."""
import os,re; D=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'materiais'); os.makedirs(D,exist_ok=True)
T='res://texturas/'
from functools import lru_cache
@lru_cache(None)
def media(tex,fim='_rug'):
    """Média da rugosidade da imagem: é o valor único que o celular usa no lugar dela nas qualidades Baixa e Média."""
    from PIL import Image, ImageStat
    return round(ImageStat.Stat(Image.open(os.path.join(os.path.dirname(D),'texturas',f'{tex}{fim}.png')).convert('RGB').getchannel(0)).mean[0]/255,3)
def std(n,tex=None,esc=(1,1),nor=1.0,cor='1, 1, 1, 1',**k):
    num=lambda v:re.sub(r'(?<![\d.])\.(\d)',r'0.\1',str(v))
    L=[];P=[]
    if tex:
        for i,s in enumerate(('cor','nor','rug')): L.append(f'[ext_resource type="Texture2D" path="{T}{tex}_{s}.png" id="{i+1}"]')
        P+=['albedo_texture = ExtResource("1")','roughness_texture = ExtResource("3")','roughness_texture_channel = 0','normal_enabled = true',f'normal_scale = {nor}','normal_texture = ExtResource("2")',f'uv1_scale = Vector3({esc[0]:.4f}, {esc[1]:.4f}, 1)','texture_filter = 5','ao_enabled = true','ao_texture = ExtResource("3")','ao_texture_channel = 1','ao_light_affect = 0.45']
    P+=['vertex_color_use_as_albedo = true','vertex_color_is_srgb = true',f'albedo_color = Color({cor})']+[f'{a} = {str(b).lower() if isinstance(b,bool) else b}' for a,b in k.items()]
    if tex: P.append(f'metadata/rug = {media(tex)}')
    P=[num(x) for x in P]; open(f'{D}/{n}.tres','w').write(f'[gd_resource type="StandardMaterial3D" load_steps={len(L)+1} format=3]\n\n'+'\n'.join(L)+'\n\n[resource]\n'+'\n'.join(P)+'\n')
def sh(n,arq,tx={},**k):
    L=[f'[ext_resource type="Shader" path="res://shaders/{arq}.gdshader" id="s"]']+[f'[ext_resource type="Texture2D" path="{T}{f}.png" id="{a}"]' for a,f in tx.items()]
    open(f'{D}/{n}.tres','w').write(f'[gd_resource type="ShaderMaterial" load_steps={len(L)+1} format=3]\n\n'+'\n'.join(L)+'\n\n[resource]\nrender_priority = 0\nshader = ExtResource("s")\n'+''.join(f'shader_parameter/{a} = ExtResource("{a}")\n' for a in tx)+''.join(f'shader_parameter/{a} = {b}\n' for a,b in k.items()))
q=lambda m:(1/m,1/m)
std('asfalto_rua','asfalto',q(5),.7,'1.25, 1.24, 1.22, 1'); std('asfalto_velho','asfalto',q(5),.7,'3.4, 3.6, 3.8, 1'); std('paralelo','paralelo',q(2.3),1.2); std('calcada','calcada',q(2.6),.8); std('calcada_pista','calcada',q(2.6),.8)
std('areia','areia',q(6),.8); std('grama','grama',q(5),1.); std('cimento','cimento',q(7),.8); std('chao_longe','grama',q(14),.6); std('cais','cais',q(4.5),1.1); std('rocha','rocha',q(3.5),1.4,'1.5, 1.4, 1.25, 1')
std('lama','lama',q(5),1.); std('mata','mata',q(9),1.5,'1.15, 1.15, 1.1, 1'); std('reboco','reboco',q(4),.8); std('pedra','pedra',q(2.5),.9); std('moldura','reboco',q(2.2),.22,'1.08, 1.08, 1.08, 1'); std('azulejo','azulejo',q(1.12),.5); std('telha','telha',(1/1.76,1/2.4),1.3); std('telha_longe','telha',(1/1.76,1/2.4),1.); std('laje','concreto',q(4),.8,'.9, .88, .85, 1'); std('laje_longe','concreto',q(4),.6,'.9, .88, .85, 1'); std('concreto','concreto',q(4),.8); std('madeira','madeira',q(1),.9)
std('ceramica','pedra',q(1.5),.5,roughness=.45,clearcoat_enabled=True,clearcoat=.5,clearcoat_roughness=.25); std('louca','micro_plastico',q(.35),.35,'.823, .800, .757, 1',roughness=.97,clearcoat_enabled=True,clearcoat=.5,clearcoat_roughness=.25); std('tronco','madeira',(2,.6),1.2); std('palha','madeira',(3,3),1.6); std('piso_marco','pedra',q(2),.5,roughness=.5)
std('metal_velho','micro_metal',q(.7),.7,metallic=.25); std('bronze','micro_metal',q(.8),.6,metallic=.75); std('metal','micro_metal',q(.5),.45,metallic=.95,roughness=.8); std('ferro','micro_metal',q(.5),.6,metallic=.45); std('ouro','micro_metal',q(.6),.35,metallic=.95,roughness=.75,emission_enabled=True,emission='Color(.35, .22, .02, 1)')
std('plastico','micro_plastico',q(.35),.35,rim_enabled=True,rim=.25,rim_tint=.6); std('tecido_pop','micro_tecido',q(.45),.55,rim_enabled=True,rim=.35,rim_tint=.8); std('tecido_gala','micro_tecido',q(.24),.20,rim_enabled=True,rim=.16,rim_tint=.8); std('tecido','micro_tecido',q(.6),.6,cull_mode=2,backlight_enabled=True,backlight='Color(.4, .4, .4, 1)'); std('brilho',metallic=.55,roughness=.25)
std('lataria','micro_pintura',q(.9),.25,metallic=.2,clearcoat_enabled=True,clearcoat=1.0,clearcoat_roughness=.04,rim_enabled=True,rim=.2,rim_tint=.7); std('borracha','micro_borracha',q(.4),.8); std('couro','micro_couro',q(.32),.7); std('pele','micro_pele',q(.35),.45,subsurf_scatter_enabled=True,subsurf_scatter_strength=.32,subsurf_scatter_skin_mode=True,rim_enabled=True,rim=.25,rim_tint=.8); std('pelo','micro_tecido',q(.3),.9,backlight_enabled=True,backlight='Color(.12, .10, .08, 1)',rim_enabled=True,rim=.5,rim_tint=.7); std('toco','micro_fibra',q(.30),.85,roughness=.62,rim_enabled=True,rim=.18,rim_tint=.8); std('tecido_felpa','micro_tecido',q(.3),.8,cull_mode=2,backlight_enabled=True,backlight='Color(.10, .10, .10, 1)'); std('tecido_fita',roughness=.22,metallic=.12,cull_mode=2,backlight_enabled=True,backlight='Color(.45, .45, .45, 1)',rim_enabled=True,rim=.5,rim_tint=.9); std('olho',roughness=.06,clearcoat_enabled=True,clearcoat=1.0,clearcoat_roughness=.02); std('massa','micro_pele',q(.3),.6,subsurf_scatter_enabled=True,subsurf_scatter_strength=.25); std('tinta','micro_pintura',q(.8),.4,roughness=1)
std('vidro_escuro',metallic=.6,roughness=.05); std('vidro_simples',cor='1, 1, 1, .38',transparency=1,metallic=.3,roughness=.04,cull_mode=2)
std('farol',roughness=.1,emission_enabled=True,emission='Color(1, .92, .7, 1)',emission_energy_multiplier=1.6); std('farol_off',shading_mode=0); std('lanterna',roughness=.2,emission_enabled=True,emission='Color(1, .06, .03, 1)',emission_energy_multiplier=1.2)
std('emissivo_suave',emission_enabled=True,emission='Color(1, .9, .7, 1)',emission_energy_multiplier=.35); std('emissivo_letra',emission_enabled=True,emission='Color(1, 1, 1, 1)',emission_energy_multiplier=.9); std('esq_escura',roughness=.6)
open(f'{D}/gradil.tres','w').write(f'[gd_resource type="StandardMaterial3D" load_steps=2 format=3]\n\n[ext_resource type="Texture2D" path="{T}gradil.png" id="1"]\n\n[resource]\ntransparency = 2\nalpha_scissor_threshold = 0.4\ncull_mode = 2\nalbedo_texture = ExtResource("1")\nmetallic = 0.4\nroughness = 0.5\n')
open(f'{D}/faixa.tres','w').write(f'[gd_resource type="StandardMaterial3D" load_steps=2 format=3]\n\n[ext_resource type="Texture2D" path="{T}faixa.png" id="1"]\n\n[resource]\nalbedo_texture = ExtResource("1")\nroughness = 0.75\ntexture_filter = 5\n')
sh('pista','pista',dict(asf_cor='asfalto_cor',asf_nor='asfalto_nor',asf_rug='asfalto_rug',par_cor='paralelo_cor',par_nor='paralelo_nor',par_rug='paralelo_rug',ruido='ruido')); sh('fachada','fachada',dict(parede='reboco_cor')); sh('parede','parede',dict(cor='reboco_cor',nor='reboco_nor')); sh('parede_nova','parede',dict(cor='reboco_cor',nor='reboco_nor'),descasca=0.0); sh('esquadria','esquadria'); sh('cobogo','cobogo'); sh('lampada','lampada'); sh('gente','gente'); sh('caixa_item','caixa_item')
sh('folha_palma','folha',dict(tex='folha_palma'),forca=.3,corte=.4,enche=.08,rente=0.0); sh('folha_tufo','folha',dict(tex='folha_tufo'),forca=.1,corte=.4); sh('folha_larga','folha',dict(tex='folha_larga'),forca=.1,corte=.4); sh('folha_miuda','folha',dict(tex='folha_miuda'),forca=.14,corte=.36); sh('folha_flor','folha',dict(tex='folha_flor'),forca=.1,corte=.4,flor='Vector3(0, 0, 0)'); sh('folha_flama','folha',dict(tex='folha_flor'),forca=.12,corte=.4,flor='Vector3(0.95, 0.09, 0.02)'); sh('bandeirinha','bandeirinha',{}); sh('agua','agua',dict(ondas='agua_nor',ruido='ruido')); sh('ceu','ceu',dict(ruido='ruido'))

sh('bicho','bicho',{}); sh('chao_vivo','chao_vivo',{})      # cena viva: bichos, capim e folhas soltas
# Torre de Cristal e esculturas de Brennand (tools/torre.py): metade azulejo, metade tijolo, em cinza; a cor vem dos vértices
open(f'{D}/azulejo_torre.tres','w').write(f'''[gd_resource type="StandardMaterial3D" load_steps=2 format=3]

[ext_resource type="Texture2D" path="{T}azulejo_torre.png" id="1"]

[resource]
albedo_color = Color(1.816, 1.816, 1.816, 1)
albedo_texture = ExtResource("1")
vertex_color_use_as_albedo = true
vertex_color_is_srgb = true
roughness = 0.95
roughness_texture = ExtResource("1")
roughness_texture_channel = 0
metallic_specular = 0.35
texture_filter = 5
metadata/rug = {media('azulejo_torre','')}
''')
# material do Quackbo original: cor, normal e ORM do modelo original do autor do jogo
open(f'{D}/quackbo.tres','w').write(f'''[gd_resource type="StandardMaterial3D" load_steps=4 format=3]

[ext_resource type="Texture2D" path="res://texturas/quackbo_cor.png" id="1"]
[ext_resource type="Texture2D" path="res://texturas/quackbo_nor.png" id="2"]
[ext_resource type="Texture2D" path="res://texturas/quackbo_orm.png" id="3"]

[resource]
albedo_texture = ExtResource("1")
roughness_texture = ExtResource("3")
roughness_texture_channel = 1
ao_enabled = true
ao_light_affect = 0.3
ao_texture = ExtResource("3")
normal_enabled = true
normal_texture = ExtResource("2")
subsurf_scatter_enabled = true
subsurf_scatter_strength = 0.04
rim_enabled = true
rim = 0.08
rim_tint = 1.0
metallic_specular = 0.28
''')
