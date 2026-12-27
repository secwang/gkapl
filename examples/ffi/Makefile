# Build the example gkapl C extension (ffi.so) and run ffi.gkapl.
#
#   make                     # build ffi.so
#   make test                # build and run the APL demo
#   make clean
#
# gk.h is taken from the sibling gk checkout (../../../gk/gk.h).
# Override the location with:
#   make GKDIR=/path/to/gk          # directory containing gk.h
#   make GKH=/path/to/gk.h          # explicit header path

GKDIR ?= ../../../gk
GKH   ?= $(GKDIR)/gk.h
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

$(TARGET): ffi.c $(GKH)
	$(CC) $(CFLAGS) $(SHLIB) -I$(GKDIR) ffi.c -o $@

$(GKH):
	@echo "gk.h not found at $(GKH); pass GKDIR=/path/to/gk or GKH=/path/to/gk.h" >&2
	@exit 1

test: $(TARGET)
	cd $(ROOT) && ./bin/gkapl examples/ffi/ffi.gkapl

clean:
	rm -f $(TARGET)

.PHONY: all test clean
