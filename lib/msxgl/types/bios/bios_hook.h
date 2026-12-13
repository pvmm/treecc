#pragma once
#include "../core.h"

// BIOS interrupt hooks
#ifndef H_KEYI
#define H_KEYI 0xFD9A
#endif

#ifndef H_TIMI
#define H_TIMI 0xFD9F
#endif

inline void BIOS_SetHookInterSlotCallback(u16 hook, u8 slot, callback cb)
{
	*((u8*)hook) = 0xF7; // RST #30
	*((u8*)++hook) = slot; // Slot ID
	*((callback*)++hook) = cb; // Callback address
}

inline void BIOS_ClearHook(u16 hook)
{
	*((u8*)hook)   = 0xC9; // RET
	*((u8*)++hook) = 0x00; // NOP
	*((u8*)++hook) = 0x00; // NOP
	*((u8*)++hook) = 0x00; // NOP
	*((u8*)++hook) = 0x00; // NOP
}
