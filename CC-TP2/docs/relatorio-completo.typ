// Relatório TP2 — CC 2026/2027 — ficheiro único (tudo incluído).
// Compilar com:  typst compile relatorio-completo.typ
// Layout aproximado do LNCS; confirmar contra as instruções da Springer.

// ===== funções auxiliares =====
// Funções auxiliares partilhadas por todas as secções.

#let tabela(columns, ..cells) = table(
  columns: columns,
  inset: 3.5pt,
  stroke: 0.4pt + luma(120),
  fill: (_, y) => if y == 0 { luma(230) } else { none },
  align: left + horizon,
  ..cells,
)

// Marcador de conteúdo por completar (aparece destacado no PDF).
#let todo(body) = block(
  width: 100%, fill: rgb("#fff4cc"), stroke: 0.5pt + rgb("#d9a400"),
  inset: 5pt, radius: 2pt, breakable: false,
)[#text(size: 9pt)[*A completar:* #body]]

// ---- desenho nativo -------------------------------------------------------
#let ponta(x, y, dir, color: black) = place(top + left,
  polygon(fill: color, stroke: none,
    (x, y), (x - dir * 4.5pt, y - 2.2pt), (x - dir * 4.5pt, y + 2.2pt)))

#let linha(x1, y1, x2, y2, dash: none, thick: 1pt, color: luma(90)) = place(
  top + left,
  line(start: (x1, y1), end: (x2, y2),
    stroke: if dash == none { (paint: color, thickness: thick) }
            else { (paint: color, thickness: thick, dash: dash) }))

#let caixa(x, y, w, h, body, fill: luma(240)) = place(top + left, dx: x, dy: y,
  rect(width: w, height: h, fill: fill, stroke: 0.6pt, radius: 2pt, inset: 2pt,
    align(center + horizon, text(size: 7pt, body))))

#let rotulo(x, y, w, body, size: 6.5pt, al: center) = place(top + left,
  dx: x, dy: y, box(width: w, align(al, text(size: size, body))))

// Diagrama de sequência. actors: lista de nomes; msgs: lista de dicionários
// (a: origem, b: destino, label: conteúdo, udp: bool, lost: bool).
// Linha contínua = TCP (SubControl); tracejada = UDP (EventCast); × = perdido.
#let seqdiag(actors, msgs, width: 12.2cm, row: 21pt, fs: 6.3pt) = {
  let n = actors.len()
  let gap = width / n
  let xs = range(n).map(i => gap * (i + 0.5))
  let y0 = 22pt
  let h = y0 + row * (msgs.len() + 0.8)
  let azul = rgb("#1f5fa8")
  let verm = rgb("#c0392b")
  block(width: width, height: h, breakable: false, {
    for (i, a) in actors.enumerate() {
      let bw = calc.min(3.4cm, gap - 6pt)
      place(top + left, dx: xs.at(i) - bw / 2, dy: 0pt,
        box(width: bw, height: 16pt, fill: luma(235), stroke: 0.5pt,
          radius: 2pt, align(center + horizon,
            text(size: 7.5pt, weight: "bold", a))))
      place(top + left, line(start: (xs.at(i), 16pt), end: (xs.at(i), h),
        stroke: (paint: luma(150), thickness: 0.5pt, dash: "dotted")))
    }
    for (j, m) in msgs.enumerate() {
      let y = y0 + row * (j + 1)
      let x1 = xs.at(m.a)
      let x2 = xs.at(m.b)
      let dir = if x2 > x1 { 1 } else { -1 }
      let udp = m.at("udp", default: false)
      let lost = m.at("lost", default: false)
      let cor = if lost { verm } else if udp { azul } else { black }
      let xe = if lost { x1 + (x2 - x1) * 0.6 } else { x2 }
      let st = if udp { (paint: cor, thickness: 0.7pt, dash: "dashed") }
               else { (paint: cor, thickness: 0.7pt) }
      place(top + left, line(start: (x1, y), end: (xe, y), stroke: st))
      if lost {
        place(top + left, dx: xe - 2.5pt, dy: y - 6pt,
          text(size: 10pt, fill: verm, weight: "bold")[×])
      } else {
        ponta(x2, y, dir, color: cor)
      }
      place(top + left, dx: calc.min(x1, x2), dy: y - 19pt,
        box(width: calc.abs(x2 - x1), height: 17pt,
          align(center + bottom, {
            show raw: set text(size: fs)
            text(size: fs, fill: cor, m.label)
          })))
    }
  })
}

// ===== configuração e título =====
// Relatório TP2 — CC 2026/2027. Compilar com:  typst compile docs/relatorio.typ
// Layout aproximado do LNCS (bloco de texto 12,2 x 19,3 cm). Para a entrega
// final, confirmar contra as instruções para autores da Springer.

#set document(title: "Sistema de Vigilância e Alerta Ambiental")
#set page(width: 15.5cm, height: 23.5cm, margin: (x: 1.65cm, y: 2.1cm),
  numbering: "1")
#set text(font: ("New Computer Modern", "Libertinus Serif"), size: 10pt, lang: "pt")
#set par(justify: true, leading: 0.58em, spacing: 0.9em)
#set heading(numbering: "1.1", supplement: [Secção])
#show heading: set block(above: 1.3em, below: 0.7em)
#show heading.where(level: 1): set text(size: 12pt, weight: "bold")
#show heading.where(level: 2): set text(size: 10pt, weight: "bold")
#show heading.where(level: 3): set text(size: 10pt, weight: "regular", style: "italic")
#show figure: set block(breakable: true)
#show figure.where(kind: table): set figure.caption(position: top)
#show figure.where(kind: table): set text(size: 8.5pt)
#show figure.caption: set text(size: 8.5pt)
#show figure.caption: set block(sticky: true)
#show raw: set text(size: 8.5pt)
#show table: set par(justify: false)
#show link: set text(fill: rgb("#1f5fa8"))

#align(center)[
  #text(size: 14pt, weight: "bold")[Um Sistema de Publicação/Subscrição para \
  Vigilância e Alerta Ambiental: os Protocolos SubControl e EventCast]
  #v(0.9em)
  Rufino Moreno, Ana Sofia Vasconcelos, Francisco Duarte Fernandes \
  #text(size: 9pt)[Grupo PL75 · Licenciatura em Engenharia Informática \
  Universidade do Minho · Comunicações por Computador · 2026/2027]
]
#v(0.6em)

#pad(x: 1cm)[
  #set text(size: 9pt)
  #set par(leading: 0.5em)
  *Resumo.* Descrevemos o desenho e a implementação, de raiz, de um sistema de
  publicação/subscrição para monitorização ambiental. O sistema assenta em dois
  protocolos aplicacionais com cabeçalhos binários: o SubControl, sobre TCP, trata
  da sessão e das subscrições; o EventCast, sobre UDP, transporta as publicações e
  implementa ao nível aplicacional a fiabilidade de que o UDP não dispõe. Distinguimos
  duas garantias de entrega, _at-least-once_ e _exactly-once_ no registo do recetor,
  que partilham o mesmo mecanismo de retransmissão e diferem numa única decisão do
  recetor. Na quarta fase, três _brokers_ em linha trocam entre si as subscrições
  (`ROUTE_ADD`/`ROUTE_DEL`, com _split horizon_ e sumarização) e só encaminham o que
  alguém do outro lado pediu; medimos o custo por ligação contra o _flooding_.
  Apresentamos a arquitetura, as decisões de desenho, a especificação dos
  protocolos, execuções simuladas e os testes realizados.

  *Palavras-chave:* publicação/subscrição · UDP · fiabilidade aplicacional ·
  _selective repeat_ · _exactly-once_
]

// ===== introducao =====
= Introdução

A monitorização ambiental em larga escala (deteção de incêndios, qualidade do ar, meteorologia) assenta em sensores dispersos por território, com conectividade irregular, e em vários consumidores da mesma informação, cada um interessado num subconjunto diferente dos dados. O padrão de publicação/subscrição responde a este cenário: os produtores não conhecem os consumidores, os consumidores declaram interesses e um intermediário, o _broker_, faz corresponder uns aos outros [1].

Neste trabalho desenvolvemos de raiz um sistema deste tipo e os dois protocolos aplicacionais que o suportam. O *SubControl*, sobre TCP, é o plano de controlo: sessão, registo de publicadores, subscrição e terminação. O *EventCast*, sobre UDP, é o plano de dados: transporta as publicações do sensor para o _broker_ e deste para cada subscritor interessado. Como o UDP não garante entrega, ordem nem ausência de duplicados, a numeração de sequência, as confirmações, a retransmissão, os temporizadores e a deteção de duplicados são implementados por nós ao nível aplicacional. Usámos apenas a biblioteca padrão de Python 3 e sockets TCP e UDP diretamente; todos os cabeçalhos são construídos e interpretados byte a byte com o módulo `struct`.

O cerne do trabalho é que nem toda a informação tem o mesmo valor. Uma leitura de temperatura registada duas vezes é o mesmo valor repetido; um alerta de ignição entregue em duplicado pode desencadear dois despachos de meios para o mesmo local. O sistema oferece por isso duas garantias, _at-least-once_ (G1) e _exactly-once_ no registo do recetor (G2), sobre a mesma infraestrutura de retransmissão (@sec-garantias).

