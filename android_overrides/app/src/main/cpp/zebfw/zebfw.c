#include "zebfw.h"

#include <stdio.h>
#include <string.h>
#include <unistd.h>

#if defined(__ANDROID__)
#include <sys/system_properties.h>
#endif

ZEBFW_API int32_t zebfw_abi_version(void) { return 1; }

static int32_t read_small_int(const char* path) {
  FILE* f = fopen(path, "r");
  if (!f) return -1;
  int v = -1;
  if (fscanf(f, "%d", &v) != 1) v = -1;
  fclose(f);
  return (int32_t)v;
}

static int32_t sdk_level(void) {
#if defined(__ANDROID__)
  char v[PROP_VALUE_MAX];
  memset(v, 0, sizeof v);
  if (__system_property_get("ro.build.version.sdk", v) > 0) {
    int n = 0;
    for (const char* p = v; *p >= '0' && *p <= '9'; ++p) n = n * 10 + (*p - '0');
    return n;
  }
#endif
  return 0;
}

static void set_abi(ZebProbe* o) {
  const char* a = "unknown";
#if defined(__aarch64__)
  a = "arm64-v8a";
#elif defined(__arm__)
  a = "armeabi-v7a";
#elif defined(__x86_64__)
  a = "x86_64";
#elif defined(__i386__)
  a = "x86";
#endif
  strncpy(o->abi, a, sizeof o->abi - 1);
  o->abi[sizeof o->abi - 1] = '\0';
}

ZEBFW_API int32_t zebfw_probe(ZebProbe* out) {
  if (!out) return 0;
  memset(out, 0, sizeof *out);
  out->sdk_level = sdk_level();

  long cores = sysconf(_SC_NPROCESSORS_ONLN);
  out->cpu_cores = cores < 1 ? 1 : (int32_t)cores;

  long pages = sysconf(_SC_PHYS_PAGES);
  long psize = sysconf(_SC_PAGESIZE);
  if (pages > 0 && psize > 0) {
    unsigned long long bytes = (unsigned long long)pages * (unsigned long long)psize;
    out->ram_mb = (int32_t)(bytes / (1024ULL * 1024ULL));
  }

  int32_t b = read_small_int("/sys/class/power_supply/battery/capacity");
  out->battery_pct = (b >= 0 && b <= 100) ? b : -1;

  out->is_64bit = (sizeof(void*) == 8) ? 1 : 0;
  set_abi(out);

  /* Tier: decides how hard the deep scan may work. Low phones get small steps. */
  int score = 0;
  if (out->ram_mb >= 3500) score += 2; else if (out->ram_mb >= 1800) score += 1;
  if (out->cpu_cores >= 6) score += 2; else if (out->cpu_cores >= 4) score += 1;
  if (out->is_64bit) score += 1;
  if (out->sdk_level >= 28) score += 1;
  out->tier = score >= 5 ? 2 : (score >= 3 ? 1 : 0);
  return 0;
}

static int starts(const uint8_t* b, size_t n, const char* s) {
  size_t k = strlen(s);
  return n >= k && memcmp(b, s, k) == 0;
}

ZEBFW_API int32_t zebfw_scan_bytes(const uint8_t* b, size_t n) {
  if (!b || n < 2) return ZEBFW_CLEAN;
  if (n >= 4 && b[0] == 0x7F && b[1] == 'E' && b[2] == 'L' && b[3] == 'F') return ZEBFW_ELF;
  if (n >= 4 && memcmp(b, "dex\n", 4) == 0) return ZEBFW_DEX;
  if (n >= 4 && b[0] == 'P' && b[1] == 'K' && (b[2] == 3 || b[2] == 5 || b[2] == 7) &&
      (b[3] == 4 || b[3] == 6 || b[3] == 8))
    return ZEBFW_ZIP;
  if (b[0] == '#' && b[1] == '!') return ZEBFW_SCRIPT;
  if (b[0] == 'M' && b[1] == 'Z') return ZEBFW_PE;
  if (n >= 4) {
    uint32_t m = ((uint32_t)b[0] << 24) | ((uint32_t)b[1] << 16) | ((uint32_t)b[2] << 8) | b[3];
    if (m == 0xFEEDFACEu || m == 0xFEEDFACFu || m == 0xCEFAEDFEu || m == 0xCFFAEDFEu ||
        m == 0xCAFEBABEu)
      return ZEBFW_MACHO;
  }
  /* Skip a BOM / leading spaces, then look for html or script text. */
  size_t i = 0;
  if (n >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF) i = 3;
  while (i < n && (b[i] == ' ' || b[i] == '\t' || b[i] == '\r' || b[i] == '\n')) ++i;
  if (i < n) {
    const uint8_t* p = b + i;
    size_t r = n - i;
    if (starts(p, r, "<!DOCTYPE") || starts(p, r, "<!doctype") || starts(p, r, "<html") ||
        starts(p, r, "<HTML") || starts(p, r, "<script") || starts(p, r, "<SCRIPT"))
      return ZEBFW_HTML;
  }
  return ZEBFW_CLEAN;
}
