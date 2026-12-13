#pragma once
#include "../core.h"

// BIOS interrupt hooks
#ifndef H_KEYI
#define H_KEYI 0xFD9A
#endif

#ifndef H_TIMI
#define H_TIMI 0xFD9F
#endif

inline void BIOS_ClearHook(u16 hook)
{
	*((u8*)hook)   = 0xC9; // RET
	*((u8*)++hook) = 0x00; // NOP
	*((u8*)++hook) = 0x00; // NOP
	*((u8*)++hook) = 0x00; // NOP
	*((u8*)++hook) = 0x00; // NOP
}
