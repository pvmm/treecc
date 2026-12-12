#pragma once

// TEXT 1
#define VDP_T1_MODE			0b00001
#define VDP_T1_ADDR_NT		0x0000 // Name Table
#define VDP_T1_ADDR_PT		0x0800 // Pattern Table

// GRAPHIC 1
#define VDP_G1_MODE			0b00000
#define VDP_G1_ADDR_NT		0x1800 // Name Table
#define VDP_G1_ADDR_CT		0x2000 // Color Table
#define VDP_G1_ADDR_PT		0x0000 // Pattern Table
#define VDP_G1_ADDR_SAT		0x1B00 // Sprite Attribute Table
#define VDP_G1_ADDR_SPT		0x3800 // Sprite Pattern Table

// GRAPHIC 2
#define VDP_G2_MODE			0b00100
#define VDP_G2_ADDR_NT		0x1800 // Name Table
#define VDP_G2_ADDR_CT		0x2000 // Color Table
#define VDP_G2_ADDR_PT		0x0000 // Pattern Table
#define VDP_G2_ADDR_SAT		0x1B00 // Sprite Attribute Table
#define VDP_G2_ADDR_SPT		0x3800 // Sprite Pattern Table

// MULTICOLOR
#define VDP_MC_MODE			0b00010
#define VDP_MC_ADDR_NT		0x0800 // Name Table
#define VDP_MC_ADDR_PT		0x0000 // Pattern Table
#define VDP_MC_ADDR_SAT		0x1B00 // Sprite Attribute Table
#define VDP_MC_ADDR_SPT		0x3800 // Sprite Pattern Table

// GRAPHIC 3
#define VDP_G3_MODE			0b01000
#define VDP_G3_ADDR_NT		0x1800 // Name Table
#define VDP_G3_ADDR_CT		0x2000 // Color Table
#define VDP_G3_ADDR_PT		0x0000 // Pattern Table
#define VDP_G3_ADDR_SAT		0x1E00 // Sprite Attribute Table
#define VDP_G3_ADDR_SPT		0x3800 // Sprite Pattern Table

// GRAPHIC 4
#define VDP_G4_MODE			0b01100
#define VDP_G4_ADDR_NT		0x0000 // Name Table
#define VDP_G4_ADDR_SAT		0x7600 // Sprite Attribute Table
#define VDP_G4_ADDR_SPT		0x7800 // Sprite Pattern Table

// GRAPHIC 5
#define VDP_G5_MODE			0b10000
#define VDP_G5_ADDR_NT		0x0000 // Name Table
#define VDP_G5_ADDR_SAT		0x7600 // Sprite Attribute Table
#define VDP_G5_ADDR_SPT		0x7800 // Sprite Pattern Table

// GRAPHIC 6
#define VDP_G6_MODE			0b10100
#define VDP_G6_ADDR_NT		0x0000 // Name Table
#define VDP_G6_ADDR_SAT		0xFA00 // Sprite Attribute Table
#define VDP_G6_ADDR_SPT		0xF000 // Sprite Pattern Table

// GRAPHIC 7
#define VDP_G7_MODE			0b11100
#define VDP_G7_ADDR_NT		0x0000 // Name Table
#define VDP_G7_ADDR_SAT		0xFA00 // Sprite Attribute Table
#define VDP_G7_ADDR_SPT		0xF000 // Sprite Pattern Table

// TEXT 2
#define VDP_T2_MODE			0b01001
#define VDP_T2_ADDR_NT		0x0000 // Name Table
#define VDP_T2_ADDR_CT		0x0800 // Color Table
#define VDP_T2_ADDR_PT		0x1000 // Pattern Table
