/* ZEB Firewall - C part: device probe + fast byte scanner.
 * No malloc, no threads, no globals: safe to call from any Dart isolate. */
#ifndef ZEBFW_H
#define ZEBFW_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
#define ZEBFW_API __declspec(dllexport)
#else
#define ZEBFW_API __attribute__((visibility("default")))
#endif

typedef struct ZebProbe {
  int32_t sdk_level;     /* Android API level, 0 if unknown (e.g. desktop test) */
  int32_t cpu_cores;     /* online cores, >= 1 */
  int32_t ram_mb;        /* physical RAM in MB, 0 if unknown */
  int32_t battery_pct;   /* 0..100, -1 if unknown */
  int32_t is_64bit;      /* 1 or 0 */
  int32_t tier;          /* 0 = low, 1 = mid, 2 = high (decides how heavy scans may be) */
  char abi[16];          /* "arm64-v8a", "armeabi-v7a", "x86_64", "x86", "unknown" */
} ZebProbe;

/* Fills [out]. Always succeeds (unknown values are 0 / -1). Returns 0. */
ZEBFW_API int32_t zebfw_probe(ZebProbe* out);

/* Scan result codes for zebfw_scan_bytes. 0 = looks like normal media/data. */
enum {
  ZEBFW_CLEAN = 0,
  ZEBFW_ELF = 1,        /* Linux/Android program or library */
  ZEBFW_DEX = 2,        /* Android code */
  ZEBFW_ZIP = 3,        /* zip / apk / jar */
  ZEBFW_SCRIPT = 4,     /* #! shell/python script */
  ZEBFW_PE = 5,         /* Windows program (MZ) */
  ZEBFW_MACHO = 6,      /* Apple program */
  ZEBFW_HTML = 7        /* html / javascript page */
};

/* Looks at the first bytes of a file or download. buf may be NULL when len is 0. */
ZEBFW_API int32_t zebfw_scan_bytes(const uint8_t* buf, size_t len);

/* ABI version so Dart can refuse a library that does not match. */
ZEBFW_API int32_t zebfw_abi_version(void);

#ifdef __cplusplus
}
#endif
#endif
