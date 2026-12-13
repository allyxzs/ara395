# ARA 395 — Mecânica celeste em Dylan

![logo](assets/logo.svg)

**O céu, em engrenagens**

![demo](assets/demo.gif)

Um relógio astronômico de torre, anel a anel: a terceira lei de
Kepler nos oito planetas, a equação de Kepler resolvida por Newton,
a vis-viva, a transferência de Hohmann, os pontos de Lagrange
Sol–Terra e o problema de n-corpos com leapfrog simplético —
incluindo a figura-8 de três massas iguais. Todo o núcleo
matemático é escrito em **Dylan** (Open Dylan), a linguagem de
objetos descendente do Lisp e do Smalltalk: genéricos, módulos e
múltiplos valores de retorno girando as engrenagens do relógio.

![print](assets/print.png)

![gráfico](assets/grafico.svg)

## Perguntas e respostas

| Pergunta | Resposta |
|---|---|
| Período da Terra pela terceira lei de Kepler (a = 1 UA)? | **365,257 dias** |
| E o de Marte (a = 1,524 UA)? | **687,188 dias** (1,881 anos) |
| Janela de lançamento Terra–Marte (período sinódico)? | a cada **779,7 dias** |
| Equação de Kepler com e = 0,5 e M = 1: anomalia excêntrica E? | **1,498701 rad** (verdadeira: 116,4°) |
| Velocidade em órbita baixa, r = 6778 km (400 km de altitude)? | **7,669 km/s**, período 1,54 h |
| E na GEO, r = 42164 km? | **3,075 km/s**, período **23,93 h** (dia sideral) |
| Velocidade de escape a partir da LEO? | **10,845 km/s** = √2 × circular |
| Hohmann LEO → GEO: Δv total e tempo de viagem? | **3,854 km/s** (2,398 + 1,457) em **5,29 h** |
| Hohmann Terra → Marte? | Δv total **5,596 km/s**, viagem de **258,9 dias** |
| Onde fica L1 do sistema Sol–Terra? | a **1.491.552 km** da Terra, rumo ao Sol |
| E L2 (a casa do JWST)? | a **1.501.533 km** da Terra, lado oposto |
| L4/L5 são estáveis? | sim: μ = 0,000003 < 0,038521 (critério de Routh) |
| Raio de Hill e esfera de influência da Terra? | **1.496.559 km** e **924.647 km** |
| Leapfrog em 20.000 passos: desvio máximo de energia? | **< 10⁻⁹** (Euler explícito espirala: r final 1,599) |
| Figura-8 após um período T ≈ 6,326: distância ao início? | **0,000054** — a coreografia se repete |

## Como rodar

Requer o Open Dylan 2026.2 (release oficial em
<https://opendylan.org/download/index.html>; binários Unix no
GitHub). Descompacte o tarball em `~/dylan-ara395` (ou aponte
`$OPEN_DYLAN_HOME` / `$DYLAN_COMPILER`). O lançador procura, nesta
ordem: `$DYLAN_COMPILER`, `$OPEN_DYLAN_HOME/bin/dylan-compiler`,
`~/dylan-ara395/bin/dylan-compiler`, `./opendylan/bin/dylan-compiler`
e `dylan-compiler` no PATH. Na primeira chamada ele compila o núcleo
Dylan para `build/` (pasta ignorada pelo Git) e reutiliza o binário
enquanto o fonte não mudar.

```sh
chmod +x bin/ara395
./bin/ara395 --version
./bin/ara395 demo
./bin/ara395 kepler 1.524
make test
make serve   # http://127.0.0.1:3950
```

Saída real de `./bin/ara395 hohmann`:

```text
Anel IV — Transferência de Hohmann (dois impulsos)
  LEO -> GEO: elipse de transferência a=24471 km
    dv1=2.398 km/s, dv2=1.457 km/s, total=3.854 km/s, viagem=5.29 h
  Terra -> Marte: a=1.262 UA, dv1=2.946, dv2=2.650, total=5.596 km/s
    viagem=258.9 dias (janela a cada 779.7 dias)
```

Saída real de `./bin/ara395 lagrange`:

```text
Anel V — Pontos de Lagrange Sol-Terra (referencial girante)
  L1 x=0.990027: 1491552 km da Terra, rumo ao Sol (SOHO mora lá)
  L2 x=1.010034: 1501533 km da Terra, lado oposto (JWST mora lá)
  L3 x=-1.000001: atrás do Sol, a 2.000 UA da Terra
  L4/L5: (0.500, +/-0.866) triângulos equiláteros; estáveis pois mu=0.000003 < 0.038521 (Routh)
  Raio de Hill=1496559 km; esfera de influência=924647 km
```

## Comandos

| Comando | O que faz |
|---|---|
| `--version` | `ARA 395 1.0.0` |
| `demo` | demonstração determinística completa (49 linhas) |
| `planetas` | terceira lei de Kepler nos oito planetas |
| `kepler [a]` | equação de Kepler; com `a` em UA, o período |
| `visviva` | velocidades orbitais (LEO, GEO, Lua, 1 UA) |
| `hohmann` | transferências LEO–GEO e Terra–Marte |
| `lagrange` | pontos de Lagrange Sol–Terra, Hill, esfera de influência |
| `ncorpos` | leapfrog × Euler e figura-8 de três corpos |
| `grafico` | SVG da transferência de Hohmann (stdout) |
| `pagina` | página HTML do relógio astronômico (stdout) |
| `api <rota> [a]` | JSON: `resumo`, `kepler`, `hohmann`, `lagrange`, `ncorpos`, `orbitas` |
| `testes` | 75 verificações internas em Dylan |
| `ajuda` | ajuda |

