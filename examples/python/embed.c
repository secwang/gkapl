/* libgkapl.so: gk's sources plus this file.
 *
 * gk ships an executable. This file is linked with those sources so Python
 * can dlopen one library. gkapl_init loads load.k itself: GKAPL_HOME/load.k
 * when that variable is set, otherwise the load.k two directories above
 * this library (examples/python/libgkapl.so -> <repo>/load.k). The path is
 * realpath'd, so .z.filepath has no "..". No PATH and no GKPATH. load.k
 * pulls in the files under std/ and stops there.
 *
 * gkapl_eval runs one APL string through .k.gkapl.runstr and returns the
 * display text. gkapl_status is 0 for a value, 1 when that text is an APL
 * error, and -1 when the returned pointer is NULL.
 *
 * gkapl_get / gkapl_set move one rectangular array. Types are 8 i64, 2 f64,
 * 9 f32, 3 char. Rank 0 is an atom. A matrix is a nested list of rows, in
 * row-major order. i32 values are widened to i64 on the way out.
 */
#include "k.h"
#include "p.h"
#include "repl.h"
#include "scope.h"
#include "fn.h"
#include "ipc.h"
#include "tmr.h"
#include "ms.h"

#include <dlfcn.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int gkapl_init(void);

static int booted;
static int loaded;
static int last_status;
static char errbuf[512];

static void seterr(const char *s) {
  snprintf(errbuf, sizeof errbuf, "%s", s ? s : "error");
}

static void seterr_k(K e) {
  if (e < EMAX) {
    seterr(E[e]);
    return;
  }
  if (0x84 == s(e)) {
    seterr(sk(e));
    _k(e);
    return;
  }
  mreset();
  const char *t = kprint_(e, "", "", "");
  seterr(t ? t : "error");
  _k(e);
}

static int is_one(K x) {
  if (E(x) || s(x)) return 0;
  if (T(x) == 1) return ik(x) == 1;
  if (T(x) == 8) return jk(x) == 1;
  return 0;
}

/* Evaluate one K expression. pgparse takes the buffer. */
static K evals(const char *src) {
  int oc = opencode;
  char buf[256];
  size_t n = strlen(src);
  char *q;
  K tree, r;
  opencode = 1;
  if (n + 2 < sizeof buf) {
    memcpy(buf, src, n);
    buf[n] = '\n';
    buf[n + 1] = 0;
    q = xstrdup(buf);
  } else {
    q = xstrdup(src);
  }
  tree = pgparse(q, 0, 0);
  if (E(tree)) { opencode = oc; return tree; }
  r = pgreduce(tree, 0);
  prfree(tree);
  opencode = oc;
  return r;
}

/* Absolute load.k. GKAPL_HOME, else two directories above this library. */
static int stdlib_path(char *out, size_t n) {
  const char *home = getenv("GKAPL_HOME");
  char raw[PATH_MAX];
  char resolved[PATH_MAX];
  if (home && home[0]) {
    if (snprintf(raw, sizeof raw, "%s/load.k", home) >= (int)sizeof raw)
      return -1;
  } else {
    Dl_info info;
    char dir[PATH_MAX];
    char *slash;
    if (!dladdr((void *)gkapl_init, &info) || !info.dli_fname) return -1;
    if (snprintf(dir, sizeof dir, "%s", info.dli_fname) >= (int)sizeof dir)
      return -1;
    slash = strrchr(dir, '/');
    if (!slash) return -1;
    *slash = 0;
    if (snprintf(raw, sizeof raw, "%s/../../load.k", dir) >= (int)sizeof raw)
      return -1;
  }
  if (!realpath(raw, resolved)) return -1;
  if (strlen(resolved) + 1 > n) return -1;
  memcpy(out, resolved, strlen(resolved) + 1);
  return 0;
}

static int load_stdlib(const char *path) {
  K e, v;
  if (!booted) { seterr("gkapl_init"); return -1; }
  if (!path || !path[0]) { seterr("empty load path"); return -1; }
  e = load((char *)path, 1);
  if (E(e)) { seterr_k(e); return -1; }
  v = evals(".k.gkapl.gkloaded");
  if (!is_one(v)) {
    if (!E(v)) _k(v);
    else seterr_k(v);
    if (!errbuf[0]) seterr("stdlib did not load");
    return -1;
  }
  _k(v);
  errbuf[0] = 0;
  last_status = 0;
  loaded = 1;
  return 0;
}

int gkapl_init(void) {
  char path[PATH_MAX];
  if (loaded) return 0;
  if (!booted) {
    errbuf[0] = 0;
    kinit();
    scope_init(0, 0);
    fninit();
    pinit();
    if (ipc_init() < 0) { seterr("ipc_init"); return -1; }
    if (ipc_stdin_init() < 0) { seterr("ipc_stdin_init"); return -1; }
    ipc_init_ns();
    tmr_init();
    booted = 1;
    last_status = 0;
  }
  if (stdlib_path(path, sizeof path)) {
    seterr("load.k not found");
    return -1;
  }
  return load_stdlib(path);
}