*Estado do trabalho.* O trabalho está organizado em quatro fases. A @tab-estado resume o que está implementado e testado e o que está apenas especificado; ao longo do documento, cada mecanismo indica em que estado se encontra.

#figure(
  tabela((auto, 1fr, 1fr),
    [*Fase*], [*Objetivo*], [*Estado*],
    [1. Contrato e primeira publicação], [Arranque pelo `run.sh`, SubControl, entrega ponta a ponta, registos], [Concluída e testada (@sec-testes)],
    [2. Protocolos e fiabilidade sob perda], [`ACK`, retransmissão, temporizadores, expulsão], [Implementada e testada em _loopback_ com perdas simuladas e no CORE, sem perda e com 10 % de perda em L1 (@sec-core)],
    [3. Vários subscritores e G2], [Fan-out, filtros, cópia única, eliminação de duplicados], [Implementada e testada em _loopback_ com 20 % de perda (@sec-g2)],
    [4. Vários brokers], [Subscrições temporizadas (`at`), entrega a dois saltos], [Implementada (propagação de subscrições e, para comparar, _flooding_) e testada em _loopback_ com três _brokers_ (@sec-res-brokers)],
  ),
  caption: [Estado de cada fase no momento deste relatório.],
) <tab-estado>

O restante documento organiza-se assim: a @sec-arq descreve a arquitetura; a @sec-desenho justifica as decisões de desenho; a @sec-prot especifica os dois protocolos; a @sec-sim apresenta execuções simuladas; a @sec-testes descreve os testes; a @sec-conc conclui e indica o trabalho em falta.


// ===== arquitetura =====
= Arquitetura <sec-arq>

== Entidades e protocolos

O sistema tem três tipos de entidade, cada uma um processo sem interface de utilizador (@fig-arq): o publicador, que gera publicações com conteúdo sintético; o _broker_, que mantém as sessões e faz a correspondência entre publicações e subscrições; e o subscritor, que declara filtros e regista o que recebe. Os três arrancam pelo `run.sh`, fazem o que a configuração lhes diz e terminam sozinhos, por esgotamento de `duration` (_broker_ e subscritor) ou de `drain` (publicador).

#figure(
  block(width: 12.2cm, height: 3.1cm, {
    caixa(0cm, 0.5cm, 2.6cm, 1.9cm, [*Publicador* \ regista fluxos \ publica])
    caixa(4.8cm, 0.5cm, 2.6cm, 1.9cm, [*Broker* \ sessões \ tabela de subscrições \ estado por subscritor])
    caixa(9.6cm, 0.5cm, 2.6cm, 1.9cm, [*Subscritor* \ filtros \ registo de entregas])
    // SubControl (TCP): contínua, sem pontas
    linha(2.6cm, 0.95cm, 4.8cm, 0.95cm, thick: 1pt)
    linha(7.4cm, 0.95cm, 9.6cm, 0.95cm, thick: 1pt)
    rotulo(2.6cm, 0.55cm, 2.2cm, [SubControl (TCP)])
    rotulo(7.4cm, 0.55cm, 2.2cm, [SubControl (TCP)])
    // EventCast (UDP): tracejada, com pontas
    linha(2.6cm, 1.85cm, 4.8cm, 1.85cm, dash: "dashed", color: rgb("#1f5fa8"))
    linha(7.4cm, 1.85cm, 9.6cm, 1.85cm, dash: "dashed", color: rgb("#1f5fa8"))
    ponta(4.8cm, 1.85cm, 1, color: rgb("#1f5fa8"))
    ponta(9.6cm, 1.85cm, 1, color: rgb("#1f5fa8"))
    rotulo(2.6cm, 1.45cm, 2.2cm, [EventCast (UDP)])
    rotulo(7.4cm, 1.45cm, 2.2cm, [EventCast (UDP)])
  }),
  kind: image, supplement: [Figura],
  caption: [As três entidades e os dois protocolos. A sessão SubControl precede o primeiro datagrama EventCast.],
) <fig-arq>

== Estado mantido por cada processo

A @tab-estado-proc indica o que cada processo guarda. Todo o estado de entrega é *por subscritor*: nada é partilhado entre subscritores, para que um que deixou de confirmar não atrase os restantes.

#figure(
  tabela((auto, 1fr, auto),
    [*Processo*], [*Estado*], [*Fase*],
    [Broker], [Sessões ativas: `session_id` → papel, `id`, IP, porta UDP anunciada, socket TCP, tópicos registados (publicador) e contador de `seq` para esse cliente], [1],
    [], [Tabela de subscrições: filtro → {`session_id`: qos}], [1],
    [], [Por subscritor: janela, mapa `seq` → (datagrama, instante, tentativas), RTO estimado, instante do último `ACK`, fila limitada], [2],
    [], [Tabela de duplicados por publicador e por vizinho (eliminação de repetições em qos=2 antes do _fan-out_)], [3],
    [], [Por vizinho: sessão SubControl, endereço de dados, emissor e recetor EventCast próprios, rotas aprendidas (filtro → qos), rotas anunciadas e contadores por ligação], [4],
    [Publicador], [Sockets TCP e UDP, `session_id`, porta de dados do _broker_, contador de `seq` do salto, contador de `message_id` por fluxo], [1],
    [], [Janela de envio e temporizadores de retransmissão até `drain`], [2],
    [Subscritor], [Sockets TCP e UDP, `session_id`, endereço do _broker_ (só aceita datagramas dele)], [1],
    [], [Tabela de duplicados por tópico (qos=2), números de sequência esperados para o `ACK`], [2--3],
    [], [Lista das ações `at` por executar, ordenadas pelo instante], [4],
  ),
  caption: [Estado de cada processo e fase em que passa a existir.],
) <tab-estado-proc>

== Modelo de execução

Optámos por _threads_ com estado partilhado protegido por _locks_, por serem simples de raciocinar. O _broker_ tem a _thread_ principal a aceitar ligações TCP, uma _thread_ por cliente SubControl e uma _thread_ para o ciclo de receção UDP; a tabela de subscrições e o dicionário de sessões têm cada um o seu _lock_. O publicador tem uma _thread_ por fluxo `publish`, cada uma ao seu ritmo, a partilhar o socket UDP e um contador de `seq` seguro entre _threads_. O subscritor tem um único ciclo de receção com temporizador de 0,2 s, que serve também para verificar o fim de `duration` e para executar as ações `at` no instante devido (contado desde o arranque do processo). Na quarta fase o _broker_ tem ainda uma _thread_ por vizinho declarado em `peer`, que estabelece a sessão e depois lê o SubControl dessa ligação; os datagramas dos vizinhos chegam ao mesmo socket UDP e são distinguidos pelo endereço de origem e pelo `session_id`.

== Organização do código

#figure(
  tabela((auto, 1fr),
    [*Módulo*], [*Responsabilidade*],
    [`run.sh`, `main.py`], [Arranque: papel, `--id` e `--config`; resolve os próprios caminhos],
    [`config.py`], [Leitura do ficheiro de configuração (chaves das Tabelas 4 e 5 do enunciado), com validação],
    [`eventlog.py`], [Registo `<timestamp_ms> <id> <tópico> <message_id>`, com relógio Unix e _flush_ por linha],
    [`subcontrol/header.py`], [Cabeçalho de 4 bytes e corpo de cada mensagem SubControl],
    [`subcontrol/framing.py`], [Delimitação sobre a _stream_ TCP: leitura exata de N bytes],
    [`subcontrol/client.py`], [Lado cliente da sessão: ligação com tentativas, `HELLO`, pedidos, `BYE`],
    [`eventcast/header.py`], [Cabeçalhos `DATA` e `ACK`, validação, aritmética de `seq` com volta],
    [`eventcast/reliability.py`, `dedup.py`], [Janela, RTO, retransmissão e expulsão (emissor); `ACK` com `sack` (recetor); tabela de duplicados (G2)],
    [`broker/subscriptions.py`], [Validação de tópicos e filtros; tabela de subscrições e correspondência],
    [`broker/routing.py`], [Fase 4: cobertura entre filtros, sumarização, interesse de um vizinho num tópico, diferença entre anúncios],
    [`broker/broker.py`], [Sessões, plano de controlo, entrega aos subscritores e ligações aos vizinhos],
    [`publisher/`, `subscriber/`], [Os dois papéis de cliente],
  ),
  caption: [Módulos do código em `src/` e respetivas responsabilidades.],
) <tab-codigo>

== Contrato de execução e ambiente de teste

O sistema é lançado, configurado e observado apenas através da linha de comandos (`./run.sh <papel> --id <id> --config <ficheiro>`), do ficheiro de configuração e do registo de entregas. A configuração é lida no arranque e não há valores por omissão: as portas do _broker_ vêm sempre de fora, e os clientes só recebem o plano de controlo, obtendo a porta de dados pelo SubControl. Cada subscritor e cada publicador escreve uma linha por publicação entregue ou publicada; o `message_id` é a mesma cadeia nos dois registos, o que permite conferir um com o outro.

O ambiente de teste é a topologia da @fig-topo: quatro _routers_ em anel (OSPF) e cinco LAN, uma por papel, construída no CORE. O sistema não depende dela: recebe endereços e portas pela configuração, e a topologia serve para testar sob perda (`tc netem` nas ligações L1 a L4) e para medir por ligação na quarta fase.

