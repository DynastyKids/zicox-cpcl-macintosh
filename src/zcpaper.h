/*
 * zcpaper.h - paper settings of the Zicox print queues, shared by zicoxctl ("paper" command),
 * the Thermal Paper settings pane and the installer.
 *
 * Settings live in each queue's own PPD (/etc/cups/ppd/<queue>.ppd), so the print dialog,
 * lp and every app see them:
 *   - the default media tracking: *DefaultzcMediaTracking (Continuous, Gap, MarkLeft, MarkRight)
 *   - the default page size:      *DefaultPageSize (and PageRegion, ImageableArea, PaperDimension)
 *   - the user's own sizes:       PageSize entries whose keyword starts with "Usr", listed first,
 *                                 e.g. Usr40x28mm (fixed length) or UsrRoll40mm (continuous roll)
 * A changed PPD is installed with "lpadmin -p <queue> -P <file>", which members of the lpadmin
 * group (admin users) may run without a password.
 */
#ifndef ZCPAPER_H
#define ZCPAPER_H

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <spawn.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

#define ZC_PPD_DIR    "/etc/cups/ppd"
#define ZC_LPADMIN    "/usr/sbin/lpadmin"
#define ZC_ROLL_LEN   300   /* page length (mm) of roll sizes; must match tools/gen_ppd.py */
#define ZC_MIN_W      20    /* size limits: those of the PPD's custom page size; the widest */
#define ZC_MAX_W      104   /* page is read from each PPD (zc_ppd_max_width), this is the fallback */
#define ZC_MIN_H      10
#define ZC_MAX_H      1000
#define ZC_MAX_SIZES  256
#define ZC_MAX_QUEUES 16

extern char **environ;

typedef struct { char **v; size_t n, cap; } zc_ppd;

typedef struct {
  char key[64];    /* PPD keyword, e.g. 50x25mm, Roll100mm, Usr40x28mm */
  char text[96];   /* English display text from the PPD */
  int w, h;        /* mm, rounded */
  int roll;        /* width-only roll (blank tail trimmed) */
  int user;        /* added by the user (keyword starts with "Usr") */
} zc_size;

/* Media tracking choices: PPD name, zicoxctl name. */
static const char *const zc_media_names[4][2] = {
  { "Continuous", "cont" }, { "Gap", "gap" }, { "MarkLeft", "mark-left" }, { "MarkRight", "mark-right" },
};

/* ---------------------------------------------------------------- PPD lines */

static inline void zc_ppd_free(zc_ppd *p)
{
  for (size_t i = 0; i < p->n; i++) free(p->v[i]);
  free(p->v);
  p->v = NULL; p->n = p->cap = 0;
}

static inline void zc_ppd_insert(zc_ppd *p, size_t at, const char *line)
{
  if (p->n == p->cap) {
    p->cap = p->cap ? p->cap * 2 : 512;
    p->v = realloc(p->v, p->cap * sizeof(char *));
    if (!p->v) { perror("zcpaper"); exit(1); }
  }
  memmove(p->v + at + 1, p->v + at, (p->n - at) * sizeof(char *));
  p->v[at] = strdup(line);
  p->n++;
}

static inline void zc_ppd_remove(zc_ppd *p, size_t at)
{
  free(p->v[at]);
  memmove(p->v + at, p->v + at + 1, (p->n - at - 1) * sizeof(char *));
  p->n--;
}

static inline int zc_ppd_load(zc_ppd *p, const char *path)
{
  memset(p, 0, sizeof(*p));
  FILE *f = fopen(path, "r");
  if (!f) return -1;
  char *line = NULL;
  size_t cap = 0;
  ssize_t len;
  while ((len = getline(&line, &cap, f)) >= 0) {
    while (len > 0 && (line[len - 1] == '\n' || line[len - 1] == '\r')) line[--len] = 0;
    zc_ppd_insert(p, p->n, line);
  }
  free(line);
  fclose(f);
  return 0;
}

