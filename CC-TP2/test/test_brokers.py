"""Fase 4 com processos reais: três brokers em linha, b1 — b2 — b3.

pub1 liga-se a b1; os subscritores a b3 (dois saltos) e a b2. Verifica:
  - entrega a dois saltos, com a garantia pedida (G2 sem repetições, mesmo com perda);
  - subscrição feita depois do arranque (at) num broker distante: recebe daí em diante;
  - unsubscribe (at): deixa de receber;
  - propagação de subscrições: um tópico que ninguém pediu não sai de b1;
  - flooding (BROKER_FORWARDING=flood) entrega o mesmo, mas a mais custo por ligação.

Correr (cerca de 1 min):  python3 test/test_brokers.py
"""
import os
import re
import sys
import tempfile
import unittest
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rede import Rede, pares                    # noqa: E402

TEMP = "north/station7/temperature"
HUM = "north/station7/humidity"
EAST = "east/station1/pm25"                    # ninguém subscreve


def enviados_para(erros_broker, vizinho_porta=None):
    """Datagramas de dados enviados a cada vizinho (linhas 'vizinho ... desligado')."""
    return [int(m) for m in re.findall(r"dados enviados=(\d+)", erros_broker)]


def cenario(env):
    tmp = tempfile.mkdtemp()
    r = Rede(tmp, env=env)
    for b in ("b1", "b2", "b3"):
        r.reserve(b)
    r.broker("b1", peers=["b2"], duration=20)
    r.broker("b2", peers=["b1", "b3"], duration=20)
    r.broker("b3", peers=["b2"], duration=20)
    r.subscriber("sub1", "b3", [("north/station7/*", 1), (HUM, 2)], duration=17)
    r.subscriber("late", "b3", [], duration=17,
                 at=[f"6 subscribe={TEMP} qos=1"])
    r.subscriber("unsub", "b2", [(TEMP, 1)], duration=17,
                 at=[f"6 unsubscribe={TEMP}"])
    # start_after=3: as sessões entre brokers e as rotas já estão estabelecidas
    r.publisher("pub1", "b1", [(TEMP, 1, 80, 10), (HUM, 2, 80, 10),
                               (EAST, 1, 40, 5)], start_after=3, drain=6)
    erros = r.wait()
    return r, erros


class TestBrokers(unittest.TestCase):
    def verificar_entregas(self, r, erros):
        pub = r.log("pub1")
        temp = [p for p in pares(pub) if p[0] == TEMP]
        hum = [p for p in pares(pub) if p[0] == HUM]
        self.assertEqual(len(temp), 80)

        sub1 = r.log("sub1")
        self.assertEqual(set(pares(sub1)), set(temp) | set(hum), erros["b3"])
        c = Counter(l[3] for l in sub1 if l[2] == HUM)
        self.assertTrue(all(v == 1 for v in c.values()), "G2 repetiu")
        self.assertFalse(any(l[2] == EAST for l in sub1))

        # subscrição tardia em b3: recebe a partir de então, não desde o início
        late = r.log("late")
        mids = sorted({int(l[3]) for l in late})
        self.assertTrue(late, erros["late"])
        self.assertGreater(mids[0], 10)               # aos 6 s já iam ~30 publicadas
        self.assertEqual(mids, list(range(mids[0], 81)))   # e daí em diante, todas

        # unsubscribe em b2: recebe o início e deixa de receber
        uns = sorted({int(l[3]) for l in r.log("unsub")})
        self.assertTrue(uns)
        self.assertEqual(uns[0], 1)
        self.assertLess(uns[-1], 60)

    def test_propagacao_de_subscricoes(self):
        r, erros = cenario({})
        self.verificar_entregas(r, erros)
        # b1 só tem o vizinho b2: envia-lhe temperatura e humidade, não 'east'
        (b1_b2,) = enviados_para(erros["b1"])
        self.assertEqual(b1_b2, 160, erros["b1"])
        self.assertRegex(erros["b1"], r"rotas enviadas=0 recebidas=[1-9]")

    def test_propagacao_sob_perda(self):
        r, erros = cenario(dict(EVENTCAST_LOSS="0.15", EVENTCAST_SEED="5"))
        self.verificar_entregas(r, erros)
        self.assertRegex(erros["b1"], r"retx=[1-9]")

    def test_flooding_custa_mais(self):
        r, erros = cenario({"BROKER_FORWARDING": "flood"})
        self.verificar_entregas(r, erros)
        (b1_b2,) = enviados_para(erros["b1"])
        self.assertEqual(b1_b2, 200)                  # vai tudo, até 'east'
        self.assertNotRegex(erros["b2"], r"rotas enviadas=[1-9]")


if __name__ == "__main__":
    unittest.main(verbosity=2)
