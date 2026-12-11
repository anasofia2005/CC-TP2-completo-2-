"""Fase 3 com processos reais: G2 (exactly-once no registo) contra G1, sob perda.

Um broker, um publicador com um fluxo qos=2 e outro qos=1, e subscritores:
  sub_g2   pede o fluxo qos=2 com qos=2      -> nunca regista a mesma publicação duas vezes
  sub_g1   pede o fluxo qos=1 com qos=1      -> regista tudo, e algumas repetições
  sub_min  pede o fluxo qos=2 com qos=1      -> a entrega tem a garantia mais fraca (G1)
  sub_sob  north/station7/* qos=1 e north/station7/humidity qos=2 (sobrepostos)
           -> humidade com qos 2 (uma cópia, sem repetições); temperatura em G1

Correr (cerca de 1 min):  python3 test/test_g2.py
"""
import os
import sys
import tempfile
import unittest
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rede import Rede, pares                    # noqa: E402

HUM = "north/station7/humidity"
TEMP = "north/station7/temperature"
LOSS = dict(EVENTCAST_LOSS="0.2", EVENTCAST_SEED="11")


def repetidas(linhas, topic):
    c = Counter(l[3] for l in linhas if l[2] == topic)
    return sum(1 for v in c.values() if v > 1)


class TestG2(unittest.TestCase):
    def test_g2_sem_repeticoes_g1_com_repeticoes(self):
        with tempfile.TemporaryDirectory() as tmp:
            r = Rede(tmp, env=LOSS)
            r.broker("b1", duration=26, evict_after=10)
            r.subscriber("sub_g2", "b1", [(HUM, 2)], duration=20)
            r.subscriber("sub_g1", "b1", [(TEMP, 1)], duration=20)
            r.subscriber("sub_min", "b1", [(HUM, 1)], duration=20)
            r.subscriber("sub_sob", "b1", [("north/station7/*", 1), (HUM, 2)],
                         duration=20)
            r.publisher("pub1", "b1", [(HUM, 2, 150, 50), (TEMP, 1, 150, 50)],
                        drain=12)
            erros = r.wait()
            pub = r.log("pub1")
            hum = {p for p in pares(pub) if p[0] == HUM}
            temp = {p for p in pares(pub) if p[0] == TEMP}

            g2 = r.log("sub_g2")
            self.assertEqual(set(pares(g2)), hum, erros["b1"])
            self.assertEqual(len(g2), len(hum), "G2 com publicação repetida")

            g1 = r.log("sub_g1")
            self.assertEqual(set(pares(g1)), temp)
            self.assertGreater(repetidas(g1, TEMP), 0,
                               "G1 sem repetições: estaria a eliminar duplicados")

            # qos do fluxo 2, da subscrição 1: entrega em G1, com repetições
            mn = r.log("sub_min")
            self.assertEqual(set(pares(mn)), hum)
            self.assertGreater(repetidas(mn, HUM), 0)

            # filtros sobrepostos: uma cópia por publicação; humidade com o qos mais forte
            sob = r.log("sub_sob")
            self.assertEqual(set(pares(sob)), hum | temp)
            self.assertEqual(repetidas(sob, HUM), 0)
            self.assertGreater(repetidas(sob, TEMP), 0)

            self.assertIn("duplicadas descartadas=", erros["sub_g2"])
            self.assertIn("por confirmar=0", erros["pub1"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
