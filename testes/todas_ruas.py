"""Junta as partes de testes/todas_ruas.gd e diz quantas ruas de cada cidade viram pista.  python3 testes/todas_ruas.py pasta"""
import sys, json, glob
R = [r for f in sorted(glob.glob(sys.argv[1] + "/ruas_*.json")) for r in json.load(open(f))]; ruim = [r for r in R if not r[3]]
meio = lambda l, q=.5: sorted(l)[min(len(l) - 1, int(len(l) * q))] if l else 0
for o, n in ((0, "Recife"), (1, "Olinda")):
    l = [r for r in R if bool(r[2]) == bool(o)]; tem = [r for r in l if r[3]]; viz = [r for r in tem if r[4]]; volta = [r for r in tem if not r[8]]; ponta = [r for r in tem if r[8]]; t = [r[7] for r in l]
    print(f"{n}: {len(l)} ruas; {len(volta)} com volta ({len(volta) / len(l) * 100:.1f}%), {len(ponta)} de ponta a ponta ({len(ponta) / len(l) * 100:.1f}%), {len(l) - len(tem)} sem corrida")
    print(f"   começam na própria rua {len(tem) - len(viz)}; pela esquina ou rua vizinha {len(viz)} (metade a menos de {meio([r[5] for r in viz]):.0f} m, 95% a menos de {meio([r[5] for r in viz], .95):.0f} m)")
    for q, k in ((volta, "volta"), (ponta, "de ponta a ponta")):
        if q: print(f"   {k}: metade tem mais de {meio([r[6] for r in q])} m, a menor {min(r[6] for r in q)} m, a maior {max(r[6] for r in q)} m")
    print(f"   a procura leva {meio(t):.0f} ms na metade das vezes, 95% abaixo de {meio(t, .95):.0f} ms, pior {max(t):.0f} ms")
for r in ruim[:60]: print("   sem corrida:", r[0] + ",", r[1] + ",", "Olinda" if r[2] else "Recife")
for r in sorted((r for r in R if r[3] and r[4]), key=lambda r: -r[5])[:12]: print(f"   a mais distante: {r[0]}, {r[1]}: {r[5]:.0f} m")
print("TODAS AS RUAS:", "PASSOU" if not ruim else f"FALHOU em {len(ruim)}"); sys.exit(len(ruim) > 0)