static inline int zc_ppd_write(const zc_ppd *p, const char *path)
{
  FILE *f = fopen(path, "w");
  if (!f) return -1;
  for (size_t i = 0; i < p->n; i++) fprintf(f, "%s\n", p->v[i]);
  return fclose(f);
}

static inline int zc_starts(const char *s, const char *prefix)
{
  return strncmp(s, prefix, strlen(prefix)) == 0;
}

/* Index of the first line starting with prefix, or -1. */
static inline long zc_ppd_find(const zc_ppd *p, const char *prefix)
{
  for (size_t i = 0; i < p->n; i++) if (zc_starts(p->v[i], prefix)) return (long)i;
  return -1;
}

/* Is this a Zicox PPD? */
static inline int zc_ppd_is_zicox(const zc_ppd *p)
{
  return zc_ppd_find(p, "*Manufacturer: \"Zicox\"") >= 0;
}

/* Value of *Default<opt>: into out; 0 if found. */
static inline int zc_ppd_get_default(const zc_ppd *p, const char *opt, char *out, size_t len)
{
  char prefix[96];
  snprintf(prefix, sizeof(prefix), "*Default%s:", opt);
  long i = zc_ppd_find(p, prefix);
  if (i < 0) return -1;
  const char *v = p->v[i] + strlen(prefix);
  while (*v == ' ' || *v == '\t') v++;
  snprintf(out, len, "%s", v);
  char *e = out + strlen(out);
  while (e > out && (e[-1] == ' ' || e[-1] == '\t')) *--e = 0;
  return 0;
}

/* Does option opt have a choice named choice ("*opt choice/..." or "*opt choice:")? */
static inline int zc_ppd_has_choice(const zc_ppd *p, const char *opt, const char *choice)
{
  char a[160], b[160];
  snprintf(a, sizeof(a), "*%s %s/", opt, choice);
  snprintf(b, sizeof(b), "*%s %s:", opt, choice);
  return zc_ppd_find(p, a) >= 0 || zc_ppd_find(p, b) >= 0;
}

/* Set *Default<opt>: to val; fails if the PPD has no such default line or choice. */
static inline int zc_ppd_set_default(zc_ppd *p, const char *opt, const char *val)
{
  char prefix[96], line[256];
  snprintf(prefix, sizeof(prefix), "*Default%s:", opt);
  long i = zc_ppd_find(p, prefix);
  if (i < 0 || !zc_ppd_has_choice(p, opt, val)) return -1;
  snprintf(line, sizeof(line), "%s %s", prefix, val);
  free(p->v[i]);
  p->v[i] = strdup(line);
  return 0;
}

/* ------------------------------------------------------------------ sizes */

static inline int zc_pt_to_mm(double pt) { return (int)lround(pt * 25.4 / 72.0); }

static inline void zc_fmt_pt(int mm, char *out, size_t len)
{
  snprintf(out, len, "%.2f", mm * 72.0 / 25.4);
  char *e = out + strlen(out);
  while (e > out && e[-1] == '0') *--e = 0;
  if (e > out && e[-1] == '.') *--e = 0;
}

/* All PageSize choices in PPD order; returns the count. */
static inline int zc_ppd_sizes(const zc_ppd *p, zc_size *out, int max)
{
  int n = 0;
  for (size_t i = 0; i < p->n && n < max; i++) {
    const char *l = p->v[i];
    if (!zc_starts(l, "*PageSize ")) continue;
    const char *k = l + 10, *colon = strchr(k, ':');
    if (!colon) continue;
    const char *slash = memchr(k, '/', (size_t)(colon - k));
    const char *kend = slash ? slash : colon;
    zc_size s;
    memset(&s, 0, sizeof(s));
    snprintf(s.key, sizeof(s.key), "%.*s", (int)(kend - k), k);
    if (slash) snprintf(s.text, sizeof(s.text), "%.*s", (int)(colon - slash - 1), slash + 1);
    else snprintf(s.text, sizeof(s.text), "%s", s.key);
    const char *ps = strstr(colon, "PageSize[");
    double w = 0, h = 0;
    if (!ps || sscanf(ps + 9, "%lf %lf", &w, &h) != 2) continue;
    s.w = zc_pt_to_mm(w);
    s.h = zc_pt_to_mm(h);
    const char *ci = strstr(colon, "cupsInteger10 ");
    s.roll = ci && ci[14] == '1';
    s.user = zc_starts(s.key, "Usr");
    out[n++] = s;
  }
  return n;
}

