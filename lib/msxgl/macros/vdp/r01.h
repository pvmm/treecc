#pragma once

//-----------------------------------------------------------------------------
// R#1                                                          Mode Register 1
//-----------------------------------------------------------------------------
//      7       6       5       4       3       2       1       0       WRITE ONLY
//      K16     BL      IE0     M2      M1      0       SI      MAG
//  │   │       │       │       │               │       └── MAG enlarges the sprites when 1 is written. (0 by default)
//  │   │       │       │       │               └────── SI defines the sprite size. Write 1 to use 16x16 sprites, 0 to usinge 8x8 sprites
//  │   │       │       └───┴────────────── M1-2 are bits are used with M3-5 bits of register 0 to define the VDP screen mode
//  │   │       └────────────────────── IE0 enables (1) or disable (0) the vertical retrace interrupts that occur at just after each display of the screen (foreground)
//  │   └────────────────────────── BL disables the screen display when reseted. VDP's commands work a bit faster as well. Screen display is displayed by default
//  └────────────────────────────── 4/16K selects VRAM configuration. Write 1 if the VDP is not a V9938 nor V9958
#define R01_MAG						(0b00000001)
#define R01_ST						(0b00000010)
#define R01_M1						(0b00001000)
#define R01_M2						(0b00010000)
#define R01_IE0						(0b00100000)
#define R01_BL						(0b01000000)
#define R01_K16						(0b10000000)