## Web e API

`make serve` sobe um despachante Python mínimo em **127.0.0.1:3950**
(o núcleo é todo Dylan; o despachante só repassa rotas, porque o
Open Dylan de linha de comando não expõe um servidor HTTP simples
sem bibliotecas externas). A página é o relógio da torre: anéis
dourados sobre azul-noite chapado, sem gradiente nem brilho.

- `GET /` — página do relógio astronômico
- `GET /api/resumo`, `/api/hohmann`, `/api/lagrange`,
  `/api/ncorpos`, `/api/orbitas` — JSON
- `GET /api/kepler?a=1.524` — JSON com período (`a` de 0,1 a 50 UA;
  fora disso, 400)
- rota desconhecida: 404; método diferente de GET: 405

Exemplo real de `GET /api/hohmann`:

```json
{"leo_geo":{"dv1_km_s":2.397509,"dv2_km_s":1.456501,"dv_total_km_s":3.854009,"tempo_h":5.291223,"a_km":24471.0},"terra_marte":{"dv_total_km_s":5.596037,"tempo_dias":258.915}}
```

## A matemática, anel a anel

**Anel I — terceira lei de Kepler.** T = 2π√(a³/μ), com
μ☉ = 1,32712440018×10¹¹ km³/s² e 1 UA = 149.597.870,7 km. A Terra
dá 365,257 dias; Netuno, 60.228 dias. O período sinódico
Terra–Marte, 1/|1/T⊕ − 1/T♂| = 779,7 dias, é o ritmo das janelas
de lançamento.

**Anel II — equação de Kepler.** M = E − e·sin E não tem solução
fechada; Newton a partir de E = M converge em poucas iterações
mesmo com e = 0,9. Da anomalia excêntrica sai a verdadeira por
tan(ν/2) = √((1+e)/(1−e))·tan(E/2). A Terra, com e = 0,0167, corre
a 30,3 km/s no periélio e 29,3 km/s no afélio.

**Anel III — vis-viva.** v = √(μ(2/r − 1/a)) resume a conservação
de energia: circular é o caso r = a, escape é √2 vezes a circular.
Na GEO (r = 42.164 km) o período é o dia sideral, 23,93 h — o
satélite fica sobre o mesmo meridiano.

**Anel IV — Hohmann.** A elipse tangente às duas órbitas circulares
(a = (r₁+r₂)/2) é a transferência de dois impulsos mais econômica
no plano. LEO → GEO custa 3,854 km/s e 5,29 h de viagem;
Terra → Marte, 5,596 km/s e 258,9 dias.

**Anel V — Lagrange.** No referencial girante do problema restrito
circular de três corpos, os cinco equilíbrios saem da equação
colinear resolvida por Newton: L1 e L2 a cerca de 1,5 milhão de km
da Terra (SOHO e JWST), L3 atrás do Sol, L4/L5 nos vértices dos
triângulos equiláteros — estáveis porque μ ≪ 0,038521 (Routh).

**Anel VI — n-corpos.** O leapfrog (kick-drift-kick) é simplético:
o erro de energia oscila sem crescer (desvio < 10⁻⁹ em 20.000
passos), enquanto Euler explícito ganha energia e espirala para
fora. Na figura-8 de Chenciner–Montgomery, três massas iguais
perseguem-se na mesma curva; após T ≈ 6,326 o sistema volta a
0,000054 do ponto de partida, com a energia conservada a 10⁻⁹.

## Testes

```sh
make test
```

75 verificações internas em Dylan (períodos planetários, resíduo da
equação de Kepler, vis-viva, Δv de Hohmann, equilíbrios de
Lagrange, conservação de energia do leapfrog e da figura-8 —
âncoras conferidas independentemente em Python) e testes de
integração em shell, incluindo o `grafico.svg` byte-idêntico ao
gerado pelo núcleo.

## Estrutura

```text
bin/ara395            lançador (localiza o Open Dylan e compila)
src/library.dylan     biblioteca e módulo
src/ara395.dylan      núcleo completo em Dylan
src/ara395.lid        descrição do projeto (LID)
src/web.py            despachante web mínimo (127.0.0.1:3950)
tests/testes.sh       integração
tools/make_gifs.py    gera demo.gif e print.png da demo real
assets/               logo.svg, grafico.svg, demo.gif, print.png
```

## Ressalvas honestas

- Dois corpos ideais: sem perturbações (J2, arrasto, terceiro
  corpo), sem manobras de mudança de plano — Hohmann aqui é
  coplanar e impulsivo; na prática, LEO → GEO ainda paga a mudança
  de inclinação.
- O período da Lua usa só μ da Terra (27,5 dias contra 27,32 reais;
  falta a massa da Lua no μ combinado).
- Lagrange é o problema restrito **circular**: a excentricidade da
  órbita terrestre faz L1/L2 "respirarem", e as missões reais voam
  órbitas halo em torno dos pontos, não nos pontos.
- A figura-8 é uma coreografia exata de massas iguais pontuais;
  qualquer perturbação a desfaz no longo prazo — é um objeto
  matemático, não um sistema astronômico observado.
- A primeira chamada compila o núcleo com o `dylan-compiler`
  (alguns segundos); depois o binário em `build/` é reutilizado.
  Apagar `build/` força a recompilação.

## Licença

MIT © 2026 allyxzs. Veja [LICENSE](LICENSE).
