# Build libgkapl.so from the pinned gk sources and run the Python embed.
#
#   make                  # build libgkapl.so next to this file
#   make test             # build and run call.py
#   make clean
#
# gk's makefile produces an executable, not a shared library. This target
# compiles those same sources, plus embed.c, into libgkapl.so (gitignored).
# gkapl_init inside the library loads load.k.
# call.py is do/dor, script, getr, and numpy get/set.
#
# Source of gk: the pinned sources cached by scripts/bootstrap-gk.sh.

ROOT    := ../..
CC      ?= cc
CFLAGS  ?= -O2 -fPIC -DBUDDY

UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Linux)
  LIBS := -lm -ldl
else
  LIBS := -lm
endif

GK_SRC_FILES := \
  src/p.c src/lex.c src/timer.c src/k.c src/main.c src/repl.c src/dict.c \
  src/scope.c src/fn.c src/b.c src/v.c src/av.c src/ms.c src/h.c src/fe.c \
  src/lzw.c src/md5.c src/sha1.c src/sha2.c src/aes256.c src/io.c \
  src/irecur.c src/la.c src/nt.c src/ipc.c src/tmr.c src/watch.c src/ffi.c \
  src/json.c \
  src/k.core/k.c src/k.core/v.c src/k.core/av.c src/k.core/fuse.c \
  src/k.core/sort.c src/k.core/rand.c src/k.core/sym.c src/k.core/x.c

.PHONY: all test clean

all: libgkapl.so

libgkapl.so: embed.c
	@if [ -f libgkapl.so ] && [ libgkapl.so -nt embed.c ]; then exit 0; fi; \
	src=$$("$(ROOT)/scripts/bootstrap-gk.sh" --sources) || exit 1; \
	echo "gkapl: compiling libgkapl.so from $$src"; \
	files=""; \
	for f in $(GK_SRC_FILES); do files="$$files $$src/$$f"; done; \
	$(CC) -shared $(CFLAGS) -I"$$src" -I"$$src/src" $$files embed.c -o libgkapl.so $(LIBS)

test: libgkapl.so
	python3 call.py

clean:
	rm -f libgkapl.so libgkapl.dylib libgk.so libgk.dylib
