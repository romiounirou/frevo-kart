"""tools/confere_pacote.py arquivo.apk|pacote.pck|jogo.zip: abre o que foi exportado e confere se os céus chegaram com imagem. Sai com erro se algum estiver preto."""
import sys,os,subprocess,tempfile,zipfile
a=os.path.abspath(sys.argv[1]); R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CEUS=sorted(f for f in os.listdir(R+'/texturas/ceus') if f.endswith(('.hdr','.png')))
with tempfile.TemporaryDirectory() as d:
    g=d+'/confere.gd'; open(g,'w').write('extends SceneTree\nfunc _init():\n\tvar ruim := 0\n\tfor n in %s:\n\t\tvar t = load("res://texturas/ceus/" + n); var s := 0.0\n\t\tif t:\n\t\t\tvar i: Image = t.get_image()\n\t\t\tfor k in 400: var c := i.get_pixel((k * 97) %% i.get_width(), (k * 31) %% i.get_height()); s += c.r + c.g + c.b\n\t\tprint(n, " ", t.get_size() if t else "FALTA", " soma ", snappedf(s, .01)); ruim += 0 if s > .5 else 1\n\tprint("PACOTE: ", "PASSOU" if ruim == 0 else "FALHOU"); quit(1 if ruim else 0)\n'%str(CEUS).replace("'",'"'))
    if a.endswith('.pck'): p=['--main-pack',a]
    else:
        z=zipfile.ZipFile(a); n=[x for x in z.namelist() if x.endswith('.pck')]
        if n: p=['--main-pack',z.extract(n[0],d)]
        else: z.extractall(d,[x for x in z.namelist() if x.startswith('assets/')]); p=['--path',d+'/assets']
    r=subprocess.run(['godot','--headless',*p,'-s',g],capture_output=True,text=True); print('\n'.join(l for l in r.stdout.split('\n') if 'soma' in l or 'PACOTE' in l)); sys.exit(0 if 'PASSOU' in r.stdout else 1)
