cmake_minimum_required(VERSION 3.22.1)
project(zeb_adaptive LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(ZEB_ADAPTIVE_SOURCES zeb_probe.cpp zeb_brain_link.cpp)

if(ANDROID)
  add_library(zeb_adaptive SHARED ${ZEB_ADAPTIVE_SOURCES} zeb_adaptive_jni.cpp)
  target_compile_options(zeb_adaptive PRIVATE -O2 -Wall -Wextra -fvisibility=hidden)
  # Android 15/16+ need 16 KB page alignment on 64-bit ELF files
  if(CMAKE_ANDROID_ARCH_ABI STREQUAL "arm64-v8a" OR CMAKE_ANDROID_ARCH_ABI STREQUAL "x86_64")
    target_link_options(zeb_adaptive PRIVATE "-Wl,-z,max-page-size=16384")
  endif()
  target_link_libraries(zeb_adaptive PRIVATE dl)
else()
  # Normal PC: unit tests for the probe and for the C++ <-> Rust boundary
  add_executable(zeb_probe_test tests/probe_test.cpp ${ZEB_ADAPTIVE_SOURCES})
  target_compile_options(zeb_probe_test PRIVATE -O1 -Wall -Wextra)
  target_link_libraries(zeb_probe_test PRIVATE dl)
  enable_testing()
  add_test(NAME zeb_probe_test COMMAND zeb_probe_test)
endif()
