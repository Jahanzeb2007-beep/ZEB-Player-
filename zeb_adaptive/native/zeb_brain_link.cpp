#include "zeb_brain_link.hpp"

#include <dlfcn.h>

#include <vector>

namespace zeb {

bool BrainLink::load(const char* path) {
  if (loaded()) return true;
  void* h = dlopen(path, RTLD_NOW | RTLD_LOCAL);
  if (!h) return false;
  auto d = reinterpret_cast<DecideFn>(dlsym(h, "zeb_brain_decide"));
  auto r = reinterpret_cast<ResetFn>(dlsym(h, "zeb_brain_reset"));
  auto i = reinterpret_cast<InfoFn>(dlsym(h, "zeb_brain_db_info"));
  auto s = reinterpret_cast<SelfFn>(dlsym(h, "zeb_brain_selftest"));
  auto v = reinterpret_cast<VerFn>(dlsym(h, "zeb_brain_version"));
  if (!d || !r || !i || !s || !v) {
    dlclose(h);
    return false;
  }
  handle_ = h;
  reset_ = r;
  info_ = i;
  self_ = s;
  ver_ = v;
  decide_ = d;  // set last: loaded() is true only when everything resolved
  return true;
}

int BrainLink::decide(const std::string& signals, std::string& decision) const {
  if (!decide_) return -100;
  std::vector<unsigned char> buf(4096);
  int n = decide_(reinterpret_cast<const unsigned char*>(signals.data()), signals.size(), buf.data(), buf.size());
  if (n < 0) return n;
  decision.assign(reinterpret_cast<const char*>(buf.data()), static_cast<size_t>(n));
  return 0;
}

int BrainLink::selftest(std::string& report) const {
  if (!self_) return -100;
  std::vector<unsigned char> buf(1024);
  int fails = self_(buf.data(), buf.size());
  report.assign(reinterpret_cast<const char*>(buf.data()));
  return fails;
}

std::string BrainLink::db_info() const {
  if (!info_) return std::string();
  std::vector<unsigned char> buf(512);
  int n = info_(buf.data(), buf.size());
  if (n < 0) return std::string();
  return std::string(reinterpret_cast<const char*>(buf.data()), static_cast<size_t>(n));
}

std::string BrainLink::version() const {
  if (!ver_) return std::string();
  const char* v = ver_();
  return v ? std::string(v) : std::string();
}

void BrainLink::reset() const {
  if (reset_) reset_();
}

}  // namespace zeb