#figure(
  block(width: 12.2cm, height: 5.5cm, {
    // routers
    caixa(3.6cm, 0.9cm, 1.3cm, 0.8cm, [*r1*], fill: luma(220))
    caixa(7.3cm, 0.9cm, 1.3cm, 0.8cm, [*r2*], fill: luma(220))
    caixa(7.3cm, 3.9cm, 1.3cm, 0.8cm, [*r3*], fill: luma(220))
    caixa(3.6cm, 3.9cm, 1.3cm, 0.8cm, [*r4*], fill: luma(220))
    // ligações do anel
    linha(4.9cm, 1.3cm, 7.3cm, 1.3cm, thick: 1.6pt)
    linha(7.95cm, 1.7cm, 7.95cm, 3.9cm, thick: 1.6pt)
    linha(7.3cm, 4.3cm, 4.9cm, 4.3cm, thick: 1.6pt)
    linha(4.25cm, 3.9cm, 4.25cm, 1.7cm, thick: 1.6pt)
    rotulo(4.9cm, 0.9cm, 2.4cm, [L1 · 10.0.11.0/24])
    rotulo(8.05cm, 2.6cm, 2.2cm, [L2 · 10.0.12.0/24], al: left)
    rotulo(4.9cm, 4.4cm, 2.4cm, [L3 · 10.0.13.0/24])
    rotulo(2.1cm, 2.6cm, 2.05cm, [L4 · 10.0.14.0/24], al: right)
    rotulo(5.0cm, 2.55cm, 2.3cm, [anel OSPF], size: 7pt)
    // LAN
    caixa(0cm, 0.1cm, 2.3cm, 0.85cm, [*sw1* · pub1–3 \ 10.0.1.0/24], fill: rgb("#d8eef0"))
    caixa(0cm, 1.25cm, 2.3cm, 0.85cm, [*sw2* · sub1–6 \ 10.0.2.0/24], fill: rgb("#d8eef0"))
    caixa(9.8cm, 0.9cm, 2.3cm, 0.8cm, [*sw3* · broker1 \ 10.0.3.0/24], fill: rgb("#e6dff2"))
    caixa(9.8cm, 3.9cm, 2.3cm, 0.8cm, [*sw4* · broker2 \ 10.0.4.0/24], fill: rgb("#e6dff2"))
    caixa(0cm, 3.9cm, 2.3cm, 0.8cm, [*sw5* · broker3 \ 10.0.5.0/24], fill: rgb("#e6dff2"))
    linha(2.3cm, 0.55cm, 3.6cm, 1.1cm, dash: "dashed", thick: 0.7pt)
    linha(2.3cm, 1.7cm, 3.6cm, 1.5cm, dash: "dashed", thick: 0.7pt)
    linha(8.6cm, 1.3cm, 9.8cm, 1.3cm, dash: "dashed", thick: 0.7pt)
    linha(8.6cm, 4.3cm, 9.8cm, 4.3cm, dash: "dashed", thick: 0.7pt)
    linha(2.3cm, 4.3cm, 3.6cm, 4.3cm, dash: "dashed", thick: 0.7pt)
  }),
  kind: image, supplement: [Figura],
  caption: [Topologia de teste: quatro _routers_ em anel e cinco LAN. Nas três primeiras fases corre só o _broker1_.],
) <fig-topo>


// ===== desenho =====
= Decisões de desenho <sec-desenho>

A @tab-decisoes reúne as decisões principais, as alternativas que considerámos e a justificação. As mais importantes são desenvolvidas a seguir.

#figure(
  tabela((auto, auto, 1fr),
    [*Decisão*], [*Alternativa*], [*Justificação*],
    [Delimitação no TCP], [Delimitador de texto], [Cabeçalho fixo de 4 bytes com `length`: admite corpos binários e a leitura exata em ciclo não deixa ambiguidade.],
    [Cabeçalhos], [Campos de tamanho variável], [Campos fixos em _big-endian_: validação trivial e cabeçalho EventCast de tamanho constante (17 bytes).],
    [Ligação UDP à sessão], [Só o endereço de origem], [`session_id` aleatório de 32 bits e verificação do endereço anunciado: um datagrama de origem estranha é descartado.],
    [Porta UDP do cliente], [Descobri-la pelo 1.º datagrama], [Vai no `HELLO`: o _broker_ conhece o destino antes de haver dados, e a sessão precede o primeiro datagrama.],
    [Identificadores], [Um só campo], [`seq` por salto, `message_id` ponta a ponta: o `ACK` responde a uma transmissão; os duplicados identificam-se pela publicação.],
    [`message_id`], [Contador global], [Contador por tópico (1, 2, 3, ...): a chave `(topic, message_id)` fica contígua e o recetor guarda só um piso e um conjunto pequeno.],
    [Tópico no cabeçalho], [Identificador negociado], [_String_ no datagrama (até 255 bytes): auto-descritivo e sem estado de negociação; custa bytes por datagrama.],
    [Correspondência], [_Trie_ ou varrer subscritores], [Dicionário filtro → {sessão: qos}: com profundidade fixa um tópico só tem 3 chaves possíveis, logo 3 consultas por publicação.],
    [Cópia única], [Decidir no recetor], [No _broker_: segue um datagrama por subscritor; no recetor descartar-se-iam excedentes depois de atravessarem a rede.],
    [Fiabilidade], [_Stop-and-wait_, _go-back-N_], [_Selective repeat_ com `ACK` cumulativo e bitmap: retransmite só o que se perdeu. _Stop-and-wait_ é o primeiro passo.],
    [Datagramas inválidos], [Responder com erro], [Descartar em silêncio e contar: o UDP não tem canal de erro e responder amplificaria tráfego forjado.],
    [Concorrência], [Ciclo de eventos], [_Threads_ com _locks_: mais simples de raciocinar e de depurar.],
    [Encaminhamento entre _brokers_], [_Flooding_], [Propagação de subscrições: uma publicação só atravessa uma ligação se alguém do outro lado a pediu. O _flooding_ fica disponível (`BROKER_FORWARDING=flood`) só para medir a diferença.],
    [Quem abre a sessão entre vizinhos], [Os dois lados], [O extremo com o menor (IP, porta de controlo) liga; o outro espera 3 s e só então liga também, como recurso. Uma segunda sessão para o mesmo vizinho é recusada: há sempre uma só ligação por par.],
    [Rotas anunciadas], [Todos os filtros], [Sumarização: não se anuncia um filtro coberto por outro mais largo com qos igual ou maior, e envia-se só a diferença face ao último anúncio.],
  ),
  caption: [Decisões de desenho, alternativas e justificação.],
) <tab-decisoes>

*Dois identificadores, dois âmbitos.* Uma publicação que atravessa vários _brokers_ é transmitida por emissores diferentes. O `seq` diz "este `ACK` responde a que transmissão" e só faz sentido entre dois vizinhos; o `message_id` diz "esta é a publicação tal" e viaja inalterado do publicador ao subscritor. Separá-los desde a primeira fase evita alterar o cabeçalho na quarta.

*Onde se decide a cópia única.* Um subscritor com os filtros `north/station7/temperature` e `north/station7/*` deve receber cada publicação uma vez. Se o recetor decidisse, chegaria um datagrama por filtro correspondido e os excedentes seriam descartados depois de ocuparem a rede. Decidimos no _broker_: a tabela devolve, para um tópico, um conjunto de subscritores (e não de filtros), pelo que segue um só datagrama por subscritor. Esta diferença vê-se numa captura (@sec-testes).

*A diferença entre G1 e G2 está numa linha.* A retransmissão é igual nos dois níveis; só o recetor decide, ao receber um `DATA`, se consulta a tabela de duplicados (@alg-recetor). Um sistema que eliminasse duplicados também em G1 teria um único mecanismo com dois nomes e a distinção deixaria de existir.


// ===== protocolos =====
= Especificação dos protocolos <sec-prot>

O sistema usa dois protocolos aplicacionais sobre transportes distintos, TCP [5] e UDP [4], com os planos de controlo e de dados separados (@tab-planos). Toda a informação de controlo viaja em cabeçalhos binários, em _network byte order_ (_big-endian_); o conteúdo transportado é opaco para o protocolo. Não foram usadas bibliotecas de serialização.

#figure(
  tabela((auto, 1fr, 1fr),
    [*Aspeto*], [*SubControl*], [*EventCast*],
    [Transporte], [TCP], [UDP],
    [Plano], [Controlo], [Dados],
    [Serve para], [Sessão, registo, subscrição, terminação, expulsão], [Publicações e entregas, e respetivas confirmações],
    [Fiabilidade], [Do TCP, mais delimitação de mensagens], [Implementada ao nível aplicacional: sequência, `ACK`, retransmissão, duplicados],
    [Regra], [A sessão existe antes do primeiro datagrama], [Só usa o que o SubControl combinou],
  ),
  caption: [Os dois protocolos e a separação entre planos.],
) <tab-planos>

== SubControl (plano de controlo, TCP)

=== Delimitação de mensagens

O TCP entrega uma sequência de bytes e não de mensagens. Cada mensagem SubControl começa por um cabeçalho fixo de 4 bytes (@tab-sc-hdr), seguido de um corpo de `length` bytes. O recetor lê exatamente 4 bytes, interpreta o cabeçalho, lê exatamente `length` bytes e repete. Cada leitura é feita em ciclo até completar o número de bytes pedido, porque um só `recv` pode devolver menos (ou juntar várias mensagens). Um cabeçalho com `type` desconhecido, ou com `length` acima de 1024 bytes, é uma violação do protocolo: o recetor fecha a ligação.

