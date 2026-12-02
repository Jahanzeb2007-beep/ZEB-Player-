#include "zeb_hyper_ringbuf.h"
#include <math.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

int zeb_ring_init(ZebRingBuffer* rb, size_t capacity_frames_pow2) {
    if (!rb || capacity_frames_pow2 < 64) return -1;
    /* Round up if not already power of two */
    size_t cap = 64;
    while (cap < capacity_frames_pow2 && cap < (1u << 20)) {
        cap <<= 1;
    }
    rb->samples = (float*)calloc(cap * 2u, sizeof(float));
    if (!rb->samples) return -1;
    rb->capacity_frames = cap;
    rb->mask = cap - 1u;
    atomic_init(&rb->write_idx, 0);
    atomic_init(&rb->read_idx, 0);
    return 0;
}

void zeb_ring_free(ZebRingBuffer* rb) {
    if (!rb) return;
    free(rb->samples);
    rb->samples = NULL;
    rb->capacity_frames = 0;
    rb->mask = 0;
}

size_t zeb_ring_write(ZebRingBuffer* rb, const float* interleaved_lr, size_t frames) {
    if (!rb || !rb->samples || !interleaved_lr || frames == 0) return 0;
    const size_t w = atomic_load_explicit(&rb->write_idx, memory_order_relaxed);
    const size_t r = atomic_load_explicit(&rb->read_idx, memory_order_acquire);
    const size_t avail = rb->capacity_frames - (w - r);
    const size_t to_write = frames < avail ? frames : avail;
    for (size_t i = 0; i < to_write; ++i) {
        const size_t pos = ((w + i) & rb->mask) * 2u;
        rb->samples[pos] = interleaved_lr[i * 2u];
        rb->samples[pos + 1u] = interleaved_lr[i * 2u + 1u];
    }
    atomic_store_explicit(&rb->write_idx, w + to_write, memory_order_release);
    return to_write;
}

size_t zeb_ring_read(ZebRingBuffer* rb, float* interleaved_lr, size_t frames) {
    if (!rb || !rb->samples || !interleaved_lr || frames == 0) return 0;
    const size_t r = atomic_load_explicit(&rb->read_idx, memory_order_relaxed);
    const size_t w = atomic_load_explicit(&rb->write_idx, memory_order_acquire);
    const size_t avail = w - r;
    const size_t to_read = frames < avail ? frames : avail;
    for (size_t i = 0; i < to_read; ++i) {
        const size_t pos = ((r + i) & rb->mask) * 2u;
        interleaved_lr[i * 2u] = rb->samples[pos];
        interleaved_lr[i * 2u + 1u] = rb->samples[pos + 1u];
    }
    atomic_store_explicit(&rb->read_idx, r + to_read, memory_order_release);
    return to_read;
}

void zeb_c_dc_block_and_meter(
    float* interleaved_lr,
    size_t frames,
    float* state_x1,
    float* state_y1,
    float* out_rms,
    float* out_peak
) {
    if (!interleaved_lr || frames == 0) return;
    const float R = 0.995f;
    float x1_l = state_x1 ? state_x1[0] : 0.0f;
    float x1_r = state_x1 ? state_x1[1] : 0.0f;
    float y1_l = state_y1 ? state_y1[0] : 0.0f;
    float y1_r = state_y1 ? state_y1[1] : 0.0f;
    double sum_sq = 0.0;
    float peak = 0.0f;

    for (size_t i = 0; i < frames; ++i) {
        const size_t idx = i * 2u;
        const float xl = interleaved_lr[idx];
        const float xr = interleaved_lr[idx + 1u];

        const float yl = xl - x1_l + R * y1_l;
        const float yr = xr - x1_r + R * y1_r;
        x1_l = xl;
        x1_r = xr;
        y1_l = yl;
        y1_r = yr;

        interleaved_lr[idx] = yl;
        interleaved_lr[idx + 1u] = yr;

        const float al = fabsf(yl);
        const float ar = fabsf(yr);
        if (al > peak) peak = al;
        if (ar > peak) peak = ar;
        sum_sq += (double)yl * (double)yl + (double)yr * (double)yr;
    }

    if (state_x1) {
        state_x1[0] = x1_l;
        state_x1[1] = x1_r;
    }
    if (state_y1) {
        state_y1[0] = y1_l;
        state_y1[1] = y1_r;
    }
    if (out_rms) {
        *out_rms = sqrtf((float)(sum_sq / (double)(frames * 2u)));
    }
    if (out_peak) {
        *out_peak = peak;
    }
}
