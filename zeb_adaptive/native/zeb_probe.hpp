// ZEB Adaptive - C++ probe layer.
//
// Reads what the phone really is straight from /proc, /sys and system properties, and runs a tiny
// (~10 ms) CPU speed test. Everything is fail-soft: a file that cannot be read (newer Android blocks
// many of them for apps) is simply left out of the result, it is never an error.
//
// The parsing functions are pure, so they are unit-tested on a normal PC in CI.
#pragma once

#include <string>
#include <vector>

namespace zeb {

// Everything the probe needs from the outside world, so tests can fake a phone.
class Env {
 public:
  virtual ~Env() = default;
  virtual bool read_file(const std::string& path, std::string& out) = 0;
  virtual std::string prop(const std::string& name) = 0;  // Android system property, "" if none
};

// The real phone (or the PC the tests run on).
class RealEnv : public Env {
 public:
  bool read_file(const std::string& path, std::string& out) override;
  std::string prop(const std::string& name) override;
};

struct MemInfo {
  long total_kb = 0;
  long avail_kb = 0;
};
MemInfo parse_meminfo(const std::string& text);

struct CpuInfo {
  int processors = 0;
  std::string hardware;  // "Hardware : ..." line, often the SoC name on older phones
};
CpuInfo parse_cpuinfo(const std::string& text);

// "0-7" -> 8, "0-3,6-7" -> 6, "0" -> 1, garbage -> 0
int count_cpu_range(const std::string& text);

struct FreqSummary {
  int cores = 0;
  int max_khz = 0;
  int big_cores = 0;  // cores whose max frequency is >= 75% of the highest
};
FreqSummary summarize_freqs(const std::vector<int>& per_core_max_khz);

// Raw sysfs temperature (millidegree, tenths or degrees, depending on the kernel) -> tenths of a degree C.
// Returns -1 when the value is not plausible (10.0 .. 90.0 C).
int normalize_temp_c10(long raw);

// ns per iteration of the speed-test loop -> 0..100 (1 ns = 100, 8 ns = 0, log scale); -1 if invalid
int bench_score_from_ns(double ns_per_iter);
double bench_ns_per_iter();  // runs the loop once
int run_bench();             // best of three runs, 0..100 (-1 if the clock is unusable)

// Builds the `key=value` signal text for everything the native side can see.
std::string collect_signals(Env& env);

}  // namespace zeb
