#pragma once
#if !defined(__MSXGL_CORE_TYPES__)
#include "../core.h"
#endif

// Function callback to make iterations on slots
typedef bool (*CheckSlotCallback)(u8);

// Slot macros
#define SLOT_0 0
#define SLOT_1 1
#define SLOT_2 2
#define SLOT_3 3
#define SLOT_EXP		(1 << 7)

#define SLOTEX(primary, secondary) ((primary) | ((secondary) << 2) | SLOT_EXP)
#define SLOT_NOTFOUND	0xFF

// Frequency
#define SYS_FREQ_50HZ	0
#define SYS_FREQ_60HZ	0x80

// BIOS info (provided by CRT0)
extern u8 g_VersionROM;
