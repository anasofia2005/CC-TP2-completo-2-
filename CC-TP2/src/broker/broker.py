"""Broker: sessões SubControl, correspondência de filtros, entrega fiável por
subscritor e, na fase 4, encaminhamento entre brokers vizinhos.

Entre brokers correm os mesmos dois protocolos:
  - SubControl (TCP): HELLO com role=broker, e depois ROUTE_ADD/ROUTE_DEL para
    propagar o interesse (subscrições) de um lado para o outro;
  - EventCast (UDP): as publicações, confirmadas salto a salto como entre o broker e
    um subscritor (seq por salto; message_id inalterado de ponta a ponta).

BROKER_FORWARDING=flood (variável de ambiente, só para medir) troca a propagação de
subscrições por flooding com split horizon, para comparar o custo dos dois.
"""
import os
import random
import socket
import sys
import threading
import time

from broker import routing
from broker.subscriptions import SubscriptionTable, valid_filter, valid_topic
from eventcast import header as ev
from eventcast import transport
from eventcast.dedup import DedupTable
from eventcast.reliability import TICK, Receiver, Sender
from subcontrol import header as h
from subcontrol.framing import ConnectionClosed, recv_msg, send_msg

HANDSHAKE_TIMEOUT = 5.0     # s para o cliente enviar o HELLO
PEER_REPLY_TIMEOUT = 3.0    # s à espera do HELLO_ACK de um vizinho
PEER_RETRY = 0.5            # s entre tentativas de ligar a um vizinho
PEER_WAIT = 3.0             # s que o broker "maior" espera que o vizinho inicie
ROLE_NAMES = {h.ROLE_PUBLISHER: "publisher", h.ROLE_SUBSCRIBER: "subscriber",
              h.ROLE_BROKER: "broker"}


def _forwarding_mode():
    mode = os.environ.get("BROKER_FORWARDING", "routes").strip().lower()
    return "flood" if mode == "flood" else "routes"


def _endpoint_key(ip, port):
    """Chave comparável de um endpoint: quem tem a menor inicia a sessão."""
    try:
        return tuple(int(x) for x in ip.split(".")) + (port,)
    except ValueError:
        return (ip, port)


class ClientSession:
    def __init__(self, session_id, role, node_id, ip, udp_port, conn):
        self.session_id = session_id
        self.role = role
        self.node_id = node_id
        self.ip = ip
        self.udp_port = udp_port
        self.conn = conn
        self.topics = {}                 # publicador: tópico registado -> qos
        self.receiver = Receiver() if role == h.ROLE_PUBLISHER else None
        self.dedup = DedupTable() if role == h.ROLE_PUBLISHER else None   # G2: duplicados do publicador
        self.sender = None               # subscritor: estado de entrega próprio
        self.evicted = False
        self._tx_lock = threading.Lock()

    def send_tcp(self, msg_type, body=b""):
        with self._tx_lock:
            send_msg(self.conn, msg_type, body)


class PeerLink:
    """Sessão com um broker vizinho: uma ligação TCP e, no EventCast, um emissor e
    um recetor próprios (os dois sentidos usam o mesmo session_id)."""

    def __init__(self, key, name, ip, data_port, conn, session_id, udp):
        self.key = key                   # (ip, control_port) do vizinho
        self.name = name
        self.addr = (ip, data_port)      # de onde chegam e para onde vão os datagramas
        self.conn = conn
        self.session_id = session_id
        self.sender = Sender(lambda d: transport.sendto(udp, d, self.addr))
        self.receiver = Receiver()
        self.dedup = DedupTable()        # G2: não reencaminhar duas vezes a mesma publicação
        self.routes = {}                 # filtro -> qos que o vizinho anunciou
        self.announced = {}              # filtro -> qos que lhe anunciámos
        self.stats = {"ctrl_tx": 0, "ctrl_rx": 0, "route_tx": 0, "route_rx": 0,
                      "data_rx": 0}
        self._tx_lock = threading.Lock()

    def send_tcp(self, msg_type, body=b""):
        with self._tx_lock:
            send_msg(self.conn, msg_type, body)
            self.stats["ctrl_tx"] += 1


