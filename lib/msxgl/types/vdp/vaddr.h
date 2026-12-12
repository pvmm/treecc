#pragma once
#if !defined(__MSXGL_CORE_TYPES__)
#include "../core.h"
#endif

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
	typedef uint16_t VADDR;
	#define VADDR_LO(a)				(a)
	#define VADDR_HI(a)				0
	#define VADDR_GET(lo, hi)		(lo)
#else // VDP_VRAM_ADDR_17
	typedef uint32_t VADDR;
	#define VADDR_LO(a)				(uint16_t)(a)
	#define VADDR_HI(a)				(((u32)(a)) >> 16)
	#define VADDR_GET(lo, hi)		(((u32)(hi)) << 16 | ((u32)(lo)))
#endif

// Generic VRAM access macros
#if (VDP_VRAM_ADDR == VDP_VRAM_ADDR_14)

	#ifndef VDP_WriteVRAM
	#define VDP_WriteVRAM(src, destLow, destHigh, count)	VDP_WriteVRAM_16K(src, destLow, count)
	#endif
	#ifndef VDP_FillVRAM
	#define VDP_FillVRAM(value, destLow, destHigh, count)	VDP_FillVRAM_16K(value, destLow, count)
	#endif
	#ifndef VDP_ReadVRAM
	#define VDP_ReadVRAM(srcLow, srcHigh, dest, count)		VDP_ReadVRAM_16K(srcLow, dest, count)
	#endif
	#ifndef VDP_Poke
	#define VDP_Poke(val, destLow, destHigh)				VDP_Poke_16K(val, destLow)
	#endif
	#ifndef VDP_Peek
	#define VDP_Peek(srcLow, srcHigh)						VDP_Peek_16K(srcLow)
	#endif

#else // VDP_VRAM_ADDR_17

	#ifndef VDP_WriteVRAM
	#define VDP_WriteVRAM(src, destLow, destHigh, count)	VDP_WriteVRAM_128K(src, destLow, destHigh, count)
	#endif
	#ifndef VDP_FillVRAM
	#define VDP_FillVRAM(value, destLow, destHigh, count)	VDP_FillVRAM_128K(value, destLow, destHigh, count)
	#endif
	#ifndef VDP_ReadVRAM
	#define VDP_ReadVRAM(srcLow, srcHigh, dest, count)		VDP_ReadVRAM_128K(srcLow, srcHigh, dest, count)
	#endif
	#ifndef VDP_Poke
	#define VDP_Poke(val, destLow, destHigh)				VDP_Poke_128K(val, destLow, destHigh)
	#endif
	#ifndef VDP_Peek
	#define VDP_Peek(srcLow, srcHigh)						VDP_Peek_128K(srcLow, srcHigh)
	#endif

#endif
