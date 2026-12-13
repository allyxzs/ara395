# Makefile do ARA 395 - Mecanica celeste em Dylan.

.PHONY: build test demo grafico serve clean

build:
	./bin/ara395 --version

test:
	sh tests/testes.sh

demo:
	./bin/ara395 demo

grafico:
	./bin/ara395 grafico > assets/grafico.svg

serve: build
	python3 src/web.py 3950

clean:
	rm -rf build _build src/_build
