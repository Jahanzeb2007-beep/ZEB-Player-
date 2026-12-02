#include "zeb_hyper_dsp.hpp"
#include "zeb_dsp_lut.h"
#include "zeb_hyper_ringbuf.h"
#include <algorithm>
#include <cmath>

namespace zeb {

namespace {
constexpr float kPi = 3.14159265358979323846f;
}

void Biquad::configurePeak(float sampleRate, float freqHz, float q, float gainDb) {
    if (sampleRate <= 1000.0f) sampleRate = 48000.0f;
    const float w0 = 2.0f * kPi * freqHz / sampleRate;
    const float cosW0 = std::cos(w0);
    const float sinW0 = std::sin(w0);
    const float a = std::pow(10.0f, gainDb / 40.0f);
    const float alpha = sinW0 / (2.0f * std::max(0.1f, q));
    const float a0 = 1.0f + alpha / a;

    b0 = (1.0f + alpha * a) / a0;
    b1 = (-2.0f * cosW0) / a0;
    b2 = (1.0f - alpha * a) / a0;
    a1 = (-2.0f * cosW0) / a0;
    a2 = (1.0f - alpha / a) / a0;
}

void Biquad::configureLowPass(float sampleRate, float freqHz, float q) {
    if (sampleRate <= 1000.0f) sampleRate = 48000.0f;
    const float w0 = 2.0f * kPi * freqHz / sampleRate;
    const float cosW0 = std::cos(w0);
    const float sinW0 = std::sin(w0);
    const float alpha = sinW0 / (2.0f * std::max(0.1f, q));
    const float a0 = 1.0f + alpha;

    b0 = ((1.0f - cosW0) * 0.5f) / a0;
    b1 = (1.0f - cosW0) / a0;
    b2 = ((1.0f - cosW0) * 0.5f) / a0;
    a1 = (-2.0f * cosW0) / a0;
    a2 = (1.0f - alpha) / a0;
}

inline float ZebHyperEngine::fastTanh(float x) noexcept {
    const float sign = x < 0.0f ? -1.0f : 1.0f;
    const float ax = x < 0.0f ? -x : x;
    if (ax >= 4.0f) return sign;
    const float scaled = ax * (255.0f / 4.0f);
    const int idx = static_cast<int>(scaled);
    const float frac = scaled - static_cast<float>(idx);
    const float v0 = ZEB_TANH_LUT[idx < 255 ? idx : 255];
    const float v1 = ZEB_TANH_LUT[idx < 254 ? idx + 1 : 255];
    return sign * (v0 + (v1 - v0) * frac);
}

void ZebHyperEngine::configure(const HyperDspConfig& cfg) {
    cfg_ = cfg;
    const int lvl = std::clamp(cfg.volumeLevelIndex, 0, 15);
    const float lowBoostDb = ZEB_FLETCHER_MUNSON_LUT[lvl][1] * cfg.contourAmount;
    const float highBoostDb = ZEB_FLETCHER_MUNSON_LUT[lvl][8] * cfg.contourAmount;
    const float vocalDb = cfg.vocalPocketAmount * 3.8f;

    subLp_.configureLowPass(cfg.sampleRate, 85.0f, 0.707f);
    lowContour_.configurePeak(cfg.sampleRate, 68.0f, 0.85f, lowBoostDb);
    vocalPocket_.configurePeak(cfg.sampleRate, 1850.0f, 1.15f, vocalDb);
    airContour_.configurePeak(cfg.sampleRate, 9500.0f, 0.8f, highBoostDb);
}

void ZebHyperEngine::processInterleaved(float* interleavedLR, std::size_t frames, float* outPeak) {
    if (!interleavedLR || frames == 0) return;

    float rmsTmp = 0.0f;
    float peakTmp = 0.0f;
    // Stage 0: Wait-free pure-C DC offset removal
    zeb_c_dc_block_and_meter(interleavedLR, frames, dcX1_, dcY1_, &rmsTmp, &peakTmp);

    const float subDrive = cfg_.subHarmonicAmount * 0.42f;
    const float sideMix = 1.0f + cfg_.vocalPocketAmount * 0.14f;
    float finalPeak = 0.0f;

    for (std::size_t i = 0; i < frames; ++i) {
        float l = interleavedLR[i * 2u];
        float r = interleavedLR[i * 2u + 1u];

        // Stage 1: Missing-Fundamental Sub-Harmonic Bass Exciter
        if (subDrive > 0.005f) {
            float subL = l;
            float subR = r;
            subLp_.processStereo(subL, subR);
            // Full-wave rectification & asymmetric 2nd/3rd harmonic synthesis
            const float harmL = (subL * subL * 2.4f) + (subL * 0.35f);
            const float harmR = (subR * subR * 2.4f) + (subR * 0.35f);
            l += harmL * subDrive;
            r += harmR * subDrive;
        }

        // Stage 2: ISO Fletcher-Munson Contour & Vocal Pocket
        lowContour_.processStereo(l, r);
        airContour_.processStereo(l, r);

        // Mid-Side vocal clarity separation
        if (cfg_.vocalPocketAmount > 0.005f) {
            float mid = 0.5f * (l + r);
            float side = 0.5f * (l - r) * sideMix;
            float midCopy = mid;
            vocalPocket_.processStereo(mid, midCopy);
            l = mid + side;
            r = mid - side;
        }

        // Stage 3: Zero-overshoot soft-knee LUT limiter
        if (cfg_.softKneeLimiter) {
            l = fastTanh(l);
            r = fastTanh(r);
        }

        interleavedLR[i * 2u] = l;
        interleavedLR[i * 2u + 1u] = r;

        const float al = l < 0.0f ? -l : l;
        const float ar = r < 0.0f ? -r : r;
        if (al > finalPeak) finalPeak = al;
        if (ar > finalPeak) finalPeak = ar;
    }

    if (outPeak) *outPeak = finalPeak;
}

} // namespace zeb