#figure(
  tabela((auto, auto, auto, 1fr),
    [*Campo*], [*Offset*], [*Bytes*], [*Significado*],
    [`type`], [0], [1], [Tipo da mensagem (@tab-sc-msg)],
    [`flags`], [1], [1], [Reservado; 0],
    [`length`], [2], [2], [Tamanho do corpo em bytes],
  ),
  caption: [Cabeçalho do SubControl (4 bytes).],
) <tab-sc-hdr>

=== Mensagens

#figure(
  tabela((auto, auto, auto, 1fr),
    [*Tipo*], [*Cód.*], [*Sentido*], [*Corpo (campo: bytes)*],
    [`HELLO`], [1], [cliente → broker], [`role`: 1 (1 = pub, 2 = sub, 3 = broker); `udp_port`: 2; `id_len`: 1; `id`: `id_len`; só com `role = 3`: `control_port`: 2 (identifica o vizinho)],
    [`HELLO_ACK`], [2], [broker → cliente], [`status`: 1; `session_id`: 4; `data_port`: 2],
    [`REGISTER`], [3], [pub → broker], [`req_id`: 2; `qos`: 1; `topic_len`: 1; `topic`],
    [`SUBSCRIBE`], [4], [sub → broker], [`req_id`: 2; `qos`: 1; `filter_len`: 1; `filter`],
    [`UNSUBSCRIBE`], [5], [sub → broker], [`req_id`: 2; `filter_len`: 1; `filter`],
    [`REQ_ACK`], [6], [broker → cliente], [`req_id`: 2; `status`: 1 (0 = ok, 1 = recusado)],
    [`BYE`], [7], [ambos], [`reason`: 1 (0 = normal, 1 = expulso)],
    [`BYE_ACK`], [8], [ambos], [vazio],
    [`ROUTE_ADD`], [9], [broker ↔ broker], [`qos`: 1; `filter_len`: 1; `filter`. Sem `REQ_ACK`: o TCP já garante a entrega],
    [`ROUTE_DEL`], [10], [broker ↔ broker], [`filter_len`: 1; `filter`],
  ),
  caption: [Mensagens do SubControl. Os corpos são validados: um corpo truncado, ou cujo texto não tem o tamanho anunciado, é erro de protocolo.],
) <tab-sc-msg>

=== Sessão, terminação e expulsão

O cliente liga-se por TCP à `broker_control` (com tentativas durante 3 s, porque todos os processos arrancam ao mesmo tempo) e envia `HELLO` com o seu papel, a porta UDP onde recebe datagramas e o seu `id`. O _broker_ responde com `HELLO_ACK`, que traz o `session_id` (32 bits, aleatório e não nulo) e a `data_port` do plano de dados. O cliente só envia o primeiro datagrama EventCast depois de receber o `HELLO_ACK`. O endereço IP do cliente é o da ligação TCP; só a porta UDP viaja no `HELLO`. O _broker_ espera até 5 s pelo `HELLO` e fecha a ligação se a primeira mensagem for outra.

Os pedidos `REGISTER`, `SUBSCRIBE` e `UNSUBSCRIBE` são confirmados por `REQ_ACK` com o mesmo `req_id`. Um pedido inválido (qos fora de 1 e 2, tópico que não tem três níveis, filtro com o carácter universal fora do fim) recebe `status = 1` e a sessão continua; uma mensagem que o papel não pode enviar (por exemplo, um publicador a subscrever) fecha a ligação. A terminação ordenada usa `BYE` e `BYE_ACK`. A expulsão de um subscritor que deixou de confirmar (@sec-fiabilidade) é feita com `BYE` (`reason = 1`), seguido do fecho do socket TCP e do descarte da fila desse subscritor. O mesmo mecanismo de sessão serve entre _brokers_, com `role = 3` (@sec-brokers).

== EventCast (plano de dados, UDP)

=== Cabeçalhos

O datagrama `DATA` tem um cabeçalho fixo de 17 bytes (@tab-ec-hdr), seguido de `topic` (`topic_len` bytes) e de `payload` (`payload_len` bytes, até 1200 para evitar fragmentação IP).

#figure(
  tabela((auto, auto, auto, 1fr),
    [*Campo*], [*Offset*], [*Bytes*], [*Significado*],
    [`type`], [0], [1], [1 = `DATA`, 2 = `ACK`],
    [`flags`], [1], [1], [Bits 0–1: qos (1 ou 2); bit 2: retransmissão; bit 3: encaminhado entre _brokers_],
    [`session_id`], [2], [4], [Sessão SubControl do cliente a que o fluxo pertence],
    [`seq`], [6], [4], [Número de sequência do salto: só tem significado entre dois vizinhos],
    [`message_id`], [10], [4], [Identificador da publicação, inalterado de ponta a ponta],
    [`topic_len`], [14], [1], [Tamanho do tópico],
    [`payload_len`], [15], [2], [Tamanho do conteúdo],
  ),
  caption: [Cabeçalho do `DATA` do EventCast (17 bytes).],
) <tab-ec-hdr>

#figure(
  tabela((auto, auto, auto, 1fr),
    [*Campo*], [*Offset*], [*Bytes*], [*Significado*],
    [`type`], [0], [1], [2 = `ACK`],
    [`flags`], [1], [1], [Reservado; 0],
    [`session_id`], [2], [4], [Sessão do cliente],
    [`ack_seq`], [6], [4], [Próximo `seq` esperado (confirmação cumulativa)],
    [`sack`], [10], [4], [Bitmap: o bit _i_ indica que `ack_seq` + 1 + _i_ já foi recebido],
  ),
  caption: [Mensagem `ACK` do EventCast (14 bytes). O recetor confirma cada `DATA` recebido, incluindo duplicados.],
) <tab-ec-ack>

=== Validação, truncagem e _wrap-around_

Um datagrama é descartado em silêncio, e contado, se: for mais curto que o cabeçalho; o seu tamanho for diferente de 17 + `topic_len` + `payload_len` (ou de 14, num `ACK`); o `type` for desconhecido; os bits de qos forem 0 ou 3; ou o tópico não for UTF-8 válido. Além disso, o _broker_ descarta um `DATA` cujo `session_id` não seja o de uma sessão ativa de publicador, cujo endereço de origem não seja o anunciado no `HELLO`, ou cujo tópico o publicador não tenha registado; o subscritor só aceita datagramas vindos do endereço do _broker_ e com o seu próprio `session_id`.

O `seq` tem 32 bits e dá a volta: o contador começa em 1 e, depois de $2^32 - 1$, passa a 0 (aritmética módulo $2^32$, como no TCP). A comparação usa aritmética modular, $a < b$ se $(b - a) mod 2^32 < 2^31$, e como a janela é muito inferior a $2^31$ não há ambiguidade.

== Fiabilidade sobre UDP <sec-fiabilidade>

O mecanismo escolhido é _sliding window_ com _selective repeat_, de janela $W$ (valor inicial: 16). O emissor mantém, por destinatário, um mapa `seq` → (datagrama, instante de envio, tentativas). O recetor confirma com `ACK` cumulativo (`ack_seq`) mais o bitmap `sack` [3], pelo que o emissor retransmite apenas o que se perdeu e não tudo o que vinha a seguir. A mesma implementação serve de _stop-and-wait_ com $W = 1$; a janela altera-se com a variável de ambiente `EVENTCAST_WINDOW`, para comparar os dois modos. O bitmap `sack` descreve 32 números de sequência, pelo que $W ≤ 32$, e um `DATA` mais de 32 à frente do esperado é ignorado. O recetor envia sempre `ACK`, mesmo para um duplicado: um duplicado só existe se o `ACK` anterior se perdeu, e sem novo `ACK` o emissor retransmitiria indefinidamente.

#figure(
  tabela((3cm, 3cm, 1fr),
    [*Temporizador*], [*Valor*], [*Quando expira*],
    [RTO], [200 ms inicial; depois adaptativo [2], entre 50 ms e 2 s], [Retransmite só esse `seq`, com o bit de retransmissão; o RTO duplica (_backoff_) até ao teto de 2 s],
    [`evict_after`], [da configuração], [O _broker_ expulsa o subscritor: `BYE`, fecha o TCP, descarta a fila. Não se aplica a vizinhos],
    [_Tick_ do _broker_], [50 ms], [Verifica RTOs e prazos de expulsão],
    [Ligação TCP do cliente], [3 s], [O cliente desiste do `connect`],
    [Resposta a um pedido], [3 s], [O cliente desiste do pedido SubControl],
    [`HELLO` no _broker_], [5 s], [O _broker_ fecha a ligação sem `HELLO`],
    [Espera pelo vizinho], [3 s], [O _broker_ com o maior (IP, porta) deixa de esperar e liga ele próprio],
    [Nova tentativa a um vizinho], [0,5 s], [Volta a tentar o `connect` ao vizinho, até ao fim de `duration`],
    [`HELLO_ACK` do vizinho], [3 s], [Fecha a tentativa e recomeça],
  ),
  caption: [Temporizadores e comportamento à expiração. No CORE as retransmissões saíram cerca de 50 ms depois do original (@sec-core), que é o mínimo do estimador.],
) <tab-timers>

