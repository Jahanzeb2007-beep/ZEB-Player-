#pragma once

#include <cstddef>
#include <cstdint>

namespace zeb {

struct HyperDspConfig {
    float sampleRate = 48000.0f;
    float contourAmount = 0.45f;      // 0..1 Fletcher-Munson ear comfort
    int   volumeLevelIndex = 6;       // 0..15
    float subHarmonicAmount = 0.35f;  // 0..1 missing-fundamental bass exciter
    float vocalPocketAmount = 0.25f;  // 0..1 mid-vocal clarity lift
    bool  softKneeLimiter = true;
};

struct Biquad {
    float b0 = 1.0f, b1 = 0.0f, b2 = 0.0f;
    float a1 = 0.0f, a2 = 0.0f;
    float z1L = 0.0f, z2L = 0.0f;
    float z1R = 0.0f, z2R = 0.0f;

    void configurePeak(float sampleRate, float freqHz, float q, float gainDb);
    void configureLowPass(float sampleRate, float freqHz, float q);
    inline void processStereo(float& l, float& r) noexcept {
        const float outL = b0 * l + z1L;
        z1L = b1 * l - a1 * outL + z2L;
        z2L = b2 * l - a2 * outL;
        l = outL;

        const float outR = b0 * r + z1R;
        z1R = b1 * r - a1 * outR + z2R;
        z2R = b2 * r - a2 * outR;
        r = outR;
    }
};

/**
 * ZEB HyperCore C++17 Zero-Allocation Psychoacoustic DSP Engine.
 * Combines:
 *  - Python pre-baked ISO-226 Fletcher-Munson ear-comfort shelving
 *  - Sub-85Hz Missing-Fundamental harmonic bass synthesizer
 *  - Mid-Side Vocal-Pocket Clarity masking
 *  - Fast LUT Soft-Knee Zero-Overshoot Limiter
 */
class ZebHyperEngine {
public:
    ZebHyperEngine() = default;
    void configure(const HyperDspConfig& cfg);
    void processInterleaved(float* interleavedLR, std::size_t frames, float* outPeak);

private:
    HyperDspConfig cfg_{};
    Biquad subLp_{};
    Biquad lowContour_{};
    Biquad vocalPocket_{};
    Biquad airContour_{};
    float dcX1_[2]{0.0f, 0.0f};
    float dcY1_[2]{0.0f, 0.0f};

    static inline float fastTanh(float x) noexcept;
};

} // namespace zeb
