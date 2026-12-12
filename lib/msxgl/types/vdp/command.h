#pragma once
#if !defined(__MSXGL_CORE_TYPES__)
#include "../core.h"
#endif

// Structure used to store register data for VDP command
typedef struct VDP_Command
{
	u16 SX;  // 32-33
	u16 SY;  // 34-35
	u16 DX;  // 36-37
	u16 DY;  // 38-39
	u16 NX;  // 40-41
	u16 NY;  // 42-43
	u8  CLR; // 44
	u8  ARG; // 45
	u8  CMD; // 46
} VDP_Command;
#define VDP_Command32 VDP_Command

// Structure used to store register data for VDP command
typedef struct VDP_Command36
{
	u16 DX;  // 36-37
	u16 DY;  // 38-39
	u16 NX;  // 40-41
	u16 NY;  // 42-43
	u8  CLR; // 44
	u8  ARG; // 45
	u8  CMD; // 46
} VDP_Command36;
