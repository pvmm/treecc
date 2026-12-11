#pragma once
#include "../core.h"

#ifndef VDP_VRAM_ADDR
	#define VDP_VRAM_ADDR 14
#endif
#ifndef VDP_VRAM_ADDR_14
	#define VDP_VRAM_ADDR_14 14
#endif
#ifndef VDP_VRAM_ADDR_17
	#define VDP_VRAM_ADDR_17 17
#endif

#if (VDP_VRAM_ADDR == VDP_VRAM_ADDR_14)
	typedef u16 VADDR;
	#define VADDR_LO(a)				(a)
	#define VADDR_HI(a)				0
	#define VADDR_GET(lo, hi)		(lo)
#else // VDP_VRAM_ADDR_17
	typedef u32 VADDR;
	#define VADDR_LO(a)				(u16)(a)
	#define VADDR_HI(a)				(((u32)(a)) >> 16)
	#define VADDR_GET(lo, hi)		(((u32)(hi)) << 16 | ((u32)(lo)))
#endif
