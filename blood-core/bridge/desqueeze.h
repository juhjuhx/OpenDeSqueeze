#pragma once
#include <stdint.h>
#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif
uint64_t ods_output_width(uint64_t width, uint64_t factor, bool preserve_height);
uint64_t ods_output_height(uint64_t height, uint64_t factor, bool preserve_height);
#ifdef __cplusplus
}
#endif
