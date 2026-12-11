"""Encaminhamento entre brokers (fase 4): propagação de subscrições.

Cada broker guarda, por vizinho, os filtros que esse vizinho lhe anunciou com
ROUTE_ADD: "do meu lado há quem queira isto". É uma tabela de encaminhamento sobre
prefixos — aprendida de um vizinho, consultada a cada publicação, com o vizinho
como próximo salto.

O que um broker anuncia a um vizinho V é a união dos filtros dos seus subscritores
locais com os filtros aprendidos dos OUTROS vizinhos (split horizon: nunca devolve a
V o que aprendeu de V). Numa linha de brokers isto chega para não haver ciclos.

Sumarização: um filtro coberto por outro mais largo com qos igual ou superior não é
anunciado (north/station7/* não segue se já segue north/*), como uma rota agregada.
"""
from broker.subscriptions import match_keys


def covers(wide, narrow):
    """True se o filtro `wide` (terminado em /*) apanha tudo o que `narrow` apanha."""
    if wide == narrow or not wide.endswith("/*"):
        return False
    prefix = wide[:-1]                     # 'north/*' -> 'north/'
    return narrow.startswith(prefix)


def summarize(filters):
    """{filtro: qos} -> o mesmo sem os filtros cobertos por outro de qos >= ao seu."""
    out = {}
    for flt, qos in filters.items():
        coberto = False
        for other, other_qos in filters.items():
            if other_qos >= qos and covers(other, flt):
                coberto = True
                break
        if not coberto:
            out[flt] = qos
    return out


def merge(into, filters):
    """Junta `filters` a `into`, ficando com o qos mais forte de cada filtro."""
    for flt, qos in filters.items():
        if qos > into.get(flt, 0):
            into[flt] = qos


def interest(routes, topic):
    """O qos mais forte com que algum filtro de `routes` apanha `topic` (0 se nenhum).
    Com profundidade fixa, só há 3 chaves possíveis: 3 consultas por publicação."""
    best = 0
    for key in match_keys(topic):
        q = routes.get(key, 0)
        if q > best:
            best = q
    return best


def diff(old, new):
    """Mensagens a enviar para passar de `old` a `new`: (adicionar, retirar)."""
    add = {f: q for f, q in new.items() if old.get(f) != q}
    remove = [f for f in old if f not in new]
    return add, remove
