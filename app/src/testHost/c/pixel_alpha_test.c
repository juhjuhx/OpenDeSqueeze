#include <assert.h>
#include <stdio.h>
#include "pixel_alpha.h"
int main(void) {
    assert(ods_straight_component(128, 128) == 255);
    assert(ods_straight_component(33, 0) == 0);
    assert(ods_straight_component(255, 1) == 255);
    assert(ods_premul_component(255, 128) == 128);
    assert(ods_premul_component(255, 0) == 0);
    for (unsigned a=1; a<=255; ++a) {
        for (unsigned c=0; c<=a; ++c) {
            assert(ods_premul_component(ods_straight_component((uint8_t)c,(uint8_t)a),(uint8_t)a)==c);
        }
    }
    puts("PixelAlphaBoundaryTest: PASS");
}
