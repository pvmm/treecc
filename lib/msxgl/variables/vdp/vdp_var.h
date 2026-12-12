#pragma once
#include "../../types/core.h"
#include <stdint.h>
#include "../../types/vdp/command.h"

#ifndef __VDP_DATA_TYPE__
#define __VDP_DATA_TYPE__
typedef struct VDP_Data
{
	uint8_t Mode;
	uint8_t BPC    : 4;
	uint8_t Width  : 1;
	uint8_t Height : 1;
} VDP_Data;
#endif

// Structure to store a sprite attribute.
typedef struct VDP_Sprite
{
    uint8_t Y;			// Y coordinate on screen (216/0xD0 disables lower-priority sprites)
    uint8_t X;			// X coordinate of the sprite
    uint8_t Pattern;	// Pattern index
    uint8_t Color;		// Color index (Sprite Mode 1 only)
} VDP_Sprite;

// VDP table addresses
extern u16 g_ScreenLayoutLow;
extern u16 g_ScreenColorLow;
extern u16 g_ScreenPatternLow;
extern u16 g_SpritePatternLow;
extern u16 g_SpriteColorLow;

extern u8 g_ScreenLayoutHigh;
extern u8 g_ScreenColorHigh;
extern u8 g_ScreenPatternHigh;
extern u8 g_SpritePatternHigh;
extern u8 g_SpriteColorHigh;

// VDP sprite attribute table address
extern u16 g_SpriteAttributeLow;
extern u8  g_SpriteAttributeHigh;

// Sprite data buffer
extern VDP_Sprite g_VDP_Sprite;

// VDP register backup buffer
extern u8 g_VDP_REGSAV[28];

// VDP command buffer structure
extern VDP_Command g_VDP_Command;

// VDP module data
extern VDP_Data g_VDP_Data;
extern bool g_VDPInitilized;

// BIOS VDP register mirror addresses
#ifndef M_RG0SAV
#define M_RG0SAV	0xF3DF
#endif
#ifndef M_RG08SAV
#define M_RG08SAV	0xFFE7
#endif
#ifndef M_RG25SAV
#define M_RG25SAV	0xFFFA
#endif
