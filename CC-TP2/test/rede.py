"""Auxiliar dos testes com processos reais: lança brokers, publicadores e
subscritores pelo mesmo ponto de entrada do run.sh, com configurações geradas numa
diretoria temporária e portas livres em 127.0.0.1."""
import os
import socket
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RUN = os.path.join(HERE, "..", "run.sh")


def free_port(kind):
    s = socket.socket(socket.AF_INET, kind)
    s.bind(("127.0.0.1", 0))
    p = s.getsockname()[1]
    s.close()
    return p


def lines(path):
    if not os.path.exists(path):
        return []
    with open(path) as f:
        return [l.split() for l in f.read().splitlines()]


def pares(linhas):
    """(tópico, message_id): identifica uma publicação em todos os registos."""
    return [(l[2], l[3]) for l in linhas]


class Rede:
    def __init__(self, tmp, env=None):
        self.tmp = tmp
        self.env = dict(os.environ, **(env or {}))
        self.procs = {}
        self.ctrl = {}                     # broker -> porta de controlo

    def _launch(self, name, role, conf):
        path = os.path.join(self.tmp, name + ".conf")
        with open(path, "w") as f:
            f.write(conf)
        # invocado a partir de outra diretoria, como no banco de testes
        self.procs[name] = subprocess.Popen(
            ["bash", RUN, role, "--id", name, "--config", path],
            stderr=subprocess.PIPE, text=True, env=self.env, cwd="/")

    def reserve(self, name):
        self.ctrl[name] = free_port(socket.SOCK_STREAM)

    def broker(self, name, peers=(), duration=20, evict_after=5):
        if name not in self.ctrl:
            self.reserve(name)
        conf = (f"bind = 127.0.0.1\ncontrol_port = {self.ctrl[name]}\n"
                f"data_port = {free_port(socket.SOCK_DGRAM)}\n"
                f"duration = {duration}\nevict_after = {evict_after}\n")
        for p in peers:
            conf += f"peer = 127.0.0.1:{self.ctrl[p]}\n"
        self._launch(name, "broker", conf)

    def subscriber(self, name, broker, filters=(), duration=15, at=()):
        conf = (f"broker_control = 127.0.0.1:{self.ctrl[broker]}\n"
                f"log = {self.tmp}/{name}.log\nduration = {duration}\n")
        conf += "".join(f"subscribe = {f} qos={q}\n" for f, q in filters)
        conf += "".join(f"at = {a}\n" for a in at)
        self._launch(name, "subscriber", conf)

    def publisher(self, name, broker, flows, start_after=2, drain=8):
        conf = (f"broker_control = 127.0.0.1:{self.ctrl[broker]}\n"
                f"log = {self.tmp}/{name}.log\nstart_after = {start_after}\n"
                f"drain = {drain}\n")
        conf += "".join(f"publish = {t} qos={q} count={c} rate={r}\n"
                        for t, q, c, r in flows)
        self._launch(name, "publisher", conf)

    def log(self, name):
        return lines(f"{self.tmp}/{name}.log")

    def wait(self, timeout=90):
        erros = {}
        try:
            for n, p in self.procs.items():
                erros[n] = p.communicate(timeout=timeout)[1]
        finally:
            self.close()
        for n, p in self.procs.items():
            assert p.returncode == 0, f"{n}: {erros.get(n)}"
        return erros

    def close(self):
        for p in self.procs.values():
            if p.poll() is None:
                p.terminate()
        for p in self.procs.values():
            try:
                p.wait(timeout=5)
            except subprocess.TimeoutExpired:
                p.kill()
                p.wait(timeout=5)


sys.path.insert(0, HERE)