static inline void zc_user_key(int w, int h, int roll, char *out, size_t len)
{
  if (roll) snprintf(out, len, "UsrRoll%dmm", w);
  else snprintf(out, len, "Usr%dx%dmm", w, h);
}

/* Parse "40x28", "40x28mm", "40*28", "roll40", "Roll40mm", or a keyword such as Usr40x28mm. */
static inline int zc_parse_size(const char *spec, int *w, int *h, int *roll)
{
  char c;
  if (zc_starts(spec, "Usr")) spec += 3;
  if (!strncasecmp(spec, "roll", 4)) {
    *roll = 1; *h = ZC_ROLL_LEN;
    if (sscanf(spec + 4, "%d%c", w, &c) == 1) return 0;
    return sscanf(spec + 4, "%dm%c", w, &c) == 2 && c == 'm' ? 0 : -1;
  }
  *roll = 0;
  int n = sscanf(spec, "%d%*[xX*]%d%c", w, h, &c);
  if (n == 2) return 0;
  return n == 3 && (!strcmp(strchr(spec, c), "mm")) ? 0 : -1;
}

/* Widest page (mm) the printer of this PPD takes: the maximum of its custom page size width. */
static inline int zc_ppd_max_width(const zc_ppd *p)
{
  long i = zc_ppd_find(p, "*ParamCustomPageSize Width:");
  double lo = 0, hi = 0;
  if (i < 0 || sscanf(p->v[i] + 27, " %*d points %lf %lf", &lo, &hi) != 2 || hi <= 0) return ZC_MAX_W;
  return zc_pt_to_mm(hi);
}

enum { ZC_SIZE_OK, ZC_SIZE_BAD_WIDTH, ZC_SIZE_BAD_HEIGHT, ZC_SIZE_DUPLICATE };

/*
 * Can a size w x h (or a roll of width w) be added, on paper at most max_w mm wide? ZC_SIZE_OK if
 * yes, else the reason, with an English message in err and, for ZC_SIZE_DUPLICATE, the index of
 * the existing size in *dup.
 */
static inline int zc_check_new_size(const zc_size *all, int n, int w, int h, int roll, int max_w,
                                    int *dup, char *err, size_t errlen)
{
  if (w < ZC_MIN_W || w > max_w) {
    snprintf(err, errlen, "width must be %d-%d mm", ZC_MIN_W, max_w);
    return ZC_SIZE_BAD_WIDTH;
  }
  if (roll) h = ZC_ROLL_LEN;
  else if (h < ZC_MIN_H || h > ZC_MAX_H) {
    snprintf(err, errlen, "height must be %d-%d mm", ZC_MIN_H, ZC_MAX_H);
    return ZC_SIZE_BAD_HEIGHT;
  }
  /* CUPS merges sizes with the same dimensions, so each must be unique. */
  for (int i = 0; i < n; i++)
    if (all[i].w == w && all[i].h == h) {
      snprintf(err, errlen, "same size as \"%s\" (%s)", all[i].text, all[i].key);
      if (dup) *dup = i;
      return ZC_SIZE_DUPLICATE;
    }
  return ZC_SIZE_OK;
}

