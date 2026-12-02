#pragma once

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
#include <atomic>
typedef std::atomic<size_t> zeb_atomic_size_t;
#else
#include <stdatomic.h>
typedef _Atomic size_t zeb_atomic_size_t;
#endif

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Wait-free Single-Producer Single-Consumer (SPSC) stereo float ring buffer.
 * Zero dynamic allocation on read/write hot path for glitch-free low-RAM Android audio.
 */
typedef struct ZebRingBuffer {
    float* samples;
    size_t capacity_frames; /* power of 2 */
    size_t mask;
    zeb_atomic_size_t write_idx;
    zeb_atomic_size_t read_idx;
} ZebRingBuffer;

int zeb_ring_init(ZebRingBuffer* rb, size_t capacity_frames_pow2);
void zeb_ring_free(ZebRingBuffer* rb);
size_t zeb_ring_write(ZebRingBuffer* rb, const float* interleaved_lr, size_t frames);
size_t zeb_ring_read(ZebRingBuffer* rb, float* interleaved_lr, size_t frames);

/**
 * Pure-C single-pass DC blocker + RMS/Peak meter for interleaved stereo PCM.
 */
void zeb_c_dc_block_and_meter(
    float* interleaved_lr,
    size_t frames,
    float* state_x1,
    float* state_y1,
    float* out_rms,
    float* out_peak
);

#ifdef __cplusplus
}
#endif
