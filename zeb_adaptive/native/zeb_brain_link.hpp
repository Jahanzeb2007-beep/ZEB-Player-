// Loads the Rust brain (libzeb_brain.so) at run time. If it is missing or broken, every call
// reports failure and the Kotlin side uses its built-in fallback. Nothing here can crash the app.
#pragma once

#include <cstddef>
#include <string>

namespace zeb {

class BrainLink {
 public:
  BrainLink() = default;
  ~BrainLink() = default;  // the library stays loaded for the life of the process on purpose

  bool load(const char* path);  // "libzeb_brain.so" on Android, a full path in tests
  bool loaded() const { return decide_ != nullptr; }

  // 0 = ok, otherwise the brain's negative code or -100 when not loaded
  int decide(const std::string& signals, std::string& decision) const;
  int selftest(std::string& report) const;  // number of failed checks, or -100
  std::string db_info() const;
  std::string version() const;
  void reset() const;

 private:
  using DecideFn = int (*)(const unsigned char*, size_t, unsigned char*, size_t);
  using ResetFn = void (*)();
  using InfoFn = int (*)(unsigned char*, size_t);
  using SelfFn = int (*)(unsigned char*, size_t);
  using VerFn = const char* (*)();

  void* handle_ = nullptr;
  DecideFn decide_ = nullptr;
  ResetFn reset_ = nullptr;
  InfoFn info_ = nullptr;
  SelfFn self_ = nullptr;
  VerFn ver_ = nullptr;
};

}  // namespace zeb