static char *dup_text(K x) {
  char *p;
  if (!s(x) && T(x) == -3) {
    size_t n = (size_t)n(x);
    p = malloc(n + 1);
    if (!p) return 0;
    if (n) memcpy(p, px(x), n);
    p[n] = 0;
    return p;
  }
  mreset();
  {
    const char *t = kprint_(x, "", "", "");
    p = strdup(t ? t : "");
  }
  return p;
}

char *gkapl_eval(const char *apl) {
  K fn, arg, r, bad;
  char *text;
  size_t n, add;
  last_status = -1;
  if (!loaded) { seterr("gkapl_init"); return 0; }
  if (!apl) apl = "";
  fn = evals(".k.gkapl.runstr");
  if (E(fn)) { seterr_k(fn); return 0; }
  n = strlen(apl);
  add = (n == 0 || apl[n - 1] != '\n');
  arg = tn(3, (i64)n + (i64)add);
  if (n) memcpy(px(arg), apl, n);
  if (add) ((char *)px(arg))[n] = '\n';
  /* fapply takes a 0x81 argument list, one slot per parameter. */
  {
    K args = tn(0, 1);
    ((K *)px(args))[0] = arg;
    arg = st(0x81, args);
  }
  r = fapply(fn, arg, "");
  if (E(r)) { seterr_k(r); return 0; }
  text = dup_text(r);
  _k(r);
  if (!text) { seterr("out of memory"); return 0; }
  bad = evals(".k.gkapl.runbad");
  last_status = is_one(bad) ? 1 : 0;
  if (!E(bad)) _k(bad);
  errbuf[0] = 0;
  return text;
}

#define GRANK 8

static int mangle(const char *nm, char *out, size_t cap) {
  size_t o = 0;
  const char *pre = ".k.gkapl.V";
  const char *hex = "0123456789abcdef";
  if (!nm || !nm[0]) return -1;
  while (*pre) {
    if (o + 1 >= cap) return -1;
    out[o++] = *pre++;
  }
  for (const unsigned char *p = (const unsigned char *)nm; *p; p++) {
    unsigned char b = *p;
    int alnum = (b >= '0' && b <= '9') || (b >= 'A' && b <= 'Z') || (b >= 'a' && b <= 'z');
    if (b == 'q') {
      if (o + 2 >= cap) return -1;
      out[o++] = 'q';
      out[o++] = 'q';
    } else if (alnum) {
      if (o + 1 >= cap) return -1;
      out[o++] = (char)b;
    } else {
      if (o + 3 >= cap) return -1;
      out[o++] = 'q';
      out[o++] = hex[b >> 4];
      out[o++] = hex[b & 15];
    }
  }
  out[o] = 0;
  return 0;
}

static int exptype(int t) {
  if (t == 1 || t == -1 || t == 8 || t == -8) return 8;
  if (t == 2 || t == -2) return 2;
  if (t == 9 || t == -9) return 9;
  if (t == 3 || t == -3) return 3;
  return 0;
}

static int widthof(int type) {
  if (type == 8 || type == 2) return 8;
  if (type == 9) return 4;
  return 1;
}

static int measure(K x, int *type, int *rank, int64_t *shape) {
  int t;
  if (E(x) || s(x)) return -1;
  t = T(x);
  if (t > 0 && t != 0) {
    int et = exptype(t);
    if (!et) return -1;
    *type = et;
    *rank = 0;
    return 0;
  }
  if (t < 0) {
    int et = exptype(t);
    if (!et) return -1;
    *type = et;
    *rank = 1;
    shape[0] = (int64_t)n(x);
    return 0;
  }
  if (t == 0) {
    K *pk = (K *)px(x);
    int64_t rows = (int64_t)n(x);
    int ct, cr, i;
    int64_t csh[GRANK];
    if (rows == 0) {
      *type = 8;
      *rank = 1;
      shape[0] = 0;
      return 0;
    }
    if (measure(pk[0], &ct, &cr, csh)) return -1;
    if (cr + 1 > GRANK) return -1;
    for (i = 1; i < rows; i++) {
      int it, ir, k;
      int64_t ish[GRANK];
      if (measure(pk[i], &it, &ir, ish)) return -1;
      if (it != ct || ir != cr) return -1;
      for (k = 0; k < cr; k++) if (ish[k] != csh[k]) return -1;
    }
    *type = ct;
    *rank = cr + 1;
    shape[0] = rows;
    for (i = 0; i < cr; i++) shape[i + 1] = csh[i];
    return 0;
  }
  return -1;
}

static void put1(int type, int src, K x, char *dst) {
  if (type == 8) {
    i64 v = (src == 1) ? ji(ik(x)) : jk(x);
    memcpy(dst, &v, 8);
  } else if (type == 2) {
    double v = fk(x);
    memcpy(dst, &v, 8);
  } else if (type == 9) {
    float v = ek(x);
    memcpy(dst, &v, 4);
  } else {
    char c = (char)ck(x);
    dst[0] = c;
  }
}

