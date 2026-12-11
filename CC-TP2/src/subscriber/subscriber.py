import socket
import sys
import time

from eventcast import header as ev
from eventcast import transport
from eventcast.dedup import DedupTable
from eventcast.reliability import Receiver
from eventlog import EventLog
from subcontrol import client
from subcontrol import header as h

RECV_TICK = 0.2      # s: período máximo de espera no recvfrom


def _do_action(node_id, sess, action):
    """Executa uma ação 'at' (subscribe ou unsubscribe). Uma falha não termina o
    processo: o subscritor continua a receber até ao fim de duration."""
    try:
        if action.action == "subscribe":
            sess.subscribe(action.qos, action.filter)
        else:
            sess.unsubscribe(action.filter)
        print(f"[subscriber {node_id}] t={action.at:g}s {action.action} "
              f"{action.filter}", file=sys.stderr, flush=True)
    except client.SessionError as e:
        print(f"[subscriber {node_id}] t={action.at:g}s {action.action} "
              f"{action.filter} falhou: {e}", file=sys.stderr, flush=True)


def run(node_id, cfg):
    t0 = time.monotonic()                      # 'at' conta a partir do arranque do processo
    host, port = cfg.broker_control()
    log = EventLog(cfg.text("log"), node_id)
    try:
        sess = client.connect(host, port, h.ROLE_SUBSCRIBER, node_id)
        print(f"[subscriber {node_id}] sessão {sess.session_id:08X} "
              f"data_port={sess.data_port}", file=sys.stderr, flush=True)
        for spec in cfg.subscriptions():
            sess.subscribe(spec.qos, spec.filter)
    except client.SessionError as e:
        print(f"[subscriber {node_id}] erro: {e}", file=sys.stderr)
        log.close()
        sys.exit(1)

    actions = cfg.actions()                    # já vêm ordenadas por instante
    next_action = 0
    end = t0 + cfg.number("duration")
    broker_addr = (sess.broker_ip, sess.data_port)
    receiver = Receiver()
    dedup = DedupTable()                       # só é consultada em qos 2 (G2)
    entregas = duplicados_seq = descartadas = 0
    while True:
        now = time.monotonic()
        # ações 'at' cujo instante já chegou
        while next_action < len(actions) and now - t0 >= actions[next_action].at:
            _do_action(node_id, sess, actions[next_action])
            next_action += 1
            now = time.monotonic()
        remaining = end - now
        if remaining <= 0:
            break
        wait = min(remaining, RECV_TICK)
        if next_action < len(actions):
            wait = min(wait, max(0.001, t0 + actions[next_action].at - now))
        sess.udp.settimeout(wait)
        try:
            data, addr = sess.udp.recvfrom(65535)
        except (socket.timeout, ConnectionResetError):
            continue
        if addr != broker_addr:
            continue                           # só aceita datagramas do broker
        try:
            pkt = ev.parse(data)
        except ev.DatagramError:
            continue
        if not isinstance(pkt, ev.Data) or pkt.session_id != sess.session_id:
            continue
        res = receiver.on_data(pkt.seq)
        if res is None:                        # fora da janela: ignora
            continue
        dup, ack_seq, sack = res
        # confirma sempre, mesmo um duplicado: o ACK anterior pode ter-se perdido
        transport.sendto(sess.udp, ev.pack_ack(sess.session_id, ack_seq, sack),
                         broker_addr)
        # É ESTA a decisão que separa G1 de G2. O ACK já seguiu (acima), seja qual for o nível.
        # G1 (qos 1, at-least-once): sem estado de duplicados; uma publicação
        #   retransmitida fica registada tantas vezes quantas chegar.
        # G2 (qos 2, exactly-once no registo): a tabela descarta o que já foi registado.
        if pkt.qos == 2 and dedup.check_and_mark(pkt.topic, pkt.message_id):
            descartadas += 1
            continue
        log.write(pkt.topic, str(pkt.message_id))
        entregas += 1
        duplicados_seq += dup

    print(f"[subscriber {node_id}] entregas={entregas} "
          f"retransmissões recebidas={duplicados_seq} "
          f"duplicadas descartadas={descartadas}", file=sys.stderr, flush=True)
    sess.close()
    log.close()
