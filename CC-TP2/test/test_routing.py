"""Fase 4, sem processos: mensagens entre brokers e tabela de encaminhamento.

Correr:  python3 test/test_routing.py
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src"))

from broker import routing                       # noqa: E402
from subcontrol import header as h               # noqa: E402


class TestMensagensBroker(unittest.TestCase):
    def test_hello_de_broker_leva_a_porta_de_controlo(self):
        body = h.pack_hello(h.ROLE_BROKER, 7311, "broker1", 7310)
        self.assertEqual(len(body), 4 + 7 + 2)
        self.assertEqual(h.unpack_hello_full(body),
                         (h.ROLE_BROKER, 7311, "broker1", 7310))
        self.assertEqual(h.unpack_hello(body), (h.ROLE_BROKER, 7311, "broker1"))

    def test_hello_de_cliente_nao_muda(self):
        body = h.pack_hello(h.ROLE_SUBSCRIBER, 9001, "sub1")
        self.assertEqual(h.unpack_hello_full(body),
                         (h.ROLE_SUBSCRIBER, 9001, "sub1", None))

    def test_hello_de_broker_truncado(self):
        body = h.pack_hello(h.ROLE_BROKER, 7311, "b1", 7310)
        with self.assertRaises(h.ProtocolError):
            h.unpack_hello_full(body[:-1])
        with self.assertRaises(ValueError):
            h.pack_hello(h.ROLE_BROKER, 7311, "b1")

    def test_route_add_e_del(self):
        add = h.pack_route_add(2, "north/*")
        self.assertEqual(add, bytes([2, 7]) + b"north/*")
        self.assertEqual(h.unpack_route_add(add), (2, "north/*"))
        dl = h.pack_route_del("north/*")
        self.assertEqual(h.unpack_route_del(dl), "north/*")
        with self.assertRaises(h.ProtocolError):
            h.unpack_route_add(add[:-1])
        with self.assertRaises(h.ProtocolError):
            h.unpack_route_add(bytes([3, 1]) + b"a")      # qos inválido
        with self.assertRaises(h.ProtocolError):
            h.unpack_route_del(b"")

    def test_route_add_no_cabecalho(self):
        msg = h.pack_msg(h.ROUTE_ADD, h.pack_route_add(1, "a/b/*"))
        self.assertEqual(h.unpack_header(msg[:4]), (h.ROUTE_ADD, 0, 7))


class TestTabelaEncaminhamento(unittest.TestCase):
    def test_covers(self):
        self.assertTrue(routing.covers("north/*", "north/station7/*"))
        self.assertTrue(routing.covers("north/*", "north/station7/temperature"))
        self.assertTrue(routing.covers("north/station7/*", "north/station7/humidity"))
        self.assertFalse(routing.covers("north/*", "north/*"))
        self.assertFalse(routing.covers("north/*", "northeast/s1/*"))
        self.assertFalse(routing.covers("north/station7/temperature",
                                        "north/station7/temperature"))

    def test_sumarizacao(self):
        f = {"north/*": 1, "north/station7/*": 1, "north/station8/humidity": 2,
             "south/s1/t": 1}
        # north/station8/humidity tem qos 2 e não pode ser absorvido por north/* qos 1
        self.assertEqual(routing.summarize(f),
                         {"north/*": 1, "north/station8/humidity": 2, "south/s1/t": 1})

    def test_interest_qos_mais_forte(self):
        routes = {"north/*": 1, "north/station7/humidity": 2}
        self.assertEqual(routing.interest(routes, "north/station7/humidity"), 2)
        self.assertEqual(routing.interest(routes, "north/station1/temperature"), 1)
        self.assertEqual(routing.interest(routes, "south/station1/temperature"), 0)

    def test_diff(self):
        add, rem = routing.diff({"a/*": 1, "b/*": 1}, {"a/*": 2, "c/*": 1})
        self.assertEqual(add, {"a/*": 2, "c/*": 1})
        self.assertEqual(rem, ["b/*"])
        self.assertEqual(routing.diff({"a/*": 1}, {"a/*": 1}), ({}, []))


if __name__ == "__main__":
    unittest.main(verbosity=2)
