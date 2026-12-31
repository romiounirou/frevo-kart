"""Deixa os ajustes gerais do projeto iguais aos do celular, na cópia que vira APK (nunca no projeto).
Uso: python3 tools/ajustes_celular.py /pasta/da/copia
O nome de cada shader pronto leva o texto dele, e alguns ajustes entram nesse texto. O Godot tem valores próprios para celular ("ajuste.mobile"), mas quem exporta é um
computador e usa os gerais: o aparelho não acharia nenhum shader da cena no pacote e compilaria tudo de novo. No aparelho os dois valores são o mesmo, e nada muda na imagem.
Prova: tools/simula_celular.sh e testes/shaders_prontos.py."""
import re,sys
IGUAIS={'reflections/sky_reflections/texture_array_reflections':'false','reflections/sky_reflections/ggx_samples':'16','reflections/reflection_atlas/reflection_size':'128','shading/overrides/force_lambert_over_burley':'true','lights_and_shadows/directional_shadow/soft_shadow_filter_quality':'0','lights_and_shadows/positional_shadow/soft_shadow_filter_quality':'0','environment/glow/upscale_mode':'0'}
def aplica(arq):
    t=open(arq,encoding='utf-8').read(); i=t.index('[rendering]\n')+len('[rendering]\n'); j=t.find('\n[',i); j=len(t) if j<0 else j; b=t[i:j]
    v=dict(IGUAIS); v.update({m[1]:m[2] for m in re.finditer(r'^([\w/]+)\.mobile=(.*)$',b,re.M)})      # os que o projeto já escolheu para o celular valem mais
    for k,x in v.items():
        b,n=re.subn(rf'^{re.escape(k)}=.*$',lambda _:f'{k}={x}',b,flags=re.M)
        if not n: b='\n'+f'{k}={x}'+b if b.startswith('\n') else f'\n{k}={x}\n'+b
    open(arq,'w',encoding='utf-8').write(t[:i]+b+t[j:]); return v
if __name__=='__main__':
    v=aplica(sys.argv[1]+'/project.godot'); print('ajustes do celular na cópia:',len(v))
