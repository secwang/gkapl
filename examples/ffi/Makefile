# Build the example gkapl C extension (ffi.so) and run ffi.gkapl.
#
#   make                     # build ffi.so
#   make test                # build and run the APL demo
#   make clean
#
# gk.h is taken from the pinned gk sources fetched and cached by
# scripts/bootstrap-gk.sh.

CC    ?= cc
CFLAGS ?= -O2 -Wall -Wextra
ROOT  := ../..

UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Darwin)
  SHLIB := -shared -fPIC -undefined dynamic_lookup
else
  SHLIB := -shared -fPIC
endif

TARGET := ffi.so

all: $(TARGET)

$(TARGET): ffi.c
	@src=$$("$(ROOT)/scripts/bootstrap-gk.sh" --sources) || exit 1; \
	$(CC) $(CFLAGS) $(SHLIB) -I"$$src" ffi.c -o $@

test: $(TARGET)
	cd $(ROOT) && ./bin/gkapl examples/ffi/ffi.gkapl

clean:
	rm -f $(TARGET)

.PHONY: all test clean
