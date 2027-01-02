# BSD/GNU make compatible installation Makefile for gkapl.
#
# Default install is per-user under ~/.local (no root needed):
#   make gk                      # fetch/build pinned gk as bin/gk
#   make install                 # PREFIX=${HOME}/.local
#   make install PREFIX=/usr/local
#   make install DESTDIR=/tmp/stage PREFIX=/usr/local
#   make dist                    # self-contained per-platform tarball
#   make uninstall

PREFIX ?= ${HOME}/.local
BINDIR ?= ${PREFIX}/bin
LIBEXECDIR ?= ${PREFIX}/libexec/gkapl
DESTDIR ?=
INSTALL ?= install
GK_TARBALL ?=
GK_URL ?=
GK_CACHE ?=
DISTDIR ?= dist
COMMIT ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo unknown)

.PHONY: all help gk install uninstall dist test check examples

all: help

help:
	@echo "Usage: make install [PREFIX=...] [DESTDIR=...]"
	@echo "Default PREFIX=${HOME}/.local (command: ${HOME}/.local/bin/gkapl)"
	@echo "Targets: gk, install, dist, uninstall, test, examples"

gk:
	@bin=$$(GK_TARBALL="${GK_TARBALL}" GK_URL="${GK_URL}" GK_CACHE="${GK_CACHE}" \
		./scripts/bootstrap-gk.sh) || exit 1; \
	mkdir -p bin; \
	cp "$$bin" bin/gk && chmod 0755 bin/gk; \
	echo "gk -> bin/gk (from $$bin)"

install:
	@if [ -z "${PREFIX}" ]; then echo "gkapl: PREFIX is empty" >&2; exit 1; fi
	mkdir -p "${DESTDIR}${BINDIR}" "${DESTDIR}${LIBEXECDIR}/std" "${DESTDIR}${LIBEXECDIR}/bin"
	@for d in lib/*; do \
		if [ ! -d "$$d" ]; then continue; fi; \
		mkdir -p "${DESTDIR}${LIBEXECDIR}/$$d"; \
		${INSTALL} -m 0644 "$$d"/* "${DESTDIR}${LIBEXECDIR}/$$d/"; \
	done
	${INSTALL} -m 0755 bin/gkapl "${DESTDIR}${BINDIR}/gkapl"
	${INSTALL} -m 0644 gkapl.k load.k GK_VERSION GK_SHA256 "${DESTDIR}${LIBEXECDIR}/"
	@printf '%s\n' "${COMMIT}" > "${DESTDIR}${LIBEXECDIR}/COMMIT" && chmod 0644 "${DESTDIR}${LIBEXECDIR}/COMMIT"
	${INSTALL} -m 0644 std/*.k "${DESTDIR}${LIBEXECDIR}/std/"
	mkdir -p "${DESTDIR}${LIBEXECDIR}/contrib/skills/gkapl" "${DESTDIR}${LIBEXECDIR}/contrib/skills/gk"
	${INSTALL} -m 0644 contrib/skills/gkapl/SKILL.md "${DESTDIR}${LIBEXECDIR}/contrib/skills/gkapl/"
	${INSTALL} -m 0644 contrib/skills/gk/SKILL.md "${DESTDIR}${LIBEXECDIR}/contrib/skills/gk/"
	@gksrc=$$(GK_TARBALL="${GK_TARBALL}" GK_URL="${GK_URL}" GK_CACHE="${GK_CACHE}" \
		./scripts/bootstrap-gk.sh) || exit 1; \
	${INSTALL} -m 0755 "$$gksrc" "${DESTDIR}${LIBEXECDIR}/bin/gk"; \
	echo "installed gk -> ${DESTDIR}${LIBEXECDIR}/bin/gk (from $$gksrc)"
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
	@GK_TARBALL="${GK_TARBALL}" GK_URL="${GK_URL}" GK_CACHE="${GK_CACHE}" \
		./scripts/make-dist.sh "${DISTDIR}"

test:
	./t/run_tests
	./t/run_lib_tests

check: test

examples:
	./examples/k/exampletests
