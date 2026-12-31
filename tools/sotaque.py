"""Sotaque do Recife para o Kokoro: troca os sons que o eSpeak escreve (os do Sudeste) pelos que se ouvem na cidade.
S chiado no fim da sílaba (festa, três), T e D secos antes de I (noite, dia), R soprado (corrida, motor), E e O abertos antes da sílaba forte (coração, derrapou),
"ou" que vira "ô" (passou) e "ei" que vira "ê" antes de R, X e J (dinheiro). Ouça com: python3 tools/sotaque.py /pasta/do/kokoro saida.wav [voz] ["frase"]"""
import re,sys
def recife(f):
    A='[ˈˌ]?'
    f=re.sub(f'tʃ(?={A}[iyjɪ])','t',f); f=re.sub(f'dʒ(?={A}[iyjɪ])','d',f)                        # noite, dia
    f=re.sub(r'ɾə(?=[ˈˌ]?[^\WaeiouæɐɛɔʊɪyəɜAIOQSTWY])','h',f); f=re.sub(r'[rɾ](?=\s*[!?.,;:…]|\s*$)','h',f); f=re.sub(r'r(?=\s+[ˈˌ]?[^\WaeiouæɐɛɔʊɪyAIOQSTWY])','',f); f=f.replace('x','h')      # Ursa, motor!, quer dinheiro, corrida
    f=re.sub(r'ˈow(?!ˈ)','ˈo',f); f=re.sub(r'eɪ(?=[ɾʃʒ])','e',f)                                # passou, dinheiro
    f=re.sub(f's(?={A}[ptkf])','ʃ',f); f=re.sub(f'z(?={A}[bdɡmnlvɲʎh])','ʒ',f)                # festa, desde
    f=re.sub(r's(?=[!?.,;:…]|\s*$|\s+[ˈˌ]?[ptkf])','ʃ',f); f=re.sub(r'z(?=\s+[ˈˌ]?[bdɡmnlvh])','ʒ',f)      # três!, dois retornos
    f=re.sub(f'(?<![^\\s])e(?=ʃ{A}[ptk])','i',f)                                                  # está, esconde
    def palavra(m):
        p=m[0]; i=p.find('ˈ')
        if i<0: return p
        a,b=p[:i],p[i:]; forte=re.search('[aeiouɛɔæɐ]',b); forte=forte[0] if forte else 'a'
        def vogal(v):      # só a vogal simples: ditongo e nasal ficam como estão
            return {'e':'ɛ','o':'ɔ'}[v[0]]
        a=re.sub(r'[eo](?![ɪʊwŋ̃m])',vogal,a) if forte not in 'iu' or p.startswith(('hˌes','dˌe')) else re.sub(r'[eo](?![ɪʊwŋ̃m])',lambda v:{'e':'i','o':'u'}[v[0]],a) if p[0] in 'bs' else a
        return a+b
    return re.sub(r'[^\s!?.,;:…]+',palavra,f)
if __name__=='__main__':
    import soundfile as sf
    from kokoro_onnx import Kokoro
    k=Kokoro(f'{sys.argv[1]}/kokoro-v1.0.onnx',f'{sys.argv[1]}/voices-v1.0.bin'); t=sys.argv[4] if len(sys.argv)>4 else 'Eita, que festa bonita! Três, dois, um, simbora! O Recife está de noite e a corrida começou!'
    f=k.tokenizer.phonemize(t,'pt-br'); g=recife(f); print(f); print(g); x,sr=k.create(g,voice=sys.argv[3] if len(sys.argv)>3 else 'pm_alex',is_phonemes=True); sf.write(sys.argv[2],x,sr)
