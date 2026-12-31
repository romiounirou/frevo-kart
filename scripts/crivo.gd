class_name Crivo
## O que vem de fora (outro aparelho, o serviço de códigos, um arquivo) passa por aqui antes de ser usado. Cada função devolve sempre o tipo que promete, venha o que vier.
## Em GDScript, comparar texto com número ou pedir int() de uma lista interrompe a função no meio: bastaria uma mensagem torta para deixar a sala pela metade.
## Não precisam de crivo: x in lista, dicionario.has(x), str(x) e x is Tipo.

static func sim(x) -> bool: return x is bool and x
static func num(x, senao := 0, de := -0x7fffffff, ate := 0x7fffffff) -> int: return clampi(int(clampf(float(x), -9e15, 9e15)) if x is float else int(x), de, ate) if x is int or x is float and is_finite(x) or x is String and x.is_valid_int() else senao
static func txt(x, n := 200) -> String: return str(x).left(n) if x is String or x is StringName else ""
static func lista(x, n := 40) -> Array: return x.slice(0, n) if x is Array else []
## O que o texto diz, ou null se não for JSON. O JSON.parse_string() do motor escreve um erro no diário a cada texto torto; aqui, não.
static func json(x: String) -> Variant: var j := JSON.new(); return j.data if x.length() < 200000 and j.parse(x) == OK else null