O RTO adaptativo segue a estimativa de RTT suavizado e variância usada no TCP [2], sem medir o RTT em retransmissões. Para a expulsão, o _broker_ guarda por subscritor o instante do último `ACK` e o instante em que passou a haver algo pendente, e expulsa quando o intervalo desde o maior dos dois atinge `evict_after`: nem antes (perder-se-ia um subscritor vivo) nem muito depois (acumular-se-iam filas para subscritores que já não existem). A verificação corre no ciclo de 50 ms do _broker_; nos testes, com `evict_after = 2`, a expulsão ocorreu entre 2,0 e 2,5 s depois do último `ACK`.

== Garantias de entrega: G1 e G2 <sec-garantias>

A retransmissão é a mesma nos dois níveis; a diferença está na decisão do recetor ao receber um `DATA` (@alg-recetor). Em G1 uma publicação retransmitida fica registada tantas vezes quantas chegar; em G2 o registo nunca tem a mesma publicação duas vezes. Numa rede que perde pacotes não é possível garantir que uma mensagem seja _transmitida_ exatamente uma vez; o que se garante é que o subscritor nunca a _registe_ repetida.

#figure(
  align(left)[
    ```
    ao receber DATA:
        enviar ACK              # sempre, mesmo a duplicados
        se qos == 2 e (topic, message_id) já visto:
            descartar
        senão:
            se qos == 2: marcar como visto
            escrever linha no registo
    ```
  ],
  caption: [Decisão do recetor: a única diferença entre G1 e G2.],
  kind: "algoritmo",
  supplement: [Algoritmo],
) <alg-recetor>

A chave de duplicados é `(topic, message_id)`, única porque dois publicadores nunca partilham um tópico. Como o `message_id` é um contador por tópico, guarda-se por tópico um piso (todos os identificadores até esse valor foram vistos) e o conjunto dos que o ultrapassam, o que limita a memória. Em G2 o _broker_ também elimina as retransmissões do publicador antes do _fan-out_, com uma tabela igual por sessão de publicador (e, na quarta fase, por vizinho): uma publicação repetida é confirmada mas não volta a ser entregue nem encaminhada, o que poupa rede em todos os saltos seguintes. Em G1 o _broker_ não guarda este estado e reencaminha tudo o que chega. O subscritor mantém a sua própria tabela, porque as retransmissões do _broker_ também geram duplicados. A garantia de uma entrega é a mais fraca entre a do fluxo e a da subscrição: quem publica decide quanto vale o que publica.

== Fan-out e correspondência de filtros

Um tópico de publicação tem sempre três níveis, `regiao/estacao/metrica`, sem carácter universal; um filtro é um tópico completo ou um prefixo terminado em `/*`. Com profundidade fixa, um tópico `a/b/c` só pode corresponder às chaves `a/b/c`, `a/b/*` e `a/*`. O _broker_ guarda um dicionário filtro → {sessão: qos} e faz três consultas por publicação; a união dos resultados dá uma entrada por subscritor, com o qos mais forte dos filtros sobrepostos, o que implementa a cópia única. O qos da entrega é o mínimo entre o do fluxo e esse valor, e viaja nos `flags` do `DATA`.

Por subscritor, o _broker_ mantém estado independente (janela, mapa de pendentes, RTO, último `ACK`) com fila limitada. Um subscritor parado só enche a sua fila e acaba expulso, sem atrasar os restantes.

== Brokers vizinhos (quarta fase) <sec-brokers>

*Sessão entre vizinhos.* Cada _broker_ conhece os vizinhos pelas chaves `peer` (endereço de controlo). Para que exista uma só sessão por par, liga o extremo com o menor par (IP, porta de controlo); o outro espera até 3 s e, se a sessão não aparecer (por exemplo, porque o vizinho arrancou mais tarde), liga ele próprio. A sessão é a do SubControl: `HELLO` com `role = 3`, a porta de dados do emissor em `udp_port` e a sua porta de controlo no campo extra `control_port`, que permite ao outro lado reconhecê-lo como o vizinho declarado; o `HELLO_ACK` devolve o `session_id` e a `data_port`. O mesmo `session_id` serve os dois sentidos da ligação. Uma segunda sessão para um vizinho já ligado é recusada com `status = 1`. A ligação TCP sai do endereço `bind` do _broker_, para que o vizinho veja o IP certo.

*Plano de dados.* Uma publicação segue entre vizinhos num `DATA` com o bit de encaminhamento (`flags` bit 3), o `session_id` da ligação, um `seq` novo desse salto e o `message_id` inalterado. Cada ligação tem o seu emissor e recetor EventCast (janela, `sack`, RTO), os mesmos dos clientes: a fiabilidade é salto a salto. Um vizinho que não confirma não é expulso (é infraestrutura, não um cliente); as retransmissões seguem com _backoff_ até 2 s e a fila é limitada. Em G2, cada ligação tem também a sua tabela de duplicados, para que uma retransmissão de um vizinho não seja entregue nem reencaminhada duas vezes.

*Propagação de subscrições.* Cada _broker_ guarda, por vizinho, as rotas que este lhe anunciou (filtro → qos) e as que já lhe anunciou. O que anuncia a um vizinho é a união dos seus filtros locais com as rotas aprendidas dos *outros* vizinhos (_split horizon_: nunca se devolve uma rota a quem a anunciou), sumarizada: um filtro coberto por outro mais largo com qos igual ou maior é omitido (por exemplo, `north/station7/humidity` qos 1 sob `north/*` qos 1). Sempre que uma subscrição local, uma rota aprendida ou uma ligação muda, recalcula-se esse conjunto e envia-se só a diferença: `ROUTE_ADD` para o que é novo ou mudou de qos, `ROUTE_DEL` para o que deixou de ser preciso. Quando uma sessão entre vizinhos se estabelece, cada lado anuncia tudo o que já tem, o que cobre subscrições feitas antes do arranque do vizinho; uma subscrição feita durante a execução (`at`) propaga-se ao longo da linha da mesma maneira (@fig-seq3). Os anúncios não são confirmados: viajam sobre TCP, que os entrega por ordem e sem perda.

*Encaminhamento.* Ao receber uma publicação (de um publicador ou de um vizinho), o _broker_ entrega-a aos subscritores locais e envia-a a cada vizinho, exceto aquele de onde veio, cujas rotas correspondam ao tópico; a consulta é a mesma das subscrições locais (três chaves por tópico). O qos do salto é o mínimo entre o do fluxo e o da rota, e a garantia final de cada subscritor é o mínimo com o da sua própria subscrição. Com _flooding_ (`BROKER_FORWARDING=flood`, só para medir), não há anúncios: cada publicação vai a todos os vizinhos exceto o de origem. Numa linha de _brokers_ o _split horizon_ basta para não haver ciclos; numa topologia com ciclos seria preciso também eliminar duplicados pelo `message_id` em G1, o que não fizemos porque o enunciado fixa a linha.

*Custo e medição.* A propagação desloca custo para o plano de controlo (uns poucos `ROUTE_ADD`/`ROUTE_DEL` por alteração de subscrição); o _flooding_ desloca-o para o plano de dados (uma publicação que ninguém pediu atravessa a linha inteira). O mínimo necessário numa ligação é um datagrama por publicação com algum interessado do outro lado, mais as retransmissões que a perda exigir. No fim de `duration`, cada _broker_ escreve no `stderr`, por ligação, as mensagens de controlo e de rotas enviadas e recebidas e os datagramas de dados enviados, retransmitidos e recebidos (o _broker_ não escreve registo de entregas); a captura em cada ligação confirma os mesmos números.

// ===== simulacao =====
= Execuções simuladas (_dry run_) <sec-sim>

== Sessão e primeira entrega (implementado)

A @fig-seq1 mostra, com o valor dos campos, o que acontece desde o arranque até à primeira entrega, com um subscritor, um _broker_ e um publicador. O subscritor e o publicador estabelecem sessão em paralelo; cada um recebe o seu `session_id` e a mesma `data_port` do _broker_. Só depois de o publicador registar o fluxo segue o primeiro datagrama `DATA`. O _broker_ entrega ao subscritor um datagrama com o `session_id` do subscritor e um `seq` novo, mas com o mesmo `message_id` (`mid`): é a diferença entre os dois identificadores.

#figure(
  seqdiag(
    ([Subscritor sub1], [Broker], [Publicador pub1]),
    (
      (a: 0, b: 1, label: [`HELLO` role=2 udp=9001 \ id=sub1]),
      (a: 1, b: 0, label: [`HELLO_ACK` status=0 \ sid=0000BEEF dport=7311]),
      (a: 0, b: 1, label: [`SUBSCRIBE` req=1 qos=2 \ north/station7/humidity]),
      (a: 1, b: 0, label: [`REQ_ACK` req=1 \ status=0]),
      (a: 2, b: 1, label: [`HELLO` role=1 udp=9002 \ id=pub1]),
      (a: 1, b: 2, label: [`HELLO_ACK` status=0 \ sid=A1B2C3D4 dport=7311]),
      (a: 2, b: 1, label: [`REGISTER` req=1 qos=2 \ north/station7/humidity]),
      (a: 1, b: 2, label: [`REQ_ACK` req=1 \ status=0]),
      (a: 2, b: 1, udp: true, label: [`DATA` sid=A1B2C3D4 \ seq=1 mid=1 qos=2]),
      (a: 1, b: 0, udp: true, label: [`DATA` sid=0000BEEF \ seq=1 mid=1 qos=2]),
    ),
  ),
  kind: image, supplement: [Figura],
  caption: [Sessão SubControl (linha contínua, TCP) e primeira entrega EventCast (tracejada, UDP).],
) <fig-seq1>