static inline int zc_is_size_line(const char *l)
{
  static const char *const kinds[] = { "PageSize", "PageRegion", "ImageableArea", "PaperDimension" };
  if (zc_starts(l, "*zh_CN.")) l += 6;
  for (int k = 0; k < 4; k++) {
    size_t n = strlen(kinds[k]);
    if (l[0] == '*' && !strncmp(l + 1, kinds[k], n) && l[1 + n] == ' ' && zc_starts(l + 2 + n, "Usr")) return 1;
  }
  return 0;
}

/* Insert lines after the first line starting with prefix (nothing if there is none). */
static inline void zc_insert_after(zc_ppd *p, const char *prefix, char **lines, int n)
{
  long at = zc_ppd_find(p, prefix);
  if (at < 0) return;
  for (int i = 0; i < n; i++) zc_ppd_insert(p, (size_t)at + 1 + i, lines[i]);
}

/*
 * Replace the user's sizes with u[0..n) (only w, h, roll are used), listed in that order before the
 * built-in sizes. Sizes wider than this printer's paper are left out, so one list can be applied
 * to the queues of printers of different widths. If the default page size was a user size that is
 * gone, the default becomes Roll100mm (or the first size).
 */
static inline void zc_ppd_set_user_sizes(zc_ppd *p, const zc_size *u, int n)
{
  char def[96] = "";
  zc_ppd_get_default(p, "PageSize", def, sizeof(def));
  int max_w = zc_ppd_max_width(p);

  for (size_t i = p->n; i-- > 0;) if (zc_is_size_line(p->v[i])) zc_ppd_remove(p, i);

  char **ps = calloc((size_t)n + 1, sizeof(char *)), **pr = calloc((size_t)n + 1, sizeof(char *));
  char **ia = calloc((size_t)n + 1, sizeof(char *)), **pd = calloc((size_t)n + 1, sizeof(char *));
  char **zh = calloc((size_t)n * 2 + 1, sizeof(char *));
  int k = 0;  /* lines made */
  for (int i = 0; i < n; i++) {
    char key[64], en[96], zht[128], wp[32], hp[32], code[160];
    if (u[i].w > max_w) continue;
    int h = u[i].roll ? ZC_ROLL_LEN : u[i].h;
    zc_user_key(u[i].w, h, u[i].roll, key, sizeof(key));
    if (u[i].roll) {
      snprintf(en, sizeof(en), "%d mm Roll (Custom)", u[i].w);
      snprintf(zht, sizeof(zht), "%d mm 连续纸（自定义）", u[i].w);
    } else {
      snprintf(en, sizeof(en), "%d x %d mm (Custom)", u[i].w, h);
      snprintf(zht, sizeof(zht), "%d x %d mm（自定义）", u[i].w, h);
    }
    zc_fmt_pt(u[i].w, wp, sizeof(wp));
    zc_fmt_pt(h, hp, sizeof(hp));
    snprintf(code, sizeof(code), "\"<</PageSize[%s %s]/ImagingBBox null/cupsInteger10 %d>>setpagedevice\"",
             wp, hp, u[i].roll ? 1 : 0);
    asprintf(&ps[k], "*PageSize %s/%s: %s", key, en, code);
    asprintf(&pr[k], "*PageRegion %s/%s: %s", key, en, code);
    asprintf(&ia[k], "*ImageableArea %s/%s: \"0 0 %s %s\"", key, en, wp, hp);
    asprintf(&pd[k], "*PaperDimension %s/%s: \"%s %s\"", key, en, wp, hp);
    asprintf(&zh[2 * k], "*zh_CN.PageSize %s/%s: \"\"", key, zht);
    asprintf(&zh[2 * k + 1], "*zh_CN.PageRegion %s/%s: \"\"", key, zht);
    k++;
  }
  zc_insert_after(p, "*DefaultPageSize:", ps, k);
  zc_insert_after(p, "*DefaultPageRegion:", pr, k);
  zc_insert_after(p, "*DefaultImageableArea:", ia, k);
  zc_insert_after(p, "*DefaultPaperDimension:", pd, k);
  long z = zc_ppd_find(p, "*zh_CN.PageSize ");
  if (z < 0) z = zc_ppd_find(p, "*zh_CN.Translation PageSize/");
  if (z >= 0) for (int i = 0; i < 2 * k; i++) zc_ppd_insert(p, (size_t)z + i, zh[i]);
  for (int i = 0; i < k; i++) { free(ps[i]); free(pr[i]); free(ia[i]); free(pd[i]); free(zh[2 * i]); free(zh[2 * i + 1]); }
  free(ps); free(pr); free(ia); free(pd); free(zh);

  if (def[0] && !zc_ppd_has_choice(p, "PageSize", def)) {
    zc_size all[ZC_MAX_SIZES];
    int m = zc_ppd_sizes(p, all, ZC_MAX_SIZES);
    const char *fb = zc_ppd_has_choice(p, "PageSize", "Roll100mm") ? "Roll100mm" : (m ? all[0].key : NULL);
    if (fb) {
      zc_ppd_set_default(p, "PageSize", fb);
      zc_ppd_set_default(p, "PageRegion", fb);
      zc_ppd_set_default(p, "ImageableArea", fb);
      zc_ppd_set_default(p, "PaperDimension", fb);
    }
  }
}