class Broker:
    def __init__(self, node_id, cfg):
        self.node_id = node_id
        self.bind = cfg.text("bind")
        self.control_port = cfg.integer("control_port")
        self.data_port = cfg.integer("data_port")
        self.duration = cfg.number("duration")
        self.evict_after = cfg.number("evict_after")
        self.peers = cfg.peers()
        self.mode = _forwarding_mode()
        self.sessions = {}
        self.links = {}                  # (ip, control_port) do vizinho -> PeerLink
        self.links_by_addr = {}          # (ip, data_port) do vizinho -> PeerLink
        self.table = SubscriptionTable()
        self.lock = threading.Lock()
        self.route_lock = threading.RLock()   # rotas aprendidas e anúncios
        self.udp = None
        self.end = None
        self.stats = {"rx": 0, "invalidos": 0, "descartados": 0, "expulsos": 0,
                      "duplicados": 0}
        self.totals = {"enviados": 0, "retx": 0, "recusados": 0}

    def log(self, msg):
        print(f"[broker {self.node_id}] {msg}", file=sys.stderr, flush=True)

    # ---- sessões -------------------------------------------------------------
    def _new_sid(self):
        """session_id aleatório, não nulo e único (chamar com self.lock)."""
        while True:
            sid = random.getrandbits(32)
            if sid and sid not in self.sessions and \
                    all(l.session_id != sid for l in self.links.values()):
                return sid

    def _new_session(self, role, node_id, ip, udp_port, conn):
        with self.lock:
            sid = self._new_sid()
            s = ClientSession(sid, role, node_id, ip, udp_port, conn)
            if role == h.ROLE_SUBSCRIBER:
                dest = (ip, udp_port)
                s.sender = Sender(
                    lambda d, dest=dest: transport.sendto(self.udp, d, dest))
            self.sessions[sid] = s
        return s

    def _accumulate(self, sender):
        for k in self.totals:
            self.totals[k] += sender.stats[k]

    def _drop(self, s):
        self.table.remove_session(s.session_id)
        with self.lock:
            self.sessions.pop(s.session_id, None)
        if s.sender:
            s.sender.clear()
            self._accumulate(s.sender)
        if s.role == h.ROLE_SUBSCRIBER:
            self._announce_all()

    def _session(self, sid):
        with self.lock:
            return self.sessions.get(sid)

    # ---- plano de controlo: um cliente por thread ---------------------------
    def serve_client(self, conn, addr):
        session = None
        try:
            conn.settimeout(HANDSHAKE_TIMEOUT)
            msg_type, _, body = recv_msg(conn)
            if msg_type != h.HELLO:
                raise h.ProtocolError("a primeira mensagem não é HELLO")
            role, udp_port, node_id, peer_ctrl = h.unpack_hello_full(body)
            if role == h.ROLE_BROKER:
                self._accept_peer(conn, addr, node_id, udp_port, peer_ctrl)
                return
            session = self._new_session(role, node_id, addr[0], udp_port, conn)
            session.send_tcp(h.HELLO_ACK,
                             h.pack_hello_ack(h.STATUS_OK, session.session_id,
                                              self.data_port))
            conn.settimeout(None)
            self.log(f"sessão {session.session_id:08X} "
                     f"{ROLE_NAMES[role]} {node_id} udp={addr[0]}:{udp_port}")
            while True:
                msg_type, _, body = recv_msg(conn)
                if msg_type == h.BYE:
                    session.send_tcp(h.BYE_ACK)
                    break
                self._handle(session, msg_type, body)
        except ConnectionClosed:
            pass
        except (h.ProtocolError, OSError) as e:
            self.log(f"ligação de {addr[0]} terminada: {e}")
        finally:
            if session:
                self._drop(session)
                self.log(f"sessão {session.session_id:08X} fechada")
            conn.close()

    def _handle(self, session, msg_type, body):
        changed = False
        if msg_type == h.REGISTER and session.role == h.ROLE_PUBLISHER:
            req_id, qos, topic = h.unpack_register(body)
            ok = qos in (1, 2) and valid_topic(topic)
            if ok:
                session.topics[topic] = qos
        elif msg_type == h.SUBSCRIBE and session.role == h.ROLE_SUBSCRIBER:
            req_id, qos, flt = h.unpack_subscribe(body)
            ok = qos in (1, 2) and valid_filter(flt) and not session.evicted
            if ok:
                self.table.add(session.session_id, flt, qos)
                changed = True
        elif msg_type == h.UNSUBSCRIBE and session.role == h.ROLE_SUBSCRIBER:
            req_id, flt = h.unpack_unsubscribe(body)
            self.table.remove(session.session_id, flt)
            ok = True
            changed = True
        else:
            raise h.ProtocolError(f"mensagem inesperada: tipo {msg_type}")
        session.send_tcp(h.REQ_ACK,
                         h.pack_req_ack(req_id,
                                        h.STATUS_OK if ok else h.STATUS_ERROR))
        if changed:
            self._announce_all()         # a subscrição propaga-se aos vizinhos

    # ---- vizinhos: estabelecimento da sessão --------------------------------
    def _i_initiate(self, key):
        """Se os dois se têm como peer, inicia o que tem o endpoint de controlo menor."""
        return _endpoint_key(self.bind, self.control_port) < _endpoint_key(*key)

    def _add_link(self, link):
        with self.lock:
            if link.key in self.links:
                return False
            self.links[link.key] = link
            self.links_by_addr[link.addr] = link
        self.log(f"vizinho {link.name} ligado: sessão {link.session_id:08X} "
                 f"dados={link.addr[0]}:{link.addr[1]}")
        return True

    def _remove_link(self, link):
        with self.lock:
            if self.links.get(link.key) is link:
                del self.links[link.key]
                self.links_by_addr.pop(link.addr, None)
        link.sender.clear()
        self._accumulate(link.sender)
        self._announce_all()             # o que vinha por ele deixa de vir

    def _accept_peer(self, conn, addr, node_id, data_port, peer_ctrl):
        """Lado que recebe o HELLO de um broker."""
        key = (addr[0], peer_ctrl)
        with self.lock:
            dup = key in self.links
            sid = self._new_sid()
        if dup:                          # já há sessão com este vizinho: recusa
            send_msg(conn, h.HELLO_ACK, h.pack_hello_ack(h.STATUS_ERROR, 0,
                                                         self.data_port))
            return
        link = PeerLink(key, f"{node_id} ({key[0]}:{key[1]})", addr[0], data_port, conn, sid, self.udp)
        # o HELLO_ACK segue antes de a ligação ficar visível: nenhum ROUTE_ADD o ultrapassa
        link.send_tcp(h.HELLO_ACK, h.pack_hello_ack(h.STATUS_OK, sid,
                                                    self.data_port))
        if not self._add_link(link):     # corrida rara: o outro lado também iniciou
            return
        conn.settimeout(None)
        self._serve_link(link)

    def _connect_peer(self, key):
        """Lado que inicia: liga-se ao plano de controlo do vizinho, como um cliente
        qualquer, e anuncia-se como broker (role=3) com a sua porta de dados."""
        if not self._i_initiate(key):
            # o vizinho deve iniciar; se não o fizer (não nos tem como peer), iniciamos nós
            limit = time.monotonic() + PEER_WAIT
            while time.monotonic() < min(limit, self.end):
                with self.lock:
                    if key in self.links:
                        return
                time.sleep(0.1)
        while time.monotonic() < self.end:
            with self.lock:
                if key in self.links:
                    return
            try:
                conn = socket.create_connection(key, timeout=1.0,
                                                source_address=(self.bind, 0))
            except OSError:
                time.sleep(PEER_RETRY)
                continue
            try:
                conn.settimeout(PEER_REPLY_TIMEOUT)
                send_msg(conn, h.HELLO, h.pack_hello(h.ROLE_BROKER, self.data_port,
                                                     self.node_id, self.control_port))
                rtype, _, body = recv_msg(conn)
                if rtype != h.HELLO_ACK:
                    raise h.ProtocolError(f"esperava HELLO_ACK, recebi {rtype}")
                status, sid, data_port = h.unpack_hello_ack(body)
            except (OSError, ConnectionClosed, h.ProtocolError):
                conn.close()
                time.sleep(PEER_RETRY)
                continue
            if status != h.STATUS_OK:    # o vizinho já tem sessão connosco
                conn.close()
                return
            conn.settimeout(None)
            link = PeerLink(key, f"{key[0]}:{key[1]}", key[0], data_port, conn,
                            sid, self.udp)
            if not self._add_link(link):
                conn.close()
                return
            self._serve_link(link)
            return

    def _serve_link(self, link):
        """Lê a ligação SubControl com um vizinho até ela fechar."""
        try:
            self._announce_all()         # o vizinho novo recebe o que já sabemos
            while True:
                msg_type, _, body = recv_msg(link.conn)
                link.stats["ctrl_rx"] += 1
                if msg_type in (h.ROUTE_ADD, h.ROUTE_DEL):
                    link.stats["route_rx"] += 1
                if msg_type == h.ROUTE_ADD:
                    qos, flt = h.unpack_route_add(body)
                    if not valid_filter(flt):
                        raise h.ProtocolError(f"filtro inválido: {flt!r}")
                    with self.route_lock:
                        link.routes[flt] = qos
                    self._announce_all()
                elif msg_type == h.ROUTE_DEL:
                    flt = h.unpack_route_del(body)
                    with self.route_lock:
                        link.routes.pop(flt, None)
                    self._announce_all()
                elif msg_type == h.BYE:
                    try:
                        link.send_tcp(h.BYE_ACK)
                    except OSError:
                        pass
                    break
                elif msg_type == h.BYE_ACK:
                    break
                else:
                    raise h.ProtocolError(f"mensagem inesperada de um vizinho: "
                                          f"tipo {msg_type}")
        except (ConnectionClosed, ConnectionResetError):
            pass                         # o vizinho terminou
        except (h.ProtocolError, OSError) as e:
            self.log(f"vizinho {link.name}: {e}")
        finally:
            self._remove_link(link)
            self.log(f"vizinho {link.name} desligado: "
                     f"controlo enviado={link.stats['ctrl_tx']} "
                     f"recebido={link.stats['ctrl_rx']} "
                     f"(rotas enviadas={link.stats['route_tx']} "
                     f"recebidas={link.stats['route_rx']}) "
                     f"dados enviados={link.sender.stats['enviados']} "
                     f"retx={link.sender.stats['retx']} "
                     f"recebidos={link.stats['data_rx']}")
            try:
                link.conn.close()
            except OSError:
                pass

    # ---- vizinhos: propagação de subscrições --------------------------------
    def _desired_for(self, link, links, local):
        """O que anunciar a `link`: filtros locais + os aprendidos dos outros vizinhos
        (split horizon), sumarizados."""
        want = dict(local)
        for other in links:
            if other is not link:
                routing.merge(want, other.routes)
        return routing.summarize(want)

    def _announce_all(self):
        """Recalcula, para cada vizinho, o que lhe devemos anunciar e envia só a
        diferença (ROUTE_ADD / ROUTE_DEL)."""
        if self.mode == "flood":
            return
        with self.route_lock:
            with self.lock:
                links = list(self.links.values())
            local = self.table.filters()
            for link in links:
                new = self._desired_for(link, links, local)
                add, remove = routing.diff(link.announced, new)
                try:
                    for flt in remove:
                        link.send_tcp(h.ROUTE_DEL, h.pack_route_del(flt))
                        link.stats["route_tx"] += 1
                    for flt, qos in add.items():
                        link.send_tcp(h.ROUTE_ADD, h.pack_route_add(qos, flt))
                        link.stats["route_tx"] += 1
                except OSError:
                    continue             # a thread da ligação trata do fecho
                link.announced = new

    # ---- plano de dados ------------------------------------------------------
    def _data_loop(self):
        self.udp.settimeout(TICK)
        last_tick = time.monotonic()
        while time.monotonic() < self.end:
            try:
                data, addr = self.udp.recvfrom(65535)
            except (socket.timeout, ConnectionResetError):
                data = None
            except OSError:
                break
            if data is not None:
                self.stats["rx"] += 1
                self._on_datagram(data, addr)
            now = time.monotonic()
            if now - last_tick >= TICK:
                self._tick()
                last_tick = now

    def _on_datagram(self, data, addr):
        try:
            pkt = ev.parse(data)
        except ev.DatagramError:
            self.stats["invalidos"] += 1
            return
        with self.lock:
            link = self.links_by_addr.get(addr)
        if link is not None:
            self._on_peer_datagram(link, pkt, addr)
            return
        sess = self._session(pkt.session_id)
        if sess is None or (sess.ip, sess.udp_port) != addr:
            self.stats["descartados"] += 1       # sessão desconhecida ou origem errada
            return
        if isinstance(pkt, ev.Data):
            if sess.role != h.ROLE_PUBLISHER or pkt.topic not in sess.topics:
                self.stats["descartados"] += 1
                return
            res = sess.receiver.on_data(pkt.seq)
            if res is None:                       # fora da janela do bitmap
                self.stats["descartados"] += 1
                return
            _dup, ack_seq, sack = res
            # confirma sempre, mesmo um duplicado: o ACK anterior pode ter-se perdido
            transport.sendto(self.udp, ev.pack_ack(sess.session_id, ack_seq, sack),
                             addr)
            # G2 (qos 2): uma retransmissão do publicador já foi reencaminhada, por isso
            # não se repete o fan-out. Em G1 (qos 1) reencaminha-se tudo o que chega.
            if pkt.qos == 2 and sess.dedup.check_and_mark(pkt.topic, pkt.message_id):
                self.stats["duplicados"] += 1
                return
            self._route(pkt, origin=None)
        else:                                     # ACK de um subscritor
            if sess.role == h.ROLE_SUBSCRIBER and sess.sender and not sess.evicted:
                sess.sender.on_ack(pkt.ack_seq, pkt.sack)
            else:
                self.stats["descartados"] += 1

    def _on_peer_datagram(self, link, pkt, addr):
        if pkt.session_id != link.session_id:
            self.stats["descartados"] += 1
            return
        if isinstance(pkt, ev.Ack):              # confirma o que lhe enviámos
            link.sender.on_ack(pkt.ack_seq, pkt.sack)
            return
        res = link.receiver.on_data(pkt.seq)
        if res is None:
            self.stats["descartados"] += 1
            return
        _dup, ack_seq, sack = res
        transport.sendto(self.udp, ev.pack_ack(link.session_id, ack_seq, sack), addr)
        link.stats["data_rx"] += 1
        # a mesma regra do publicador: em G2 não se reencaminha duas vezes
        if pkt.qos == 2 and link.dedup.check_and_mark(pkt.topic, pkt.message_id):
            self.stats["duplicados"] += 1
            return
        self._route(pkt, origin=link)

    def _route(self, pkt, origin):
        """Uma publicação que chegou (de um publicador ou de um vizinho): entrega aos
        subscritores locais e reencaminha para os vizinhos com interesse, nunca para
        aquele de onde veio (split horizon)."""
        self._fanout(pkt)
        with self.lock:
            links = list(self.links.values())
        for link in links:
            if link is origin:
                continue
            if self.mode == "flood":
                qos = pkt.qos
            else:
                with self.route_lock:
                    q = routing.interest(link.routes, pkt.topic)
                if not q:
                    continue                      # ninguém do lado dele quer isto
                qos = min(pkt.qos, q)
            link.sender.submit(
                lambda seq, link=link, qos=qos: ev.pack_data(
                    link.session_id, seq, pkt.message_id, pkt.topic, pkt.payload,
                    qos=qos, fwd=True))

    def _fanout(self, pkt):
        """Um datagrama por subscritor interessado (cópia única por subscritor)."""
        for sid, filter_qos in self.table.match(pkt.topic).items():
            sub = self._session(sid)
            if sub is None or sub.sender is None or sub.evicted:
                continue
            qos = min(pkt.qos, filter_qos)
            sub.sender.submit(
                lambda seq, sub=sub, qos=qos: ev.pack_data(
                    sub.session_id, seq, pkt.message_id, pkt.topic, pkt.payload,
                    qos=qos))

    def _tick(self):
        """Retransmissões e expulsões, por subscritor (estado independente)."""
        with self.lock:
            subs = [s for s in self.sessions.values() if s.sender]
            links = list(self.links.values())
        for s in subs:
            if s.evicted:
                continue
            s.sender.tick()
            if s.sender.should_evict(self.evict_after):
                self._evict(s)
        # Um vizinho que deixa de confirmar não é expulso: perdê-lo partia o caminho
        # para todos os subscritores do outro lado. Continua-se a retransmitir com
        # backoff (RTO até 2 s) e a fila é limitada (MAX_QUEUE).
        for link in links:
            link.sender.tick()

    def _evict(self, s):
        silence = s.sender.silence()
        s.evicted = True
        self.table.remove_session(s.session_id)   # nada mais lhe é entregue
        self.stats["expulsos"] += 1
        self.log(f"sessão {s.session_id:08X} expulsa: "
                 f"{silence:.2f} s sem confirmar")
        try:
            s.send_tcp(h.BYE, h.pack_bye(h.BYE_EVICTED))
            s.conn.shutdown(socket.SHUT_RDWR)     # a thread TCP acaba e fecha a sessão
        except OSError:
            pass
        s.sender.clear()
        self._announce_all()

    # ---- ciclo principal -----------------------------------------------------
    def serve(self):
        self.udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.udp.bind((self.bind, self.data_port))
        lsock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        lsock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        lsock.bind((self.bind, self.control_port))
        lsock.listen(64)
        lsock.settimeout(0.5)
        self.log(f"a escutar tcp={self.bind}:{self.control_port} "
                 f"udp={self.bind}:{self.data_port} vizinhos={len(self.peers)} "
                 f"modo={self.mode}")
        self.end = time.monotonic() + self.duration
        data_thread = threading.Thread(target=self._data_loop, daemon=True)
        data_thread.start()
        for key in self.peers:
            threading.Thread(target=self._connect_peer, args=(key,),
                             daemon=True).start()
        try:
            while time.monotonic() < self.end:
                try:
                    conn, addr = lsock.accept()
                except socket.timeout:
                    continue
                threading.Thread(target=self.serve_client, args=(conn, addr),
                                 daemon=True).start()
        finally:
            data_thread.join(timeout=1)
            lsock.close()
            with self.lock:
                restantes = list(self.sessions.values())
                vizinhos = list(self.links.values())
            for link in vizinhos:
                try:
                    link.send_tcp(h.BYE, h.pack_bye(h.BYE_NORMAL))
                    link.conn.shutdown(socket.SHUT_RDWR)
                except OSError:
                    pass
            for s in restantes:
                if s.sender:
                    self._accumulate(s.sender)
                try:
                    s.conn.shutdown(socket.SHUT_RDWR)
                except OSError:
                    pass
            time.sleep(0.1)              # deixa as threads dos vizinhos escrever as contas
            self.udp.close()
            self.log(f"datagramas: recebidos={self.stats['rx']} "
                     f"entregues={self.totals['enviados']} "
                     f"retransmissões={self.totals['retx']} "
                     f"expulsos={self.stats['expulsos']} "
                     f"duplicados={self.stats['duplicados']} "
                     f"inválidos={self.stats['invalidos']} "
                     f"descartados={self.stats['descartados']}")


def run(node_id, cfg):
    Broker(node_id, cfg).serve()
