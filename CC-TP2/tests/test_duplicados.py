"""Testes da tabela de duplicados (G2).  Correr:  python3 tests/test_duplicados.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                "..", "src"))
from eventcast.dedup import DedupTable  # noqa: E402

T = "north/station7/temperature"


class TestDedup(unittest.TestCase):
    def test_primeira_vez_nao_e_duplicado(self):
        d = DedupTable()
        self.assertFalse(d.check_and_mark(T, 1))

    def test_segunda_vez_e_duplicado(self):
        d = DedupTable()
        d.check_and_mark(T, 1)
        self.assertTrue(d.check_and_mark(T, 1))
        self.assertTrue(d.check_and_mark(T, 1))          # e as seguintes também

    def test_topicos_independentes(self):
        d = DedupTable()
        d.check_and_mark(T, 1)
        self.assertFalse(d.check_and_mark("north/station7/humidity", 1))

    def test_fora_de_ordem_nao_perde_nada(self):
        d = DedupTable()
        self.assertFalse(d.check_and_mark(T, 3))         # chega o 3 antes do 2 e do 1
        self.assertFalse(d.check_and_mark(T, 1))
        self.assertFalse(d.check_and_mark(T, 2))
        self.assertTrue(d.check_and_mark(T, 2))
        self.assertTrue(d.check_and_mark(T, 3))

    def test_ids_seguidos_mantem_a_memoria_pequena(self):
        d = DedupTable()
        for mid in range(1, 10001):
            self.assertFalse(d.check_and_mark(T, mid))
        self.assertEqual(d.size(), 0)                    # o piso subiu até ao fim
        self.assertTrue(d.check_and_mark(T, 5000))       # e continua a detetar repetidos

    def test_subscricao_tardia_tem_memoria_limitada(self):
        d = DedupTable(window=100)
        for mid in range(5000, 6000):                    # só recebe a partir do 5000
            self.assertFalse(d.check_and_mark(T, mid))
        self.assertLessEqual(d.size(), 100)              # nunca guarda mais do que a janela
        self.assertTrue(d.check_and_mark(T, 5999))       # recente: detetado
        self.assertTrue(d.check_and_mark(T, 5100))       # abaixo da janela: dado como visto

    def test_buraco_dentro_da_janela_nao_e_duplicado(self):
        d = DedupTable(window=100)
        for mid in list(range(1, 50)) + list(range(51, 80)):    # falta o 50
            d.check_and_mark(T, mid)
        self.assertFalse(d.check_and_mark(T, 50))        # o que se atrasou ainda é novo
        self.assertTrue(d.check_and_mark(T, 50))


if __name__ == "__main__":
    unittest.main(verbosity=2)