== Perda de um datagrama (simulado, fase 2)

A @fig-seq2 mostra o comportamento especificado para um fluxo com `qos = 2` e uma perda: o segundo datagrama do publicador perde-se (×). O _broker_ continua a receber os seguintes e o seu `ACK` passa a trazer o bitmap `sack`, a indicar que o `seq` 3 já chegou apesar de faltar o 2. Quando o RTO expira, o publicador retransmite *só* o `seq` 2, marcado com o bit de retransmissão; o `ACK` seguinte, cumulativo, cobre já o 3. Esta é a execução simulada que os testes sob perda da fase 2 devem reproduzir e confirmar em captura.

#figure(
  seqdiag(
    ([Publicador], [Broker], [Subscritor]),
    (
      (a: 0, b: 1, udp: true, label: [`DATA` sid=A1B2C3D4 \ seq=1 mid=1 qos=2]),
      (a: 1, b: 0, udp: true, label: [`ACK` ack=2 \ sack=0b0]),
      (a: 1, b: 2, udp: true, label: [`DATA` sid=0000BEEF \ seq=1 mid=1 qos=2]),
      (a: 0, b: 1, udp: true, lost: true, label: [`DATA` seq=2 mid=2 \ (perdido)]),
      (a: 0, b: 1, udp: true, label: [`DATA` seq=3 mid=3]),
      (a: 1, b: 0, udp: true, label: [`ACK` ack=2 \ sack=0b1 (recebeu o 3)]),
      (a: 1, b: 2, udp: true, label: [`DATA` seq=2 mid=3]),
      (a: 2, b: 1, udp: true, label: [`ACK` ack=3 \ sack=0b0]),
      (a: 0, b: 1, udp: true, label: [`DATA` seq=2 mid=2 \ RETX (RTO expirou)]),
      (a: 1, b: 0, udp: true, label: [`ACK` ack=4 \ sack=0b0]),
      (a: 1, b: 2, udp: true, label: [`DATA` seq=3 mid=2]),
      (a: 2, b: 1, udp: true, label: [`ACK` ack=4 \ sack=0b0]),
    ),
  ),
  kind: image, supplement: [Figura],
  caption: [Execução simulada com perda do segundo datagrama (× = perdido; _fan-out_ para um subscritor).],
) <fig-seq2>

Repare-se em como o `seq` é numerado por salto: a publicação com `mid` 3 chega ao subscritor com `seq` 2 e a de `mid` 2, que se atrasou, com `seq` 3. A ordem de chegada não é a da publicação, e não tentamos preservá-la: nem G1 nem G2 dizem nada sobre ordem.


== Subscrição temporizada a dois saltos (fase 4)

A @fig-seq3 mostra a quarta fase na topologia do CORE, com os três _brokers_ em linha. As sessões entre vizinhos abrem-se pela regra do menor endereço (broker1 liga a broker2, broker2 a broker3), cada uma com o seu `session_id` (`L12`, `L23`). Aos 6 s, a ação `at` do sub1 subscreve `north/station7/*` com qos 2; o broker3 confirma, e o `ROUTE_ADD` atravessa a linha até ao broker1. Só a partir daí a publicação seguinte de pub1 (`mid` 41) sai do broker1: em cada salto leva um `seq` desse salto e o bit de encaminhamento (`fwd`), e chega a sub1 com o mesmo `mid`. Cada salto confirma com o seu `ACK`; mostram-se só os do primeiro e do último.

#figure(
  seqdiag(
    ([sub1], [broker3], [broker2], [broker1], [pub1]),
    (
      (a: 3, b: 2, label: [`HELLO` role=3 \ udp=7311 cp=7310]),
      (a: 2, b: 3, label: [`HELLO_ACK` \ sid=L12 dport=7311]),
      (a: 2, b: 1, label: [`HELLO` role=3 \ udp=7311 cp=7310]),
      (a: 1, b: 2, label: [`HELLO_ACK` \ sid=L23 dport=7311]),
      (a: 0, b: 1, label: [`SUBSCRIBE` qos=2 (6 s) \ `north/station7/*`]),
      (a: 1, b: 0, label: [`REQ_ACK` \ status=0]),
      (a: 1, b: 2, label: [`ROUTE_ADD` qos=2 \ `north/station7/*`]),
      (a: 2, b: 3, label: [`ROUTE_ADD` qos=2 \ `north/station7/*`]),
      (a: 4, b: 3, udp: true, label: [`DATA` sid=pub1 q=2 \ seq=41 mid=41]),
      (a: 3, b: 4, udp: true, label: [`ACK` ack=42 \ sack=0]),
      (a: 3, b: 2, udp: true, label: [`DATA` fwd q=2 \ sid=L12 seq=1 mid=41]),
      (a: 2, b: 1, udp: true, label: [`DATA` fwd q=2 \ sid=L23 seq=1 mid=41]),
      (a: 1, b: 0, udp: true, label: [`DATA` sid=sub1 q=2 \ seq=1 mid=41]),
      (a: 0, b: 1, udp: true, label: [`ACK` ack=2 \ sack=0]),
    ),
    fs: 5.6pt,
  ),
  kind: image, supplement: [Figura],
  caption: [Execução simulada da fase 4: sessões entre vizinhos, subscrição temporizada (`at`) propagada por `ROUTE_ADD` e entrega a dois saltos. `L12`, `L23`, `pub1` e `sub1` abreviam os `session_id` de 32 bits.],
) <fig-seq3>


// ===== testes =====
= Testes e resultados <sec-testes>

== Testes automáticos implementados

Todos os testes correm a partir de qualquer diretoria e não dependem do CORE. Os que envolvem processos lançam o _broker_ e os clientes pelo mesmo ponto de entrada do `run.sh`, com configurações geradas em diretorias temporárias e portas livres, e conferem os registos como o faria o banco de testes (@tab-testes). A rede é a interface de _loopback_; nos testes da fase 2 as perdas são simuladas por um gancho (`EVENTCAST_LOSS`) que faz cada processo descartar uma fração dos datagramas que envia, `DATA` e `ACK`, e que fica desligado por omissão. O subscritor que deixa de responder é simulado com `SIGSTOP` e `SIGCONT`.

#figure(
  tabela((auto, 1fr, auto, auto),
    [*Ficheiro*], [*O que verifica*], [*Casos*], [*Resultado*],
    [`test_subcontrol`], [Cabeçalho e corpos (ida e volta, bytes exatos, corpo truncado, tipo desconhecido, `length` excessivo); delimitação com uma mensagem entregue byte a byte, duas mensagens num só envio e fim da ligação a meio de uma mensagem], [15], [OK],
    [`test_eventcast`], [`DATA` e `ACK` (ida e volta, bytes exatos); truncagem em vários pontos, tamanho incoerente, qos inválido, tipo desconhecido; comparação de `seq` com volta], [13], [OK],
    [`test_filtro`], [Validação de tópicos e filtros; as 3 chaves possíveis; seletividade; cópia única com filtros sobrepostos; qos mais forte; vários publicadores; remoção], [8], [OK],
    [`test_sessao`], [_Broker_ real: `HELLO` devolve a `data_port`; sessões distintas; `REGISTER`, `SUBSCRIBE`, `UNSUBSCRIBE`; qos inválido recusado; papel errado e primeira mensagem que não é `HELLO` fecham a ligação; `BYE` ordenado; cabeçalho inválido; publicador e subscritor pelo ponto de entrada; dois publicadores], [10], [OK],
    [`test_entrega`], [Entrega ponta a ponta com vários subscritores (@tab-entrega)], [1], [OK],
    [`test_fiabilidade`], [Com relógio simulado: _stop-and-wait_ e janela; retransmissão só do que se perdeu, marcada como tal; _backoff_ até ao teto; RTO adaptativo e regra de Karn; critério de expulsão; recetor com `sack`, duplicados, fora da janela e volta do `seq`; emissor e recetor sobre um canal com 30 e 50 % de perda; `message_id` repetido entre publicadores], [24], [OK],
    [`test_perdas`], [Processos reais com perdas simuladas, em janela 16 e em _stop-and-wait_; subscritor parado menos e mais do que `evict_after`; independência entre subscritores], [4], [OK],
    [`test_g2`], [Processos reais com 20 % de perda: subscritor G2 sem repetições, G1 com repetições, qos da entrega = mínimo, filtros sobrepostos com qos diferentes (@sec-g2)], [1], [OK],
    [`test_routing`], [`HELLO` de _broker_ com `control_port` (e truncado); `ROUTE_ADD`/`ROUTE_DEL`; cobertura, sumarização, interesse com o qos mais forte, diferença entre anúncios], [9], [OK],
    [`test_brokers`], [Três _brokers_ em linha: entrega a dois saltos, `at` (subscrever e cancelar), tópico sem interessados que não sai de b1, o mesmo com 15 % de perda, e _flooding_ mais caro (@sec-res-brokers)], [3], [OK],
  ),
  caption: [Testes automáticos (88 casos no total) e resultados.],
) <tab-testes>

