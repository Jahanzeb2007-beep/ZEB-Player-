#include <stdio.h>
#include <string.h>
#include "zebfw.h"

static int fails = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); ++fails; } } while (0)

int main(void) {
  ZebProbe p;
  CHECK(zebfw_probe(&p) == 0);
  CHECK(p.cpu_cores >= 1);
  CHECK(p.tier >= 0 && p.tier <= 2);
  CHECK(p.battery_pct >= -1 && p.battery_pct <= 100);
  CHECK(strlen(p.abi) > 0);
  CHECK(zebfw_probe(NULL) == 0);
  CHECK(zebfw_abi_version() == 1);

  const uint8_t elf[] = {0x7F, 'E', 'L', 'F', 2, 1, 1};
  const uint8_t dex[] = {'d', 'e', 'x', '\n', '0', '3', '5', 0};
  const uint8_t zip[] = {'P', 'K', 3, 4, 0};
  const uint8_t sh[] = "#!/bin/sh\necho hi";
  const uint8_t pe[] = {'M', 'Z', 0x90, 0};
  const uint8_t html[] = "  \n<!DOCTYPE html><html>";
  const uint8_t mp4[] = {0, 0, 0, 0x18, 'f', 't', 'y', 'p', 'm', 'p', '4', '2'};
  const uint8_t mkv[] = {0x1A, 0x45, 0xDF, 0xA3, 0x9F};
  const uint8_t mp3[] = {'I', 'D', '3', 3, 0, 0};
  const uint8_t m3u[] = "#EXTM3U\n#EXTINF:-1,Channel\nhttps://a.example/x.m3u8";

  CHECK(zebfw_scan_bytes(elf, sizeof elf) == ZEBFW_ELF);
  CHECK(zebfw_scan_bytes(dex, sizeof dex) == ZEBFW_DEX);
  CHECK(zebfw_scan_bytes(zip, sizeof zip) == ZEBFW_ZIP);
  CHECK(zebfw_scan_bytes(sh, sizeof sh - 1) == ZEBFW_SCRIPT);
  CHECK(zebfw_scan_bytes(pe, sizeof pe) == ZEBFW_PE);
  CHECK(zebfw_scan_bytes(html, sizeof html - 1) == ZEBFW_HTML);
  CHECK(zebfw_scan_bytes(mp4, sizeof mp4) == ZEBFW_CLEAN);
  CHECK(zebfw_scan_bytes(mkv, sizeof mkv) == ZEBFW_CLEAN);
  CHECK(zebfw_scan_bytes(mp3, sizeof mp3) == ZEBFW_CLEAN);
  CHECK(zebfw_scan_bytes(m3u, sizeof m3u - 1) == ZEBFW_CLEAN); /* a playlist is not a script */
  CHECK(zebfw_scan_bytes(NULL, 0) == ZEBFW_CLEAN);
  CHECK(zebfw_scan_bytes(elf, 1) == ZEBFW_CLEAN);

  if (fails) {
    printf("C TESTS FAILED: %d\n", fails);
  } else {
    printf("C tests OK (abi=%s cores=%d ram=%dMB tier=%d)\n", p.abi, (int)p.cpu_cores,
           (int)p.ram_mb, (int)p.tier);
  }
  return fails ? 1 : 0;
}
