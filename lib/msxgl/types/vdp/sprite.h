#pragma once
#include <stdint.h>

// Structure to store a sprite attribute.
typedef struct VDP_Sprite
{
    uint8_t Y;			// Y coordinate on screen (216/0xD0 disables lower-priority sprites)
    uint8_t X;			// X coordinate of the sprite
    uint8_t Pattern;	// Pattern index
    uint8_t Color;		// Color index (Sprite Mode 1 only)
} VDP_Sprite;
