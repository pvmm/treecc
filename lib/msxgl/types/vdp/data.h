#pragma once
#include <stdint.h>

// Structure used to store VDP module data
typedef struct VDP_Data
{
	uint8_t Mode;		// Current screen mode
	uint8_t BPC    : 4;	// Bits per color (1,2,4,8)
	uint8_t Width  : 1;	// 0: 256px, 1: 512px
	uint8_t Height : 1;	// 0: 192px, 1: 212px
} VDP_Data;
