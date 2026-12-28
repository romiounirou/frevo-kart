"""Guarda as imagens no arquivo e acrescenta uma mudança a mudancas.json. Chamado por atualiza.sh."""
import sys, json, os, shutil, datetime, re, unicodedata
AQ = os.path.dirname(os.path.abspath(__file__)); J = AQ + '/mudancas.json'
tit, tx, *img = sys.argv[1:]; M = json.load(open(J, encoding='utf8')); hoje = datetime.date.today().strftime('%d/%m/%Y')
apelido = re.sub(r'[^a-z0-9]+', '_', unicodedata.normalize('NFD', tit.lower()).encode('ascii', 'ignore').decode()).strip('_')[:40]; nomes = []
for k, f in enumerate(img):
    if not os.path.exists(f) and os.path.exists(f'{AQ}/arquivo/{f}'): f = f'{AQ}/arquivo/{f}'      # basta o nome de uma imagem já guardada
    if not os.path.exists(f): sys.exit(f'imagem não encontrada: {f}')
    if os.path.dirname(os.path.abspath(f)) == AQ + '/arquivo': nomes.append(os.path.basename(f)); continue
    n = f'mudanca_{len(M) + 1:02d}_{apelido}_{k + 1}{os.path.splitext(f)[1].lower()}'; shutil.copy(f, f'{AQ}/arquivo/{n}'); nomes.append(n)
M.append(dict(quando=hoje, titulo=tit, texto=tx, imagens=nomes)); json.dump(M, open(J, 'w', encoding='utf8'), ensure_ascii=False, indent=1); print('Registrada a mudança', len(M))
