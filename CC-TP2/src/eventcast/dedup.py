"""Eliminação de duplicados (G2, exactly-once no registo).

A chave de uma publicação é (tópico, message_id): dois publicadores nunca
partilham um tópico, e o message_id é um contador por tópico (1, 2, 3, ...).

Por tópico guarda-se um PISO (todos os identificadores <= piso já foram vistos) e o
conjunto dos vistos acima do piso. Assim a memória fica limitada: quando os
identificadores chegam seguidos, o piso sobe e o conjunto fica quase vazio; e o piso
nunca fica mais do que `window` identificadores abaixo do maior visto, o que cobre
também um subscritor que começou a receber a meio (subscrição tardia).

Pressuposto: uma retransmissão chega sempre pouco depois do original (o emissor não
avança mais do que a janela, no máximo 32 seq, enquanto algo está por confirmar), logo
um identificador mais de `window` abaixo do maior já visto só pode ser um duplicado.

Não é thread-safe: cada tabela é usada por uma só thread.
"""

WINDOW = 1024


class _Visto:
    __slots__ = ("piso", "acima", "maior")

    def __init__(self):
        self.piso = 0           # message_id comeca em 1
        self.acima = set()      # vistos com id > piso
        self.maior = 0


class DedupTable:
    def __init__(self, window=WINDOW):
        self._window = window
        self._topicos = {}

    def check_and_mark(self, topic, message_id):
        """True se (topic, message_id) já foi visto (duplicado); senão regista-o
        e devolve False."""
        t = self._topicos.get(topic)
        if t is None:
            t = self._topicos[topic] = _Visto()
        if message_id <= t.piso or message_id in t.acima:
            return True
        t.acima.add(message_id)
        if message_id > t.maior:
            t.maior = message_id
        while t.piso + 1 in t.acima:                  # identificadores seguidos: sobe o piso
            t.piso += 1
            t.acima.discard(t.piso)
        if t.maior - t.piso > self._window:           # limita a memória
            t.piso = t.maior - self._window
            t.acima = {x for x in t.acima if x > t.piso}
        return False

    def size(self):
        """Número de identificadores guardados (para testes)."""
        return sum(len(t.acima) for t in self._topicos.values())
