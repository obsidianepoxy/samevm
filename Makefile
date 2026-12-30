CC ?= cc
CFLAGS ?= -std=c99 -O2 -Wall -Wextra
TSC ?= npx tsc

all: bin/vm build/vm.js

bin/vm: vm.c
	@mkdir -p bin
	$(CC) $(CFLAGS) -o bin/vm vm.c

build/vm.js: vm.ts
	@mkdir -p build
	$(TSC) vm.ts --target es2020 --module commonjs --outDir build --skipLibCheck

test: all
	./run.sh

clean:
	rm -rf bin build

.PHONY: all test clean