/* Make key the default page size. */
static inline int zc_ppd_set_page_default(zc_ppd *p, const char *key)
{
  if (zc_ppd_set_default(p, "PageSize", key)) return -1;
  zc_ppd_set_default(p, "PageRegion", key);
  zc_ppd_set_default(p, "ImageableArea", key);
  zc_ppd_set_default(p, "PaperDimension", key);
  return 0;
}

/*
 * Carry the user's settings from an old PPD into a new one (driver upgrade): the user's sizes
 * (except those the new PPD now has built in), then every default whose option and choice exist
 * in the new PPD.
 */
static inline void zc_ppd_merge(const zc_ppd *old, zc_ppd *neu)
{
  zc_size s[ZC_MAX_SIZES], b[ZC_MAX_SIZES], u[ZC_MAX_SIZES];
  int n = zc_ppd_sizes(old, s, ZC_MAX_SIZES), nb = zc_ppd_sizes(neu, b, ZC_MAX_SIZES), m = 0;
  for (int i = 0; i < n; i++) {
    if (!s[i].user) continue;
    int builtin = 0;
    for (int k = 0; k < nb && !builtin; k++) builtin = !b[k].user && b[k].w == s[i].w && b[k].h == s[i].h;
    if (!builtin) u[m++] = s[i];
  }
  zc_ppd_set_user_sizes(neu, u, m);
  for (size_t i = 0; i < old->n; i++) {
    const char *l = old->v[i];
    if (!zc_starts(l, "*Default")) continue;
    const char *colon = strchr(l, ':');
    if (!colon) continue;
    char opt[96], val[96];
    snprintf(opt, sizeof(opt), "%.*s", (int)(colon - l - 8), l + 8);
    if (zc_ppd_get_default(old, opt, val, sizeof(val))) continue;
    zc_ppd_set_default(neu, opt, val);  /* ignored when the new PPD lacks it */
  }

  /* A default size of the user's that is now built in: use the built-in size. */
  char def[96];
  if (zc_ppd_get_default(old, "PageSize", def, sizeof(def)) || zc_ppd_has_choice(neu, "PageSize", def)) return;
  for (int i = 0; i < n; i++) {
    if (strcmp(s[i].key, def)) continue;
    for (int k = 0; k < nb; k++)
      if (!b[k].user && b[k].w == s[i].w && b[k].h == s[i].h && b[k].roll == s[i].roll) {
        zc_ppd_set_page_default(neu, b[k].key);
        return;
      }
  }
}

/* ----------------------------------------------------------------- queues */

