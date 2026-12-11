"""G2 (exactly-once no registo) com processos reais sob perda.

Correr (demora cerca de 1 min):  python3 tests/test_g2.py
"""
import os
import re
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from test_perdas import Rede, lines, pares  # noqa: E402

PERDA = dict(EVENTCAST_LOSS="0.15", EVENTCAST_SEED="7")


def cenario(fluxo_qos, filtros, count=100, extra=None):
    with tempfile.TemporaryDirectory() as tmp:
        r = Rede(tmp, env=dict(PERDA, **(extra or {})), broker_dur=25)
        r.subscriber("sub1", filtros, duration=12)
        r.publisher("pub1", [("north/station7/temperature", fluxo_qos, count, 50)],
                    drain=10)
        erros = r.wait()
        return lines(f"{tmp}/pub1.log"), lines(f"{tmp}/sub1.log"), erros


class TestG2(unittest.TestCase):
    def test_g2_chega_tudo_e_sem_repeticoes(self):
        pub, sub, erros = cenario(2, [("north/station7/*", 2)])
        self.assertEqual(set(pares(sub)), set(pares(pub)), erros["broker"])
        self.assertEqual(len(sub), len(set(pares(sub))),
                         "G2: o registo tem a mesma publicação mais do que uma vez")
        # o broker eliminou retransmissões do publicador antes do fan-out
        self.assertRegex(erros["broker"], r"duplicados=[1-9]")

    def test_g2_tabela_do_subscritor_com_stop_and_wait(self):
        # com janela 1 cada ACK perdido gera um repetido: a tabela do subscritor tem de os apanhar
        pub, sub, erros = cenario(2, [("north/station7/*", 2)], count=40,
                                  extra={"EVENTCAST_WINDOW": "1"})
        self.assertEqual(set(pares(sub)), set(pares(pub)), erros["broker"])
        self.assertEqual(len(sub), len(set(pares(sub))))
        self.assertRegex(erros["sub1"], r"duplicadas descartadas=[1-9]")

    def test_subscricao_nao_eleva_a_garantia(self):
        # o fluxo é qos 1: mesmo com a subscrição qos 2 a entrega é G1, com repetidas
        pub, sub, erros = cenario(1, [("north/station7/*", 2)])
        self.assertEqual(set(pares(sub)), set(pares(pub)))
        self.assertGreater(len(sub), len(set(pares(sub))))

    def test_filtros_sobrepostos_usam_o_mais_forte(self):
        # fluxo qos 2; filtros qos 1 e qos 2 correspondem: entrega-se uma vez, com qos 2
        pub, sub, erros = cenario(2, [("north/station7/*", 1),
                                      ("north/station7/temperature", 2)])
        self.assertEqual(set(pares(sub)), set(pares(pub)))
        self.assertEqual(len(sub), len(set(pares(sub))))


if __name__ == "__main__":
    unittest.main(verbosity=2)