== Entrega ponta a ponta

O teste de entrega lança um _broker_, três subscritores e um publicador, com um fluxo de temperatura (`qos = 1`, 20 publicações a 20 por segundo) e um de humidade (`qos = 2`, 10 publicações a 10 por segundo), e confere os registos (@tab-entrega). Verifica também o formato das linhas (`<timestamp_ms> <id> <tópico> <message_id>`) e que o relógio é o Unix em milissegundos.

#figure(
  tabela((auto, 1fr, auto, auto),
    [*Processo*], [*Filtros*], [*Esperado*], [*Obtido*],
    [pub1], [(publica os dois fluxos)], [30 linhas], [30],
    [sub1], [`north/station7/*` e `north/station7/temperature` (sobrepostos)], [30, cada uma uma só vez], [30, sem repetições],
    [sub2], [`north/station7/humidity`], [10, só humidade], [10],
    [sub3], [`south/*`], [0], [0],
  ),
  caption: [Entrega com _fan-out_: seletividade e cópia única. Os pares (tópico, `message_id`) de sub1 coincidem com os do publicador.],
) <tab-entrega>

Numa rede sem perdas este teste mostra que o caminho existe e que os filtros se comportam; não põe à prova nenhum mecanismo de fiabilidade, por isso não é evidência de G1 nem de G2.

== Fiabilidade sob perda (_loopback_ com perdas simuladas) <sec-perdas>

Com um publicador (100 publicações a 50 por segundo, `qos = 1`), um _broker_ e um subscritor, medimos o tempo até todas as publicações distintas estarem no registo do subscritor, com e sem perda e com janela 1 (_stop-and-wait_) e 16 (@tab-medicao). Sem perdas os dois modos demoram o mesmo, porque o que limita é o ritmo de publicação. Com 15 % de perda em cada sentido, o _stop-and-wait_ demora cerca de oito vezes mais: cada perda custa pelo menos um RTO, com um só datagrama em trânsito, e isto acontece nos dois saltos. A janela de 16 com `ACK` cumulativo e `sack` quase não é afetada, e regista bastantes menos repetições, porque um `ACK` perdido é coberto pelo seguinte.

#figure(
  tabela((auto, auto, auto, auto, auto, auto, auto, auto),
    [*Janela*], [*Perda*], [*Distintas*], [*Registos*], [*Repetidas*], [*Tempo (s)*], [*Retx pub.*], [*Retx _broker_*],
    [1], [0 %], [100], [100], [0], [1,98], [0], [0],
    [16], [0 %], [100], [100], [0], [1,98], [0], [0],
    [1], [15 %], [100], [148], [48], [16,55], [41], [48],
    [16], [15 %], [100], [102], [2], [2,11], [18], [12],
  ),
  caption: [Entrega de 100 publicações com `qos = 1`: _stop-and-wait_ contra janela 16, em _loopback_. Uma execução por linha, com semente fixa; os valores são indicativos. A verificação na topologia real está na @sec-core.],
) <tab-medicao>

Em todas as execuções com perda os subscritores G1 registaram repetições, como se espera: uma publicação retransmitida fica registada tantas vezes quantas chegar. Com `qos = 1` parte das repetições vem do _broker_, que em G1 reencaminha também as retransmissões do publicador (@sec-garantias).

*Subscritor que deixa de responder.* Com `SIGSTOP` durante 2 s e `evict_after = 5`, o subscritor mantém a sessão e acaba por receber todas as publicações. Com `SIGSTOP` durante 7 s e `evict_after = 2`, o _broker_ expulsa-o ao fim de 2,0 a 2,5 s sem confirmações, e nenhuma publicação posterior lhe é entregue; um segundo subscritor, em paralelo, recebe as 150 publicações com atraso inferior a 1 s, o que mostra a independência das entregas.

== G1 e G2 com vários subscritores (_loopback_, 20 % de perda) <sec-g2>

Um publicador envia 150 publicações de humidade com `qos = 2` e 150 de temperatura com `qos = 1`, ambas a 50 por segundo, a um _broker_ com quatro subscritores, com 20 % de perda simulada em todos os datagramas que cada processo envia (@tab-g2). O subscritor `sub_min` pede humidade com `qos = 1`: recebe-a em G1, porque a garantia é o mínimo entre o fluxo e a subscrição. O `sub_sob` tem filtros sobrepostos com qos diferentes (`north/station7/*` qos 1 e `north/station7/humidity` qos 2): recebe uma só cópia de cada publicação, a de humidade com o qos mais forte.

#figure(
  tabela((auto, 1fr, auto, auto, auto, auto),
    [*Subscritor*], [*Filtros (qos)*], [*Garantia*], [*Distintas*], [*Registos*], [*Repetidas*],
    [`sub_g2`], [humidade (2)], [G2], [150], [150], [0],
    [`sub_g1`], [temperatura (1)], [G1], [150], [158], [8],
    [`sub_min`], [humidade (1)], [G1 (mínimo)], [150], [157], [7],
    [`sub_sob`], [`north/station7/*` (1) e humidade (2)], [G2 hum., G1 temp.], [300], [310], [0 hum., 10 temp.],
  ),
  caption: [Entrega com 20 % de perda (semente fixa, uma execução); humidade e temperatura são os tópicos `north/station7/humidity` e `north/station7/temperature`. Sem perda, os quatro registam exatamente as publicações pedidas, sem repetidas.],
) <tab-g2>

Com perda, todos os subscritores recebem todas as publicações pedidas. Os que estão em G2 nunca registam uma repetição, apesar de o _broker_ ter feito 226 retransmissões no conjunto dos subscritores; os que estão em G1 registam-nas, como devem, e a prova de que não eliminam duplicados é precisamente que elas aparecem. O _broker_ eliminou ainda 3 retransmissões do publicador em `qos = 2`, que não chegaram a gerar datagramas para os subscritores. O mesmo cenário corre como teste automático (`test_g2`).

== Três _brokers_ em linha (_loopback_) <sec-res-brokers>

Três _brokers_ em linha, b1 — b2 — b3. O publicador liga-se a b1 e publica 80 temperaturas (`qos = 1`) e 80 humidades (`qos = 2`) a 10 por segundo, e 40 publicações de `east/station1/pm25`, que ninguém subscreve. Em b3, `sub1` subscreve `north/station7/*` (qos 1) e `north/station7/humidity` (qos 2), e `late` não subscreve nada no arranque mas tem `at = 6 subscribe=north/station7/temperature qos=1`; em b2, `unsub` subscreve a temperatura e tem `at = 6 unsubscribe=...`. A @tab-brokers dá, por ligação, o que cada modo custou, lido nos contadores que cada _broker_ escreve no fim.

#figure(
  tabela((auto, auto, auto, auto, auto, auto),
    [*Modo*], [*Perda*], [*Ligação*], [*`DATA` (originais)*], [*Retransmissões*], [*Rotas (→ / ←)*],
    [Propagação], [0 %], [b1 → b2], [160], [0], [0 / 8],
    [], [], [b2 → b3], [160], [0], [2 / 6],
    [_Flooding_], [0 %], [b1 → b2], [200], [0], [0 / 0],
    [], [], [b2 → b3], [200], [0], [0 / 0],
    [Propagação], [15 %], [b1 → b2], [162], [39], [0 / 6],
    [], [], [b2 → b3], [165], [45], [2 / 6],
    [_Flooding_], [15 %], [b1 → b2], [206], [48], [0 / 0],
    [], [], [b2 → b3], [211], [39], [0 / 0],
  ),
  caption: [Custo por ligação entre _brokers_. Rotas: mensagens `ROUTE_ADD`/`ROUTE_DEL` em cada sentido. Com 200 publicações das quais 160 têm interessados em b3. O mínimo necessário é 160 `DATA` em cada ligação. Uma execução por linha, com semente fixa.],
) <tab-brokers>

Com propagação de subscrições cada ligação leva exatamente o mínimo, 160 datagramas: as 40 publicações sem interessados não saem de b1. Com _flooding_ levam 200, ou seja 25 % a mais, e o excesso cresce com a proporção de tópicos que ninguém subscreve e com o comprimento da linha. Em troca, a propagação gastou entre 6 e 8 mensagens `ROUTE_ADD`/`ROUTE_DEL` por ligação, quase todas no arranque, à medida que as sessões e as subscrições aparecem (um filtro anunciado e depois coberto por `north/station7/*` é substituído) e aos 6 s, com o `at`; são mensagens TCP de poucos bytes, e o seu número depende das alterações de subscrição, não do número de publicações. Com 15 % de perda, os originais passam ligeiramente de 160 porque, em G1, o _broker_ reencaminha também as retransmissões do publicador cujo original chegou; em G2 isso não acontece (@sec-garantias).

Em todas as execuções `sub1`, a dois saltos, recebeu as 160 publicações, sem repetições de humidade (G2) mesmo com perda e com repetições de temperatura (G1, 9 a 14). O `late` recebeu as temperaturas com `message_id` 31 a 80: as publicações começam aos 3 s, a 10 por segundo, e a subscrição aos 6 s atravessou b3 e b2 antes de a 31.ª sair de b1. O `unsub` recebeu as de 1 a 30 e mais nenhuma. Os três cenários correm como teste automático (`test_brokers`).

