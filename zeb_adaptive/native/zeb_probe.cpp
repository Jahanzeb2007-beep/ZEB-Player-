#include "zeb_probe.hpp"

#include <algorithm>
#include <chrono>
#include <cctype>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <sstream>

#ifdef __ANDROID__
#include <sys/system_properties.h>
#endif

namespace zeb {

// ------------------------------------------------------------------------------------------
// real environment
// ------------------------------------------------------------------------------------------

bool RealEnv::read_file(const std::string& path, std::string& out) {
  std::ifstream f(path, std::ios::in | std::ios::binary);
  if (!f.is_open()) return false;
  std::ostringstream ss;
  char buf[2048];
  size_t total = 0;
  while (f.read(buf, sizeof(buf)) || f.gcount() > 0) {
    ss.write(buf, f.gcount());
    total += static_cast<size_t>(f.gcount());
    if (total > 256 * 1024) break;  // /proc files are small; never read more than this
    if (f.eof()) break;
  }
  out = ss.str();
  return true;
}

std::string RealEnv::prop(const std::string& name) {
#ifdef __ANDROID__
  char value[PROP_VALUE_MAX] = {0};
  int n = __system_property_get(name.c_str(), value);
  if (n > 0) return std::string(value);
#else
  (void)name;
#endif
  return std::string();
}

// ------------------------------------------------------------------------------------------
// pure parsers
// ------------------------------------------------------------------------------------------

static long first_number(const std::string& line) {
  size_t i = 0;
  while (i < line.size() && !(line[i] >= '0' && line[i] <= '9')) ++i;
  if (i >= line.size()) return -1;
  long v = 0;
  while (i < line.size() && line[i] >= '0' && line[i] <= '9') {
    v = v * 10 + (line[i] - '0');
    if (v > 1000000000000L) break;
    ++i;
  }
  return v;
}

static std::string trim(const std::string& s) {
  size_t b = 0, e = s.size();
  while (b < e && (s[b] == ' ' || s[b] == '\t' || s[b] == '\r' || s[b] == '\n')) ++b;
  while (e > b && (s[e - 1] == ' ' || s[e - 1] == '\t' || s[e - 1] == '\r' || s[e - 1] == '\n')) --e;
  return s.substr(b, e - b);
}

MemInfo parse_meminfo(const std::string& text) {
  MemInfo m;
  long free_kb = -1, buffers = 0, cached = 0;
  std::istringstream in(text);
  std::string line;
  while (std::getline(in, line)) {
    if (line.rfind("MemTotal:", 0) == 0) m.total_kb = std::max(0L, first_number(line));
    else if (line.rfind("MemAvailable:", 0) == 0) m.avail_kb = std::max(0L, first_number(line));
    else if (line.rfind("MemFree:", 0) == 0) free_kb = first_number(line);
    else if (line.rfind("Buffers:", 0) == 0) buffers = std::max(0L, first_number(line));
    else if (line.rfind("Cached:", 0) == 0) cached = std::max(0L, first_number(line));
  }
  if (m.avail_kb == 0 && free_kb >= 0) {
    // very old kernels have no MemAvailable: estimate it
    m.avail_kb = free_kb + buffers + cached;
    if (m.total_kb > 0 && m.avail_kb > m.total_kb) m.avail_kb = m.total_kb;
  }
  return m;
}

CpuInfo parse_cpuinfo(const std::string& text) {
  CpuInfo c;
  std::istringstream in(text);
  std::string line;
  while (std::getline(in, line)) {
    if (line.rfind("processor", 0) == 0) {
      ++c.processors;
    } else if (line.rfind("Hardware", 0) == 0) {
      size_t colon = line.find(':');
      if (colon != std::string::npos) c.hardware = trim(line.substr(colon + 1));
    }
  }
  return c;
}

int count_cpu_range(const std::string& text) {
  int count = 0;
  std::string tok;
  std::string t = trim(text);
  if (t.empty()) return 0;
  std::istringstream in(t);
  while (std::getline(in, tok, ',')) {
    tok = trim(tok);
    if (tok.empty()) return 0;
    size_t dash = tok.find('-');
    char* end = nullptr;
    if (dash == std::string::npos) {
      long v = std::strtol(tok.c_str(), &end, 10);
      if (end == tok.c_str() || *end != '\0' || v < 0) return 0;
      ++count;
    } else {
      std::string left = tok.substr(0, dash), right = tok.substr(dash + 1);
      char* e1 = nullptr;
      char* e2 = nullptr;
      long a = std::strtol(left.c_str(), &e1, 10);
      long b = std::strtol(right.c_str(), &e2, 10);
      if (e1 == left.c_str() || *e1 != '\0' || e2 == right.c_str() || *e2 != '\0') return 0;
      if (a < 0 || b < a || b - a > 512) return 0;
      count += static_cast<int>(b - a + 1);
    }
  }
  return count;
}

FreqSummary summarize_freqs(const std::vector<int>& per_core) {
  FreqSummary s;
  s.cores = static_cast<int>(per_core.size());
  for (int f : per_core) s.max_khz = std::max(s.max_khz, f);
  if (s.max_khz > 0) {
    for (int f : per_core)
      if (static_cast<long>(f) * 4 >= static_cast<long>(s.max_khz) * 3) ++s.big_cores;
  }
  return s;
}

int normalize_temp_c10(long raw) {
  if (raw <= 0) return -1;
  long t10;
  if (raw >= 10000) t10 = raw / 100;       // millidegree: 41000 -> 410
  else if (raw >= 1000) t10 = raw / 10;    // hundredths: 4100 -> 410
  else if (raw >= 150) t10 = raw;          // already tenths: 312 -> 312
  else t10 = raw * 10;                     // whole degrees: 41 -> 410
  if (t10 < 100 || t10 > 900) return -1;
  return static_cast<int>(t10);
}

// ------------------------------------------------------------------------------------------
// speed test
// ------------------------------------------------------------------------------------------

static volatile float g_sink = 0.0f;

int bench_score_from_ns(double ns) {
  if (!(ns > 0.0) || !std::isfinite(ns)) return -1;
  double s = 100.0 * std::log(8.0 / ns) / std::log(8.0);
  if (s < 0.0) s = 0.0;
  if (s > 100.0) s = 100.0;
  return static_cast<int>(std::lround(s));
}

double bench_ns_per_iter() {
  using clk = std::chrono::steady_clock;
  const int kIters = 1500000;
  uint32_t x = 12345u;
  float f = 0.0f;
  auto t0 = clk::now();
  for (int i = 0; i < kIters; ++i) {
    x = x * 1664525u + 1013904223u;                  // serial integer chain
    f += static_cast<float>(x >> 9) * 1.1920929e-7f;  // serial float chain
  }
  auto t1 = clk::now();
  g_sink = f + static_cast<float>(x & 1u);
  double ns = static_cast<double>(std::chrono::duration_cast<std::chrono::nanoseconds>(t1 - t0).count());
  return ns / kIters;
}

int run_bench() {
  double best = 0.0;
  for (int i = 0; i < 3; ++i) {
    double v = bench_ns_per_iter();
    if (v > 0.0 && (best == 0.0 || v < best)) best = v;
  }
  return bench_score_from_ns(best);
}

// ------------------------------------------------------------------------------------------
// signal collection
// ------------------------------------------------------------------------------------------

static void emit(std::string& out, const char* key, const std::string& value) {
  if (value.empty()) return;
  out += key;
  out += '=';
  for (char c : value) out += (c == '\n' || c == '\r') ? ' ' : c;
  out += '\n';
}

static void emit_int(std::string& out, const char* key, long value) {
  out += key;
  out += '=';
  out += std::to_string(value);
  out += '\n';
}

static bool contains_ci(const std::string& hay, const char* needle) {
  std::string h = hay;
  for (auto& c : h) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
  return h.find(needle) != std::string::npos;
}

// Highest plausible temperature among the zones that describe the phone's heat. -1 if unreadable.
static int read_temp_c10(Env& env) {
  int best = -1;
  std::string v;
  if (env.read_file("/sys/class/power_supply/battery/temp", v)) {
    best = std::max(best, normalize_temp_c10(first_number(v)));
  }
  int misses = 0;
  for (int i = 0; i < 40 && misses < 8; ++i) {
    std::string base = "/sys/class/thermal/thermal_zone" + std::to_string(i);
    std::string type;
    if (!env.read_file(base + "/type", type)) {
      ++misses;
      continue;
    }
    misses = 0;
    if (!(contains_ci(type, "cpu") || contains_ci(type, "soc") || contains_ci(type, "tsens") ||
          contains_ci(type, "skin") || contains_ci(type, "battery") || contains_ci(type, "mtk") ||
          contains_ci(type, "big") || contains_ci(type, "little"))) {
      continue;
    }
    std::string t;
    if (env.read_file(base + "/temp", t)) best = std::max(best, normalize_temp_c10(first_number(t)));
  }
  return best;
}

std::string collect_signals(Env& env) {
  std::string out;
  out.reserve(768);

  // memory
  std::string txt;
  if (env.read_file("/proc/meminfo", txt)) {
    MemInfo m = parse_meminfo(txt);
    if (m.total_kb > 0) emit_int(out, "ram_total_mb", m.total_kb / 1024);
    if (m.avail_kb > 0) emit_int(out, "ram_avail_mb", m.avail_kb / 1024);
  }

  // cores and frequencies
  int cores = 0;
  std::string cpuinfo_hw;
  if (env.read_file("/sys/devices/system/cpu/possible", txt)) cores = count_cpu_range(txt);
  if (env.read_file("/proc/cpuinfo", txt)) {
    CpuInfo ci = parse_cpuinfo(txt);
    if (cores == 0) cores = ci.processors;
    cpuinfo_hw = ci.hardware;
  }
  if (cores > 0) {
    std::vector<int> freqs;
    for (int i = 0; i < cores && i < 64; ++i) {
      std::string f;
      std::string p = "/sys/devices/system/cpu/cpu" + std::to_string(i) + "/cpufreq/cpuinfo_max_freq";
      if (env.read_file(p, f)) {
        long v = first_number(f);
        if (v > 0 && v < 10000000) freqs.push_back(static_cast<int>(v));
      }
    }
    FreqSummary fs = summarize_freqs(freqs);
    emit_int(out, "cores", cores);
    if (fs.max_khz > 0) {
      emit_int(out, "cpu_max_khz", fs.max_khz);
      emit_int(out, "big_cores", fs.big_cores);
    }
  }
  emit(out, "cpu_hw", cpuinfo_hw);

  // identity (system properties are readable by every app)
  emit(out, "api", env.prop("ro.build.version.sdk"));
  emit(out, "platform", env.prop("ro.board.platform"));
  emit(out, "hardware", env.prop("ro.hardware"));
  emit(out, "board", env.prop("ro.product.board"));
  emit(out, "soc_model", env.prop("ro.soc.model"));
  emit(out, "soc_vendor", env.prop("ro.soc.manufacturer"));
  emit(out, "abi", env.prop("ro.product.cpu.abi"));
  emit(out, "abis", env.prop("ro.product.cpu.abilist"));
  std::string lowram = env.prop("ro.config.low_ram");
  if (lowram == "true" || lowram == "1") emit(out, "low_ram", "1");

  int t10 = read_temp_c10(env);
  if (t10 >= 0) emit_int(out, "temp_c10", t10);

  return out;
}

}  // namespace zeb
