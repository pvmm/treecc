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