== Testes no CORE (topologia real) <sec-core>

Repetimos a entrega ponta a ponta na topologia da @fig-topo, construída no CORE com os endereços das Tabelas 2 e 3 do enunciado e apenas os nós de que a fase 2 precisa: pub1, sub1 a sub3 e broker1. Depois de o OSPF convergir, confirmámos com `ping` e `traceroute` que as LAN se alcançam. Os três papéis arrancam pelo `run.sh`, com caminhos absolutos e a partir de uma diretoria que não é a do código. O _broker_ escuta em 10.0.3.20 (controlo 7310, dados 7311) com `duration = 90` e `evict_after = 5`; o publicador espera `start_after = 2` s e publica `north/station7/temperature` com `qos = 1`, 200 publicações a 10 por segundo, com `drain = 10`; o subscritor tem `duration = 45` e subscreve o mesmo tópico com `qos = 1`. Cada publicação segue de pub1 a r1, por L1 até r2 e ao _broker_, e volta pelo mesmo caminho até sub1. Fizemos duas execuções: sem perda e com 10 % de perda configurada na ligação L1 do CORE (@tab-core).

#figure(
  tabela((auto, auto, auto, auto, auto, auto),
    [*Condição*], [*Distintas*], [*Registos*], [*Publicações repetidas*], [*Duração (s)*], [*Retx broker → sub1*],
    [Sem perda], [200], [200], [0], [≈ 20], [n/d],
    [10 % de perda em L1], [200], [228], [25], [19,95], [37],
  ),
  caption: [Entrega de 200 publicações com `qos = 1` no CORE. A duração é o intervalo entre a primeira e a última linha do registo de sub1; as retransmissões contam-se na captura feita no _broker_ (`flags` com o bit de retransmissão).],
) <tab-core>

Nas duas execuções o registo de sub1 contém as 200 publicações de pub1, com o formato e o relógio pedidos (a diferença entre os dois ficheiros, ordenados por tópico e `message_id`, é vazia). Sem perda não há repetições. Com 10 % de perda continuam a chegar todas, e o registo tem 28 linhas a mais, que correspondem a 25 publicações registadas mais do que uma vez (algumas chegaram três vezes): é a semântica de G1, em que uma retransmissão cujo original também chegou fica registada duas vezes. A captura mostra 37 retransmissões do _broker_ para sub1, mais do que as repetições registadas. A diferença é esperada: uma retransmissão cujo original se perdeu entrega a publicação pela primeira vez e não gera repetição, e uma retransmissão pode, ela própria, perder-se. O tempo total (19,95 s) é praticamente o de uma execução sem perda, porque com a janela de 16 e o `sack` as perdas são cobertas sem atrasar as publicações seguintes.

A @tab-captura mostra um excerto da captura feita no _broker_ (interface do lado de L1), filtrada para os datagramas do _broker_ para sub1. O `flags` 01 é um `DATA` com `qos = 1`; o 05 é o mesmo com o bit de retransmissão. Tanto o `seq` 2 como o 9 foram retransmitidos cerca de 50 ms depois do original, e o datagrama que se segue a cada retransmissão é um `seq` novo (3 e 10): o _broker_ retransmite só o que não foi confirmado, e não repete o que vinha a seguir.

#figure(
  tabela((auto, auto, auto, auto, 1fr),
    [*Trama*], [*t (s)*], [*flags*], [*seq*], [*Leitura*],
    [7], [0,101], [01], [2], [`DATA` original],
    [8], [0,152], [05], [2], [Retransmissão, 51 ms depois],
    [12], [0,153], [01], [3], [Segue um `seq` novo],
    [36], [0,702], [01], [9], [`DATA` original],
    [37], [0,752], [05], [9], [Retransmissão, 50 ms depois],
    [41], [0,801], [01], [10], [Segue um `seq` novo],
  ),
  caption: [Excerto da captura no _broker_ com 10 % de perda em L1: datagramas do _broker_ para sub1.],
) <tab-captura>

*Valor do RTO.* As retransmissões saem 50 ms depois do original, e não aos 200 ms do valor inicial: no CORE o RTT medido pelo estimador é muito pequeno, e o RTO desce até ao seu mínimo (50 ms). Este valor coincide com o período do _tick_ do _broker_, pelo que 50 ms é também a granularidade com que uma expiração é detetada.

*Limite desta captura.* Com 10 publicações por segundo, o intervalo entre publicações (100 ms) é maior do que o RTO, pelo que entre um `seq` e a sua retransmissão não há outros `seq` em trânsito. A captura mostra que a retransmissão é seletiva no sentido em que o _broker_ não repete o que já enviou, mas não é a demonstração mais forte (uma perda com vários datagramas depois dela já enviados), que exige uma carga maior.

== Estado dos testes na topologia real <sec-core-plano>

A @tab-plano resume, para cada observação que o enunciado pede, onde já foi feita e o que falta repetir no CORE. As configurações da quarta fase (três _brokers_ em 10.0.3.20, 10.0.4.20 e 10.0.5.20, ligados por `peer`) e os passos estão em `core/`.

#figure(
  tabela((3.1cm, 1fr, 3.4cm),
    [*Teste*], [*Condições e o que se observa*], [*Estado*],
    [Sessão antes dos dados], [Captura em L1: _handshake_ TCP e `HELLO_ACK` antes do 1.º datagrama UDP de cada cliente], [Por capturar no CORE],
    [G1 sob perda], [Perda em L1 de 5, 10 e 20 %: chegam todas, com repetidas], [CORE a 10 % (@tab-core); _loopback_ a 15 e 20 %],
    [G2 sob perda], [As mesmas perdas, `qos = 2`: nenhuma repetição no registo], [_Loopback_ a 20 % (@tab-g2); CORE por fazer],
    [Retransmissão seletiva], [Só o `seq` perdido é retransmitido], [Parcial (@tab-captura)],
    [Rajada], [1000 publicações a 500 por segundo com perda: chegam todas; vários `DATA` por `ACK`], [Por fazer no CORE],
    [Subscritor parado], [`SIGSTOP`/`SIGCONT` menos e mais do que `evict_after`; o outro subscritor sem atraso], [_Loopback_ (@sec-perdas); CORE por fazer],
    [Seletividade e cópia única], [Nenhum datagrama para quem não pediu ou cancelou; um por entrega com filtros sobrepostos], [_Loopback_ (@tab-entrega, @tab-g2); captura por fazer],
    [Subscrições temporizadas], [`at` com `subscribe` e `unsubscribe`: entrega só entre os dois], [_Loopback_ (@sec-res-brokers)],
    [Vários _brokers_], [Datagramas por publicação e pacotes de controlo em cada ligação, contra o mínimo; _flooding_ contra propagação], [_Loopback_ (@tab-brokers); captura por ligação no CORE por fazer],
  ),
  caption: [Observações pedidas, onde já foram feitas e o que falta repetir no CORE.],
) <tab-plano>


// ===== conclusao =====
= Conclusões e trabalho futuro <sec-conc>

As quatro fases estão implementadas. O sistema arranca pelo `run.sh` a partir de qualquer diretoria, estabelece a sessão SubControl antes de usar o EventCast e escreve registos no formato e no relógio pedidos. A fiabilidade sobre UDP (`ACK` cumulativo com `sack`, retransmissão seletiva, RTO adaptativo, `drain` e expulsão) foi verificada em _loopback_ e na topologia real do CORE, onde a captura mostra a retransmissão de um único `seq`. A diferença entre G1 e G2 está numa só decisão do recetor, e os testes mostram as duas faces: com 20 % de perda os subscritores G2 nunca registam uma repetição e os G1 registam-nas. Na quarta fase, três _brokers_ em linha entregam a dois saltos, incluindo a subscrições feitas durante a execução, e a propagação de subscrições leva em cada ligação exatamente os datagramas necessários, contra 25 % a mais com _flooding_ no cenário medido, a troco de 6 a 8 mensagens de controlo por ligação. Os 88 testes automáticos passam.

O que falta, por ordem:

+ *No CORE:* repetir na topologia real o que já está verificado em _loopback_ (@tab-plano): o subscritor parado, G2 sob perda, a rajada, as capturas da sessão antes dos dados, da seletividade e dos filtros sobrepostos, e a captura em cada ligação entre _brokers_ para confirmar a @tab-brokers.
+ *Limitações conhecidas:* a eliminação de ciclos entre _brokers_ assenta no _split horizon_, suficiente numa linha mas não numa topologia com ciclos; e o RTO mínimo de 50 ms coincide com o _tick_ do _broker_, pelo que numa rede mais lenta convém confirmar estes valores com `tc netem`.

#heading(numbering: none)[Referências]
#set text(size: 9pt)
#set par(hanging-indent: 1.4em)

[1] OASIS: _MQTT Version 5.0_. OASIS Standard, 2019.

[2] Paxson, V., Allman, M., Chu, J., Sargent, M.: _Computing TCP's Retransmission Timer_. RFC 6298, IETF, 2011.

[3] Mathis, M., Mahdavi, J., Floyd, S., Romanow, A.: _TCP Selective Acknowledgment Options_. RFC 2018, IETF, 1996.

[4] Postel, J.: _User Datagram Protocol_. RFC 768, IETF, 1980.

[5] Eddy, W.: _Transmission Control Protocol (TCP)_. RFC 9293, IETF, 2022.
