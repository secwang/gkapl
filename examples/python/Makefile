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
# Source of gk, first hit wins (no PATH search):
#   GKSRC=/path/to/gk     checkout whose src/k.c exists
#   <repo>/../gk          sibling checkout
#   build/gk-src          unpacked pin (downloaded once from the pinned tag)

ROOT    := ../..
HERE    := $(abspath .)
BUILD   := $(HERE)/build
PIN     := $(BUILD)/gk-src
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

# Resolve a gk tree, unpacking the pinned tarball into build/gk-src when
# neither GKSRC nor a sibling checkout is present.
$(PIN)/src/k.c:
	@mkdir -p "$(BUILD)"
	@ver=$$(sed -n '1p' "$(ROOT)/GK_VERSION"); \
	sha=$$(awk -v v="$$ver" '$$1 == v { print $$2; exit }' "$(ROOT)/GK_SHA256"); \
	url="$${GK_URL:-https://github.com/cmh25/gk/archive/$${ver}.tar.gz}"; \
	tgz="$(BUILD)/gk-$${ver}.tar.gz"; \
	if [ -n "$${GK_TARBALL:-}" ]; then tgz="$$GK_TARBALL"; \
	elif [ ! -f "$$tgz" ]; then \
	  echo "gkapl: downloading gk $$ver"; \
	  curl -fsSL -o "$$tgz" "$$url" || exit 1; \
	fi; \
	if [ -n "$$sha" ]; then \
	  if command -v sha256sum >/dev/null 2>&1; then got=$$(sha256sum "$$tgz" | awk '{ print $$1 }'); \
	  elif command -v shasum >/dev/null 2>&1; then got=$$(shasum -a 256 "$$tgz" | awk '{ print $$1 }'); \
	  elif command -v sha256 >/dev/null 2>&1; then got=$$(sha256 -q "$$tgz"); \
	  else echo "gkapl: cannot compute sha256" >&2; exit 1; fi; \
	  if [ "$$got" != "$$sha" ]; then \
	    echo "gkapl: gk sha256 mismatch" >&2; \
	    echo "  expected $$sha" >&2; \
	    echo "  got      $$got" >&2; \
	    exit 1; \
	  fi; \
	fi; \
	rm -rf "$(PIN)"; mkdir -p "$(PIN)"; \
	tar -xzf "$$tgz" -C "$(PIN)" --strip-components=1

libgkapl.so: embed.c
	@if [ -f libgkapl.so ] && [ libgkapl.so -nt embed.c ]; then exit 0; fi; \
	src="$(GKSRC)"; \
	if [ -z "$$src" ] || [ ! -f "$$src/src/k.c" ]; then \
	  if [ -f "$(ROOT)/../gk/src/k.c" ]; then src="$(abspath $(ROOT)/../gk)"; \
	  elif [ -f "$(PIN)/src/k.c" ]; then src="$(PIN)"; \
	  else $(MAKE) "$(PIN)/src/k.c" || exit 1; src="$(PIN)"; fi; \
	fi; \
	if [ ! -f "$$src/src/k.c" ]; then echo "gkapl: gk sources not found" >&2; exit 1; fi; \
	echo "gkapl: compiling libgkapl.so from $$src"; \
	files=""; \
	for f in $(GK_SRC_FILES); do files="$$files $$src/$$f"; done; \
	$(CC) -shared $(CFLAGS) -I"$$src" -I"$$src/src" $$files embed.c -o libgkapl.so $(LIBS)

test: libgkapl.so
	python3 call.py

clean:
	rm -f libgkapl.so libgkapl.dylib libgk.so libgk.dylib
	rm -rf "$(BUILD)"
