cmake_minimum_required(VERSION 3.22.1)
project(zeb_hyper_audio LANGUAGES C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(zeb_hyper_audio SHARED
    zeb_hyper_ringbuf.c
    zeb_hyper_dsp.cpp
    zeb_hyper_jni.cpp
)

target_compile_options(zeb_hyper_audio PRIVATE
    -O3
    -Wall
    -Wextra
    -Wno-unused-parameter
)

# Android 15/16+ 16 KB page-size alignment for 64-bit ELF targets (arm64-v8a / x86_64)
if(ANDROID)
    if(CMAKE_ANDROID_ARCH_ABI STREQUAL "arm64-v8a" OR CMAKE_ANDROID_ARCH_ABI STREQUAL "x86_64")
        target_link_options(zeb_hyper_audio PRIVATE "-Wl,-z,max-page-size=16384")
    endif()
endif()

find_library(log-lib log)

target_link_libraries(zeb_hyper_audio
    ${log-lib}
)
