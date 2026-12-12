#pragma once
#include "../../types/core.h"
#include <stdint.h>
#include "../../types/vdp/command.h"

// Structure to store a sprite attribute.
typedef struct VDP_Sprite
{
    uint8_t Y;			// Y coordinate on screen (216/0xD0 disables lower-priority sprites)
    uint8_t X;			// X coordinate of the sprite
    uint8_t Pattern;	// Pattern index
    uint8_t Color;		// Color index (Sprite Mode 1 only)
} VDP_Sprite;

// VDP sprite attribute table address
extern u16 g_SpriteAttributeLow;
extern u8  g_SpriteAttributeHigh;

// Sprite data buffer
extern VDP_Sprite g_VDP_Sprite;

// VDP register backup buffer
extern u8 g_VDP_REGSAV[28];

// VDP command buffer structure
extern VDP_Command g_VDP_Command;
