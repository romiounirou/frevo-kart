"""Junta as partes de testes/todas_ruas.gd e diz quantas ruas de cada cidade viram pista.  python3 testes/todas_ruas.py pasta"""
import sys, json, glob
R = [r for f in sorted(glob.glob(sys.argv[1] + "/ruas_*.json")) for r in json.load(open(f))]; ruim = [r for r in R if not r[3]]
for o, n in ((0, "Recife"), (1, "Olinda")):
    l = [r for r in R if bool(r[2]) == bool(o)]; pela = [r for r in l if r[3] and not r[4]]; viz = sorted(r[5] for r in l if r[3] and r[4]); t = sorted(r[7] for r in l)
    print(f"{n}: {len(l)} ruas; {len(pela)} com a volta passando por elas ({len(pela) / len(l) * 100:.1f}%), {len(viz)} pela esquina ou rua vizinha" + (f" (metade a menos de {viz[len(viz) // 2]:.0f} m, 95% a menos de {viz[int(len(viz) * .95)]:.0f} m, pior {viz[-1]:.0f} m)" if viz else "") + f", {len([r for r in l if not r[3]])} sem volta; procura: metade em até {t[len(t) // 2]:.0f} ms, pior {t[-1]:.0f} ms")
for r in ruim[:60]: print("   sem volta:", r[0] + ",", r[1] + ",", "Olinda" if r[2] else "Recife")
for r in sorted((r for r in R if r[3] and r[4]), key=lambda r: -r[5])[:12]: print(f"   a mais distante: {r[0]}, {r[1]}: {r[5]:.0f} m")
print("TODAS AS RUAS:", "PASSOU" if not ruim else f"FALHOU em {len(ruim)}"); sys.exit(len(ruim) > 0)
