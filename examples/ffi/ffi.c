/* ffi.c -- complete gkapl C extension example.
 *
 * Build this shared library with `make` and load it from APL:
 *
 *     add ← 'examples/ffi/ffi.so' ⎕ffi ('c_add' 2)
 *     2 add 3
 *
 * Every exported function follows the gk ABI in gk.h:
 *
 *     GK_FN K name(K arg1, ...);
 *
 * Arguments are borrowed (the caller owns them; do not free them).  Return a
 * freshly built gk value, or gk_err("message") to raise an APL error.
 *
 * gkapl values seen from C:
 *   APL integer literal/vector -> GK_I64 atom / GK_I64V vector
 *   APL float literal/vector   -> GK_F64 atom / GK_F64V vector
 *   APL string                 -> GK_CHARV (char vector, unsigned bytes)
 * gk programs may also pass i32/i32V values, so the helpers below accept both
 * integer widths.
 */
#include "gk.h"
#include <string.h>

/* Read a numeric atom as int64_t. */
static int atom_i64(K x, int64_t *out) {
  switch (gk_t(x)) {
  case GK_I64: *out = gk_j(x); return 1;
  case GK_I32: *out = gk_i(x); return 1;
  default: return 0;
  }
}

/* Read a numeric atom as double. */
static int atom_f64(K x, double *out) {
  switch (gk_t(x)) {
  case GK_F64: *out = gk_f(x); return 1;
  case GK_F32: *out = (double)gk_e(x); return 1;
  case GK_I64: *out = (double)gk_j(x); return 1;
  case GK_I32: *out = (double)gk_i(x); return 1;
  default: return 0;
  }
}

/* Dyadic numeric add: 2 add 3 -> 5, 1.5 add 2.25 -> 3.75. */
GK_FN K c_add(K x, K y) {
  int tx = gk_t(x), ty = gk_t(y);
  if (tx == GK_F64 || tx == GK_F32 || ty == GK_F64 || ty == GK_F32) {
    double a, b;
    if (!atom_f64(x, &a) || !atom_f64(y, &b))
      return gk_err("c_add: numeric arguments required");
    return gk_mkf(a + b);
  }
  int64_t a, b;
  if (!atom_i64(x, &a) || !atom_i64(y, &b))
    return gk_err("c_add: numeric arguments required");
  return gk_mkj(a + b);
}

/* Monadic string transform: uppercase ASCII letters in a char vector. */
GK_FN K c_upper(K s) {
  if (gk_t(s) != GK_CHARV) return gk_err("c_upper: char vector required");
  int64_t n = (int64_t)gk_n(s);
  K r = gk_mkcv(n);
  if (gk_iserr(r)) return r;
  const unsigned char *src = (const unsigned char *)gk_cv(s);
  unsigned char *dst = (unsigned char *)gk_cv(r);
  for (int64_t i = 0; i < n; i++)
    dst[i] = (src[i] >= 'a' && src[i] <= 'z') ? (unsigned char)(src[i] - 32) : src[i];
  return r;
}

/* Sum an integer or float vector. */
GK_FN K c_sum(K v) {
  int64_t n = (int64_t)gk_n(v);
  switch (gk_t(v)) {
  case GK_I64V: {
    const int64_t *p = gk_jv(v);
    int64_t s = 0;
    for (int64_t i = 0; i < n; i++) s += p[i];
    return gk_mkj(s);
  }
  case GK_I32V: {
    const int32_t *p = gk_iv(v);
    int64_t s = 0;
    for (int64_t i = 0; i < n; i++) s += p[i];
    return gk_mkj(s);
  }
  case GK_F64V: {
    const double *p = gk_fv(v);
    double s = 0;
    for (int64_t i = 0; i < n; i++) s += p[i];
    return gk_mkf(s);
  }
  default:
    return gk_err("c_sum: numeric vector required");
  }
}

/* Build an i64 vector 0..n-1. */
GK_FN K c_range(K x) {
  int64_t n;
  if (!atom_i64(x, &n) || n < 0)
    return gk_err("c_range: non-negative integer required");
  K r = gk_mkjv(n);
  if (gk_iserr(r)) return r;
  int64_t *p = gk_jv(r);
  for (int64_t i = 0; i < n; i++) p[i] = i;
  return r;
}

/* Build a new char vector from a C string prefix/suffix plus the argument. */
GK_FN K c_greet(K name) {
  if (gk_t(name) != GK_CHARV) return gk_err("c_greet: char vector required");
  static const char prefix[] = "hello, ";
  static const char suffix[] = "!";
  int64_t n = (int64_t)gk_n(name);
  int64_t pl = (int64_t)(sizeof prefix - 1);
  int64_t sl = (int64_t)(sizeof suffix - 1);
  K r = gk_mkcv(pl + n + sl);
  if (gk_iserr(r)) return r;
  char *dst = gk_cv(r);
  memcpy(dst, prefix, (size_t)pl);
  memcpy(dst + pl, gk_cv(name), (size_t)n);
  memcpy(dst + pl + n, suffix, (size_t)sl);
  return r;
}

/* Valence 0: called as version ⍬; gkapl passes a dummy argument. */
GK_FN K c_version(K ignored) {
  (void)ignored;
  return gk_mkstr("gkapl ffi demo 1.0");
}

/* Demonstrate gk_err propagating to an APL error. */
GK_FN K c_fail(K ignored) {
  (void)ignored;
  return gk_err("intentional error from C");
}
