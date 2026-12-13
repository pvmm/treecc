#pragma once
#if !defined(__MSXGL_CORE_TYPES__)
#include "../core.h"
#endif

// Merge 2 x 4-bits colors on 1 byte
#ifndef COLOR_MERGE
#define COLOR_MERGE(a, b)			(u8)(((a) & 0x0F) << 4 | ((b) & 0x0F))
#endif
#ifndef COLOR_MERGE2
#define COLOR_MERGE2(a)				COLOR_MERGE(a, a)
#endif

// 16-bit GRB color (MSX2/2+/TR V9938/V9958 palette format)
#ifndef RGB16
#define RGB16(r, g, b)				(u16)(((u16)((g) & 0x07) << 8) + (((r) & 0x07) << 4) + ((b) & 0x07))
#endif
#ifndef GRB16
#define GRB16(g, r, b)				RGB16(r, g, b)
#endif
