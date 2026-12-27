# BSD/GNU make compatible installation Makefile for gkapl.
#
# Default install is per-user under ~/.local (no root needed):
#   make install                 # PREFIX=${HOME}/.local
#   make install BUNDLE_GK=0     # use gk from GKAPL_GK/GK/PATH
#   make install PREFIX=/usr/local
#   make install DESTDIR=/tmp/stage PREFIX=/usr/local
#   make gk                      # fetch/build cached pinned gk
#   make dist                    # self-contained per-platform tarball
#   make uninstall

PREFIX ?= ${HOME}/.local
BINDIR ?= ${PREFIX}/bin
LIBEXECDIR ?= ${PREFIX}/libexec/gkapl
DESTDIR ?=
INSTALL ?= install
BUNDLE_GK ?= 1
GK_BIN ?= ../gk/gk
GK_VERSION ?=
GK_SHA256 ?=
GK_TARBALL ?=
GK_URL ?=
GK_CACHE ?=
DISTDIR ?= dist

.PHONY: all help gk install uninstall dist test check examples

all: help

help:
	@echo "Usage: make install [PREFIX=...] [DESTDIR=...] [BUNDLE_GK=0]"
	@echo "Default PREFIX=${HOME}/.local (command: ${HOME}/.local/bin/gkapl)"
	@echo "Targets: gk, install, dist, uninstall, test, examples"

gk:
	@GK_VERSION="${GK_VERSION}" GK_SHA256="${GK_SHA256}" \
		GK_TARBALL="${GK_TARBALL}" GK_URL="${GK_URL}" GK_CACHE="${GK_CACHE}" \
		./scripts/bootstrap-gk.sh

install:
	@if [ -z "${PREFIX}" ]; then echo "gkapl: PREFIX is empty" >&2; exit 1; fi
	mkdir -p "${DESTDIR}${BINDIR}" "${DESTDIR}${LIBEXECDIR}/std"
	@for d in lib/*; do \
		if [ ! -d "$$d" ]; then continue; fi; \
		mkdir -p "${DESTDIR}${LIBEXECDIR}/$$d"; \
		${INSTALL} -m 0644 "$$d"/* "${DESTDIR}${LIBEXECDIR}/$$d/"; \
	done
	${INSTALL} -m 0755 bin/gkapl "${DESTDIR}${BINDIR}/gkapl"
	${INSTALL} -m 0644 gkapl.k load.k VERSION GK_VERSION GK_SHA256 "${DESTDIR}${LIBEXECDIR}/"
	${INSTALL} -m 0644 std/*.k "${DESTDIR}${LIBEXECDIR}/std/"
	mkdir -p "${DESTDIR}${LIBEXECDIR}/contrib/skills/gkapl" "${DESTDIR}${LIBEXECDIR}/contrib/skills/gk"
	${INSTALL} -m 0644 contrib/skills/gkapl/SKILL.md "${DESTDIR}${LIBEXECDIR}/contrib/skills/gkapl/"
	${INSTALL} -m 0644 contrib/skills/gk/SKILL.md "${DESTDIR}${LIBEXECDIR}/contrib/skills/gk/"
	@if [ "${BUNDLE_GK}" != "0" ]; then \
		if [ -x "${GK_BIN}" ]; then \
			gksrc="${GK_BIN}"; \
		else \
			gksrc=$$(GK_VERSION="${GK_VERSION}" GK_SHA256="${GK_SHA256}" \
				GK_TARBALL="${GK_TARBALL}" GK_URL="${GK_URL}" GK_CACHE="${GK_CACHE}" \
				./scripts/bootstrap-gk.sh) || exit 1; \
		fi; \
		${INSTALL} -m 0755 "$$gksrc" "${DESTDIR}${LIBEXECDIR}/gk"; \
		echo "installed gk -> ${DESTDIR}${LIBEXECDIR}/gk (from $$gksrc)"; \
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

dist:
	@GK_VERSION="${GK_VERSION}" GK_SHA256="${GK_SHA256}" \
		GK_TARBALL="${GK_TARBALL}" GK_URL="${GK_URL}" GK_CACHE="${GK_CACHE}" \
		BUNDLE_GK="${BUNDLE_GK}" GK_BIN="${GK_BIN}" \
		./scripts/make-dist.sh "${DISTDIR}"

test:
	./t/run_tests
	./t/run_lib_tests

check: test

examples:
	./examples/k/exampletests