/* Names of the print queues that use a Zicox PPD; returns the count. */
static inline int zc_queues(char names[][128], int max)
{
  DIR *d = opendir(ZC_PPD_DIR);
  if (!d) return 0;
  int n = 0;
  struct dirent *e;
  while ((e = readdir(d)) && n < max) {
    size_t len = strlen(e->d_name);
    if (len < 5 || strcmp(e->d_name + len - 4, ".ppd") || len - 4 >= 128) continue;
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", ZC_PPD_DIR, e->d_name);
    zc_ppd p;
    if (zc_ppd_load(&p, path)) continue;
    if (zc_ppd_is_zicox(&p)) snprintf(names[n++], 128, "%.*s", (int)(len - 4), e->d_name);
    zc_ppd_free(&p);
  }
  closedir(d);
  /* Alphabetical, which puts the standard queues in the order _BT, _USB, _WiFi. */
  for (int i = 0; i < n; i++)
    for (int j = i + 1; j < n; j++)
      if (strcmp(names[i], names[j]) > 0) {
        char t[128];
        memcpy(t, names[i], 128); memcpy(names[i], names[j], 128); memcpy(names[j], t, 128);
      }
  return n;
}

static inline int zc_queue_load(const char *queue, zc_ppd *p)
{
  char path[512];
  snprintf(path, sizeof(path), "%s/%s.ppd", ZC_PPD_DIR, queue);
  return zc_ppd_load(p, path);
}

/* Install p as the PPD of queue with lpadmin. 0 on success, else a message in err. */
static inline int zc_queue_save(const char *queue, const zc_ppd *p, char *err, size_t errlen)
{
  const char *tmpdir = getenv("TMPDIR");
  char path[1024], logpath[1024];
  snprintf(path, sizeof(path), "%s/zicox-XXXXXX.ppd", tmpdir && *tmpdir ? tmpdir : "/tmp");
  snprintf(logpath, sizeof(logpath), "%s/zicox-XXXXXX.log", tmpdir && *tmpdir ? tmpdir : "/tmp");
  int fd = mkstemps(path, 4), lfd = mkstemps(logpath, 4);
  if (fd < 0 || lfd < 0) { snprintf(err, errlen, "temporary file: %s", strerror(errno)); return -1; }
  close(fd);
  int rc = -1;
  if (zc_ppd_write(p, path)) {
    snprintf(err, errlen, "cannot write %s: %s", path, strerror(errno));
  } else {
    posix_spawn_file_actions_t fa;
    posix_spawn_file_actions_init(&fa);
    posix_spawn_file_actions_adddup2(&fa, lfd, 1);
    posix_spawn_file_actions_adddup2(&fa, lfd, 2);
    char *argv[] = { "lpadmin", "-p", (char *)queue, "-P", path, NULL };
    pid_t pid;
    int st = 0;
    if (posix_spawn(&pid, ZC_LPADMIN, &fa, NULL, argv, environ) != 0) {
      snprintf(err, errlen, "cannot run lpadmin: %s", strerror(errno));
    } else if (waitpid(pid, &st, 0) < 0 || !WIFEXITED(st) || WEXITSTATUS(st) != 0) {
      char msg[512] = "";
      lseek(lfd, 0, SEEK_SET);
      ssize_t k = read(lfd, msg, sizeof(msg) - 1);
      msg[k > 0 ? k : 0] = 0;
      /* Drop lpadmin's "printer drivers are deprecated" line; keep the real error. */
      char *last = msg, *nl;
      while ((nl = strchr(last, '\n')) && nl[1]) last = nl + 1;
      if ((nl = strchr(last, '\n'))) *nl = 0;
      snprintf(err, errlen, "lpadmin failed for %s: %s", queue, *last ? last : "unknown error");
    } else {
      rc = 0;
    }
    posix_spawn_file_actions_destroy(&fa);
  }
  close(lfd);
  unlink(logpath);
  unlink(path);
  return rc;
}

#endif
