#!/bin/sh
# Testes de integração do ARA 395.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
falhas=0
total=0
conferir() {
    total=$((total + 1))
    if [ "$1" = "$2" ]; then
        :
    else
        falhas=$((falhas + 1))
        echo "FALHOU: $3 (esperado [$2], obtido [$1])"
    fi
}
contem() {
    total=$((total + 1))
    case "$1" in
        *"$2"*) : ;;
        *) falhas=$((falhas + 1)); echo "FALHOU: $3 não contém [$2]" ;;
    esac
}

conferir "$(./bin/ara395 --version)" "ARA 395 1.0.0" "versão"
demo=$(./bin/ara395 demo)
contem "$demo" "Terra: T=365.257 dias" "demo período Terra"
contem "$demo" "sinódico Terra-Marte=779.7 dias" "demo sinódico"
contem "$demo" "e=0.5, M=1: E=1.498701 rad" "demo Kepler"
contem "$demo" "LEO r=6778 km (400 km de altitude): v=7.669 km/s" "demo LEO"
contem "$demo" "GEO r=42164 km: v=3.075 km/s, T=23.93 h" "demo GEO"
contem "$demo" "dv1=2.398 km/s, dv2=1.457 km/s, total=3.854 km/s" "demo Hohmann"
contem "$demo" "viagem=258.9 dias" "demo Terra-Marte"
contem "$demo" "L1 x=0.990027" "demo L1"
contem "$demo" "L2 x=1.010034" "demo L2"
contem "$demo" "desvio max=0.000000" "demo leapfrog"
contem "$demo" "Figura-8 (3 massas iguais, T~6.326): E0=-1.287142" "demo figura-8"
contem "$(./bin/ara395 planetas)" "Netuno: a=30.070 UA  T=60228.0 dias" "planetas"
contem "$(./bin/ara395 kepler 1.524)" "T=687.188 dias" "kepler Marte"
contem "$(./bin/ara395 visviva)" "escape=10.845 km/s" "visviva escape"
contem "$(./bin/ara395 hohmann)" "elipse de transferência a=24471 km" "hohmann"
contem "$(./bin/ara395 lagrange)" "Raio de Hill=1496559 km" "lagrange Hill"
contem "$(./bin/ara395 ncorpos)" "Euler explícito" "ncorpos Euler"
contem "$(./bin/ara395 api resumo)" '"linguagem":"Dylan"' "api resumo"
contem "$(./bin/ara395 api kepler 1.524)" '"periodo_dias":687.188' "api kepler"
contem "$(./bin/ara395 api hohmann)" '"dv_total_km_s":3.854009' "api hohmann"
contem "$(./bin/ara395 api lagrange)" '"l1_x":0.990027' "api lagrange"
contem "$(./bin/ara395 api orbitas)" '"a_ua":30.070' "api orbitas"
contem "$(./bin/ara395 pagina)" "RELÓGIO ASTRONÔMICO" "página"
contem "$(./bin/ara395 ajuda)" "grafico" "ajuda"

# grafico.svg gerado pelo núcleo deve ser byte-idêntico ao versionado
./bin/ara395 grafico > build/grafico-teste.svg
total=$((total + 1))
if ! cmp -s build/grafico-teste.svg assets/grafico.svg; then
    falhas=$((falhas + 1)); echo "FALHOU: grafico.svg difere do gerado"
fi

# testes internos em Dylan (75 verificações)
./bin/ara395 testes > build/testes-teste.txt
contem "$(cat build/testes-teste.txt)" "75/75" "testes Dylan"

echo "Integração: $((total - falhas))/$total passaram"
[ "$falhas" -eq 0 ]
