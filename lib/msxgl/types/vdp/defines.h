#pragma once
#include "../core.h"

// VDP command operations
#define VDP_OP_IMP					0x00
#define VDP_OP_AND					0x01
#define VDP_OP_OR					0x02
#define VDP_OP_XOR					0x03
#define VDP_OP_NOT					0x04
#define VDP_OP_TIMP					0x08
#define VDP_OP_TAND					0x09
#define VDP_OP_TOR					0x0A
#define VDP_OP_TXOR					0x0B
#define VDP_OP_TNOT					0x0C

// Screen modes (subset)
#ifndef VDP_MODE_SCREEN7
#define VDP_MODE_GRAPHIC6			0x13
#define VDP_MODE_SCREEN7			VDP_MODE_GRAPHIC6
#endif

// Line count
#ifndef VDP_LINE_192
#define VDP_LINE_192				0
#endif
#ifndef VDP_LINE_212
#define VDP_LINE_212				0x80
#endif

// Sprite size flag (R#1 bit)
#ifndef VDP_SPRITE_SIZE_16
#define VDP_SPRITE_SIZE_16			0x02
#endif

// VDP command argument bits
#ifndef VDP_ARG_DIY_DOWN
#define VDP_ARG_DIY_DOWN			0
#endif
#ifndef VDP_ARG_DIY_UP
#define VDP_ARG_DIY_UP				8
#endif
#ifndef VDP_ARG_DIX_RIGHT
#define VDP_ARG_DIX_RIGHT			0
#endif
#ifndef VDP_ARG_DIX_LEFT
#define VDP_ARG_DIX_LEFT			4
#endif
#ifndef VDP_ARG_MAJ_H
#define VDP_ARG_MAJ_H				0
#endif
#ifndef VDP_ARG_MAJ_V
#define VDP_ARG_MAJ_V				1
#endif

// VDP command codes (subset)
#ifndef VDP_CMD_LINE
#define VDP_CMD_LINE				0x70
#endif
