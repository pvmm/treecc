#pragma once
#if !defined(__MSXGL_CORE_TYPES__)
#include "../core.h"
#endif

typedef struct BIOS_QCB {
	u8	PutOffset; // Queue head offset (for writing)
	u8	GetOffset; // Queue tail offset (for reading).
	u8	Backup;    // Flag indicating whether a byte has been returned.
	u8	Length;
	const u8* Queue;
} BIOS_QCB;
