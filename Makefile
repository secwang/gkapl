# BSD/GNU make compatible installation Makefile for gkapl.
#
# Default install is per-user under ~/.local (no root needed):
#   make install                 # PREFIX=${HOME}/.local
#   make install PREFIX=/usr/local
#   make install DESTDIR=/tmp/stage PREFIX=/usr/local
#   make uninstall

PREFIX ?= ${HOME}/.local
BINDIR ?= ${PREFIX}/bin
LIBEXECDIR ?= ${PREFIX}/libexec/gkapl
DESTDIR ?=
INSTALL ?= install
BUNDLE_GK ?= 1
GK_BIN ?= ../gk/gk

.PHONY: all help install uninstall test check examples

all: help

help:
	@echo "Usage: make install [PREFIX=...] [DESTDIR=...] [BUNDLE_GK=0]"
	@echo "Default PREFIX=${HOME}/.local (command: ${HOME}/.local/bin/gkapl)"
	@echo "Targets: install, uninstall, test, examples"

install:
	@if [ -z "${PREFIX}" ]; then echo "gkapl: PREFIX is empty" >&2; exit 1; fi
	mkdir -p "${DESTDIR}${BINDIR}" "${DESTDIR}${LIBEXECDIR}/std"
	@for d in lib/*; do \
		if [ ! -d "$$d" ]; then continue; fi; \
		mkdir -p "${DESTDIR}${LIBEXECDIR}/$$d"; \
		${INSTALL} -m 0644 "$$d"/* "${DESTDIR}${LIBEXECDIR}/$$d/"; \
	done
	${INSTALL} -m 0755 bin/gkapl "${DESTDIR}${BINDIR}/gkapl"
	${INSTALL} -m 0644 gkapl.k load.k VERSION "${DESTDIR}${LIBEXECDIR}/"
	${INSTALL} -m 0644 std/*.k "${DESTDIR}${LIBEXECDIR}/std/"
	@if [ "${BUNDLE_GK}" != "0" ]; then \
		if [ -x "${GK_BIN}" ]; then \
			${INSTALL} -m 0755 "${GK_BIN}" "${DESTDIR}${LIBEXECDIR}/gk"; \
			echo "installed gk -> ${DESTDIR}${LIBEXECDIR}/gk"; \
		else \
			echo "gkapl: gk not bundled (${GK_BIN} not executable); launcher will use GK/GKAPL_GK or PATH" >&2; \
		fi; \
	fi
	@echo "installed gkapl -> ${DESTDIR}${BINDIR}/gkapl"
	@echo "runtime         -> ${DESTDIR}${LIBEXECDIR}"

uninstall:
	@if [ -z "${BINDIR}" ] || [ "${BINDIR}" = "/" ] || [ -z "${LIBEXECDIR}" ] || [ "${LIBEXECDIR}" = "/" ]; then \
		echo "gkapl: refusing unsafe uninstall path" >&2; exit 1; \
	fi
	rm -f "${DESTDIR}${BINDIR}/gkapl"
	rm -rf "${DESTDIR}${LIBEXECDIR}"
	@d=$$(dirname "${DESTDIR}${LIBEXECDIR}"); \
		if [ "$$d" != "${DESTDIR}${LIBEXECDIR}" ] && [ "$$d" != "/" ]; then rmdir "$$d" 2>/dev/null || true; fi
	@rmdir "${DESTDIR}${BINDIR}" 2>/dev/null || true

test:
	./t/run_tests
	./t/run_lib_tests

check: test

examples:
	./examples/k/exampletests