static void copy_out(K x, int type, char **dst) {
  int t = T(x);
  int w = widthof(type);
  if (t > 0 && t != 0) {
    put1(type, t, x, *dst);
    *dst += w;
    return;
  }
  if (t < 0) {
    i64 i, nelt = (i64)n(x);
    if (t == -1) {
      i32 *s = (i32 *)px(x);
      for (i = 0; i < nelt; i++) {
        i64 v = ji(s[i]);
        memcpy(*dst, &v, 8);
        *dst += 8;
      }
      return;
    }
    memcpy(*dst, px(x), (size_t)nelt * (size_t)w);
    *dst += (size_t)nelt * (size_t)w;
    return;
  }
  if (t == 0) {
    K *pk = (K *)px(x);
    i64 i, rows = (i64)n(x);
    for (i = 0; i < rows; i++) copy_out(pk[i], type, dst);
  }
}

static int64_t nelems(int rank, const int64_t *shape) {
  int64_t p = 1;
  int i;
  for (i = 0; i < rank; i++) {
    if (shape[i] < 0) return -1;
    if (shape[i] && p > (INT64_MAX / shape[i])) return -1;
    p *= shape[i];
  }
  return rank ? p : 1;
}

static K build(int type, int rank, const int64_t *shape, const char **src) {
  int w = widthof(type);
  if (rank == 0) {
    K r;
    if (type == 8) {
      i64 v;
      memcpy(&v, *src, 8);
      r = tj(v);
    } else if (type == 2) {
      double v;
      memcpy(&v, *src, 8);
      r = t2(v);
    } else if (type == 9) {
      float v;
      memcpy(&v, *src, 4);
      r = te(v);
    } else {
      r = t(3, (unsigned char)(*src)[0]);
    }
    *src += w;
    return r;
  }
  if (rank == 1) {
    i64 nelt = shape[0];
    /* tn takes the positive type and stores the vector as its negation. */
    K r = tn(type, nelt);
    if (E(r)) return r;
    if (nelt) memcpy(px(r), *src, (size_t)nelt * (size_t)w);
    *src += (size_t)nelt * (size_t)w;
    return r;
  }
  {
    i64 i, rows = shape[0];
    K r = tn(0, rows);
    K *pk;
    if (E(r)) return r;
    pk = (K *)px(r);
    for (i = 0; i < rows; i++) pk[i] = 0;
    for (i = 0; i < rows; i++) {
      K row = build(type, rank - 1, shape + 1, src);
      if (E(row)) {
        _k(r);
        return row;
      }
      pk[i] = row;
    }
    return r;
  }
}

static K named(const char *name) {
  char path[256];
  if (mangle(name, path, sizeof path)) return 0;
  return scope_get(gs, t(4, sp(path)));
}

int gkapl_get(const char *name, int *type, int *rank, int64_t *shape, int cap,
              void **data, int64_t *nelt) {
  K v;
  int ty, rk;
  int64_t sh[GRANK], n;
  int i, w;
  char *buf, *dst;
  if (!loaded) { seterr("gkapl_init"); return -1; }
  if (!name || !type || !rank || !shape || !data || !nelt) {
    seterr("type");
    return -1;
  }
  v = named(name);
  if (!v || E(v)) {
    if (v && E(v)) seterr_k(v);
    else seterr("value");
    return -1;
  }
  if (measure(v, &ty, &rk, sh)) {
    _k(v);
    seterr("type");
    return -1;
  }
  if (rk > cap || rk > GRANK) {
    _k(v);
    seterr("rank");
    return -1;
  }
  n = nelems(rk, sh);
  if (n < 0) {
    _k(v);
    seterr("length");
    return -1;
  }
  w = widthof(ty);
  buf = 0;
  if (n) {
    buf = malloc((size_t)n * (size_t)w);
    if (!buf) {
      _k(v);
      seterr("wsfull");
      return -1;
    }
    dst = buf;
    copy_out(v, ty, &dst);
  }
  _k(v);
  *type = ty;
  *rank = rk;
  for (i = 0; i < rk; i++) shape[i] = sh[i];
  *data = buf;
  *nelt = n;
  errbuf[0] = 0;
  return 0;
}

int gkapl_set(const char *name, int type, int rank, const int64_t *shape,
              const void *data) {
  char path[256];
  int64_t n;
  const char *src;
  K v, r;
  if (!loaded) { seterr("gkapl_init"); return -1; }
  if (!name || (rank > 0 && !shape) || (rank < 0) || rank > GRANK) {
    seterr("rank");
    return -1;
  }
  if (type != 8 && type != 2 && type != 9 && type != 3) {
    seterr("type");
    return -1;
  }
  n = nelems(rank, shape);
  if (n < 0) { seterr("length"); return -1; }
  if (n && !data) { seterr("type"); return -1; }
  if (mangle(name, path, sizeof path)) { seterr("value"); return -1; }
  src = (const char *)data;
  v = build(type, rank, shape, &src);
  if (E(v)) { seterr_k(v); return -1; }
  r = scope_set(gs, t(4, sp(path)), v);
  if (E(r)) { seterr_k(r); return -1; }
  _k(r);
  errbuf[0] = 0;
  return 0;
}

int gkapl_status(void) { return last_status; }

const char *gkapl_err(void) { return errbuf; }

void gkapl_free(void *p) { free(p); }
