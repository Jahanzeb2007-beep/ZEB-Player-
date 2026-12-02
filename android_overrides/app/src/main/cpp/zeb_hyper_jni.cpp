#include "zeb_hyper_dsp.hpp"
#include "zeb_hyper_ringbuf.h"
#include <chrono>
#include <cmath>
#include <jni.h>
#include <vector>

namespace {
zeb::ZebHyperEngine g_engine;
}

extern "C" {

JNIEXPORT jstring JNICALL
Java_com_zeb_player_ZebHyperNative_nativeGetBuildAbi(JNIEnv* env, jclass) {
#if defined(__aarch64__)
    return env->NewStringUTF("arm64-v8a (NEON 64-bit)");
#elif defined(__arm__)
    return env->NewStringUTF("armeabi-v7a (ARM 32-bit)");
#elif defined(__x86_64__)
    return env->NewStringUTF("x86_64");
#else
    return env->NewStringUTF("generic-ndk");
#endif
}

JNIEXPORT void JNICALL
Java_com_zeb_player_ZebHyperNative_nativeConfigure(
    JNIEnv*,
    jclass,
    jfloat sampleRate,
    jfloat contourAmount,
    jint volumeLevelIndex,
    jfloat subHarmonicAmount,
    jfloat vocalPocketAmount,
    jboolean softKneeLimiter
) {
    zeb::HyperDspConfig cfg;
    cfg.sampleRate = sampleRate;
    cfg.contourAmount = contourAmount;
    cfg.volumeLevelIndex = volumeLevelIndex;
    cfg.subHarmonicAmount = subHarmonicAmount;
    cfg.vocalPocketAmount = vocalPocketAmount;
    cfg.softKneeLimiter = (softKneeLimiter == JNI_TRUE);
    g_engine.configure(cfg);
}

JNIEXPORT jdoubleArray JNICALL
Java_com_zeb_player_ZebHyperNative_nativeRunBenchmark(
    JNIEnv* env,
    jclass,
    jfloat sampleRate,
    jint frames
) {
    const std::size_t safeFrames = frames > 1024 ? static_cast<std::size_t>(frames) : 16384u;
    std::vector<float> buf(safeFrames * 2u, 0.0f);
    for (std::size_t i = 0; i < safeFrames; ++i) {
        const float phase = static_cast<float>(i) * 0.025f;
        const float sample = 0.45f * std::sin(phase) + 0.25f * std::sin(phase * 0.25f);
        buf[i * 2u] = sample;
        buf[i * 2u + 1u] = sample * 0.9f;
    }

    // Exercise wait-free C ring buffer + C++ Psychoacoustic HyperCore end-to-end
    ZebRingBuffer rb{};
    zeb_ring_init(&rb, 4096);
    zeb_ring_write(&rb, buf.data(), safeFrames < 4096 ? safeFrames : 4096);
    std::vector<float> drain(4096 * 2u, 0.0f);
    zeb_ring_read(&rb, drain.data(), 4096);
    zeb_ring_free(&rb);

    zeb::HyperDspConfig cfg;
    cfg.sampleRate = sampleRate > 8000.0f ? sampleRate : 48000.0f;
    g_engine.configure(cfg);

    float peak = 0.0f;
    const auto t0 = std::chrono::steady_clock::now();
    g_engine.processInterleaved(buf.data(), safeFrames, &peak);
    const auto t1 = std::chrono::steady_clock::now();

    const double totalMicros =
        static_cast<double>(std::chrono::duration_cast<std::chrono::nanoseconds>(t1 - t0).count()) / 1000.0;
    const double microsPer1024 = (totalMicros * 1024.0) / static_cast<double>(safeFrames);
    const double audioBlockMs = (1024.0 / static_cast<double>(cfg.sampleRate)) * 1000.0;
    const double realtimeMultiplier = (audioBlockMs * 1000.0) / (microsPer1024 > 0.1 ? microsPer1024 : 0.1);

    jdouble out[3] = { microsPer1024, realtimeMultiplier, static_cast<double>(peak) };
    jdoubleArray arr = env->NewDoubleArray(3);
    if (arr) {
        env->SetDoubleArrayRegion(arr, 0, 3, out);
    }
    return arr;
}

} // extern "C"
