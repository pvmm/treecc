#pragma once
#include "../../types/core.h"

#define DEBUG_NOLINEFEED	0b01000000
#define DEBUG_MODE			0b00110000
#define DEBUG_MODE_OFF		0b00000000
#define DEBUG_MODE_SINGLE	0b00010000
#define DEBUG_MODE_MULTI	0b00100000
#define DEBUG_SINGLE_HEX	0b00000001
#define DEBUG_SINGLE_BIN	0b00000010
#define DEBUG_SINGLE_DEC	0b00000100
#define DEBUG_SINGLE_ASCII	0b00001000
#define DEBUG_MULTI_HEX		0b00000000
#define DEBUG_MULTI_BIN		0b00000001
#define DEBUG_MULTI_DEC		0b00000010
#define DEBUG_MULTI_ASCII	0b00000011

#ifdef __SDCC
__sfr __at(0x2E) io_Debug_Mode;
__sfr __at(0x2F) io_Debug_Data;
#else
extern volatile u8 io_Debug_Mode;
extern volatile u8 io_Debug_Data;
#endif
