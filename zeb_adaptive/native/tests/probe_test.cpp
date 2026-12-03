// Plain-assert unit tests (no framework needed). Run: ./zeb_probe_test  (set ZEB_BRAIN_PATH to also
// test the C++ <-> Rust boundary).
#include <cstdio>
#include <cstdlib>
#include <map>
#include <string>

#include "../zeb_brain_link.hpp"
#include "../zeb_probe.hpp"

static int g_fail = 0;
#define CHECK(cond)                                                      \
  do {                                                                   \
    if (!(cond)) {                                                       \
      std::printf("FAIL %s:%d  %s\n", __FILE__, __LINE__, #cond);        \
      ++g_fail;                                                          \
    }                                                                    \
  } while (0)

struct FakeEnv : zeb::Env {
  std::map<std::string, std::string> files, props;
  bool read_file(const std::string& p, std::string& out) override {
    auto it = files.find(p);
    if (it == files.end()) return false;
    out = it->second;
    return true;
  }
  std::string prop(const std::string& n) override {
    auto it = props.find(n);
    return it == props.end() ? std::string() : it->second;
  }
};

static bool has_line(const std::string& text, const std::string& line) {
  return ("\n" + text).find("\n" + line + "\n") != std::string::npos;
}

static void test_parsers() {
  auto m = zeb::parse_meminfo("MemTotal:        3815000 kB\nMemFree:  100 kB\nMemAvailable:    1500000 kB\n");
  CHECK(m.total_kb == 3815000 && m.avail_kb == 1500000);
  auto old = zeb::parse_meminfo("MemTotal: 1000 kB\nMemFree: 200 kB\nBuffers: 50 kB\nCached: 300 kB\n");
  CHECK(old.avail_kb == 550);
  auto none = zeb::parse_meminfo("garbage\n");
  CHECK(none.total_kb == 0 && none.avail_kb == 0);

  auto c = zeb::parse_cpuinfo("processor\t: 0\nprocessor\t: 1\nHardware\t: Qualcomm Technologies, Inc MSM8953\n");
  CHECK(c.processors == 2 && c.hardware == "Qualcomm Technologies, Inc MSM8953");

  CHECK(zeb::count_cpu_range("0-7\n") == 8);
  CHECK(zeb::count_cpu_range("0-3,6-7") == 6);
  CHECK(zeb::count_cpu_range("0") == 1);
  CHECK(zeb::count_cpu_range("") == 0);
  CHECK(zeb::count_cpu_range("x-y") == 0);
  CHECK(zeb::count_cpu_range("7-2") == 0);

  auto f = zeb::summarize_freqs({1800000, 1800000, 1800000, 1800000, 2800000, 2800000, 2800000, 3000000});
  CHECK(f.cores == 8 && f.max_khz == 3000000 && f.big_cores == 4);
  auto none_f = zeb::summarize_freqs({});
  CHECK(none_f.max_khz == 0 && none_f.big_cores == 0);

  CHECK(zeb::normalize_temp_c10(41000) == 410);
  CHECK(zeb::normalize_temp_c10(4100) == 410);
  CHECK(zeb::normalize_temp_c10(312) == 312);
  CHECK(zeb::normalize_temp_c10(41) == 410);
  CHECK(zeb::normalize_temp_c10(0) == -1);
  CHECK(zeb::normalize_temp_c10(-5) == -1);
  CHECK(zeb::normalize_temp_c10(999999) == -1);

  CHECK(zeb::bench_score_from_ns(1.0) == 100);
  CHECK(zeb::bench_score_from_ns(8.0) == 0);
  CHECK(zeb::bench_score_from_ns(100.0) == 0);
  CHECK(zeb::bench_score_from_ns(0.1) == 100);
  CHECK(zeb::bench_score_from_ns(0.0) == -1);
  int mid = zeb::bench_score_from_ns(3.0);
  CHECK(mid > 30 && mid < 60);
}

static void test_fake_phone() {
  FakeEnv e;
  e.files["/proc/meminfo"] = "MemTotal: 3815000 kB\nMemAvailable: 1500000 kB\n";
  e.files["/sys/devices/system/cpu/possible"] = "0-7\n";
  e.files["/proc/cpuinfo"] = "processor : 0\nHardware : MT6765\n";
  for (int i = 0; i < 8; ++i)
    e.files["/sys/devices/system/cpu/cpu" + std::to_string(i) + "/cpufreq/cpuinfo_max_freq"] = i < 4 ? "1000000\n" : "2300000\n";
  e.files["/sys/class/thermal/thermal_zone0/type"] = "cpu-thermal\n";
  e.files["/sys/class/thermal/thermal_zone0/temp"] = "43000\n";
  e.files["/sys/class/thermal/thermal_zone1/type"] = "wifi\n";
  e.files["/sys/class/thermal/thermal_zone1/temp"] = "80000\n";  // ignored: not a heat zone
  e.props["ro.board.platform"] = "mt6765";
  e.props["ro.build.version.sdk"] = "30";
  e.props["ro.config.low_ram"] = "true";
  e.props["ro.product.cpu.abilist"] = "arm64-v8a,armeabi-v7a";
  std::string s = zeb::collect_signals(e);
  CHECK(has_line(s, "ram_total_mb=3725"));
  CHECK(has_line(s, "ram_avail_mb=1464"));
  CHECK(has_line(s, "cores=8"));
  CHECK(has_line(s, "cpu_max_khz=2300000"));
  CHECK(has_line(s, "big_cores=4"));
  CHECK(has_line(s, "cpu_hw=MT6765"));
  CHECK(has_line(s, "platform=mt6765"));
  CHECK(has_line(s, "api=30"));
  CHECK(has_line(s, "low_ram=1"));
  CHECK(has_line(s, "temp_c10=430"));
}

static void test_blocked_phone() {
  // newer Android blocks most files: result is small but valid, never an error
  FakeEnv e;
  e.props["ro.build.version.sdk"] = "35";
  std::string s = zeb::collect_signals(e);
  CHECK(has_line(s, "api=35"));
  CHECK(s.find("ram_total_mb") == std::string::npos);
  FakeEnv empty;
  CHECK(zeb::collect_signals(empty).empty());
}

static void test_real_env_smoke() {
  zeb::RealEnv real;
  std::string s = zeb::collect_signals(real);  // on a PC this reads the PC; must not crash
  CHECK(s.find("ram_total_mb=") != std::string::npos);
  int b = zeb::run_bench();
  CHECK(b >= 0 && b <= 100);
  std::printf("  host bench score = %d\n", b);
}

static void test_brain_boundary() {
  const char* path = std::getenv("ZEB_BRAIN_PATH");
  if (!path) {
    std::printf("  (ZEB_BRAIN_PATH not set: skipping the Rust boundary test)\n");
    return;
  }
  zeb::BrainLink link;
  CHECK(!link.loaded());
  CHECK(link.load(path));
  CHECK(link.loaded());
  CHECK(link.version() == "1.0.0");
  CHECK(link.db_info().find("db_errors=0") != std::string::npos);
  std::string rep;
  CHECK(link.selftest(rep) == 0);

  std::string out;
  CHECK(link.decide("api=36\nram_total_mb=11500\ncores=8\ncpu_max_khz=4200000\nsoc_model=SM8750\nrefresh_hz=120\n", out) == 0);
  CHECK(has_line(out, "tier=4"));
  CHECK(has_line(out, "target_fps=120"));
  CHECK(link.decide("api=21\nram_total_mb=900\ncores=4\nplatform=msm8916\n", out) == 0);
  CHECK(has_line(out, "tier=0"));
  CHECK(link.decide("", out) == 0);  // empty input is a valid "nothing known" phone
  link.reset();

  // full chain: fake phone -> C++ probe -> Rust brain
  FakeEnv e;
  e.files["/proc/meminfo"] = "MemTotal: 1900000 kB\nMemAvailable: 700000 kB\n";
  e.files["/sys/devices/system/cpu/possible"] = "0-7\n";
  e.props["ro.board.platform"] = "mt6762";
  e.props["ro.build.version.sdk"] = "30";
  e.props["ro.config.low_ram"] = "true";
  CHECK(link.decide(zeb::collect_signals(e), out) == 0);
  CHECK(has_line(out, "tier=0") || has_line(out, "tier=1"));

  zeb::BrainLink bad;
  CHECK(!bad.load("/nonexistent/libzeb_brain.so"));
  std::string o2;
  CHECK(bad.decide("a=1", o2) == -100);
}

int main() {
  test_parsers();
  test_fake_phone();
  test_blocked_phone();
  test_real_env_smoke();
  test_brain_boundary();
  if (g_fail == 0) std::printf("ALL NATIVE TESTS PASSED\n");
  else std::printf("%d NATIVE CHECK(S) FAILED\n", g_fail);
  return g_fail == 0 ? 0 : 1;
}
