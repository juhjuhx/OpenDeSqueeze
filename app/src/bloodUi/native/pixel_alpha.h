#pragma once
#include <stdint.h>
/* Integer rounding for the Android premultiplied/straight alpha boundary. */
static inline uint8_t ods_straight_component(uint8_t c, uint8_t a) {
    if (!a) return 0;
    unsigned v = ((unsigned)c * 255u + a / 2u) / a;
    return (uint8_t)(v > 255u ? 255u : v);
}
static inline uint8_t ods_premul_component(uint8_t c, uint8_t a) {
    return (uint8_t)(((unsigned)c * a + 127u) / 255u);
}
