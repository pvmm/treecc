#pragma once
#if !defined(__MSXGL_CORE_TYPES__)
#include "../core.h"
#endif
#include "msxgl_config.h"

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

// VDP display modes
enum VDP_MODE
{
        //.........................................................................
        // VDP modes
        VDP_MODE_MSX1        = 0,                               // TMS 9918A video modes
        VDP_MODE_TEXT1       = VDP_MODE_MSX1,   // 00 001       TEXT    40 characters per line of text, one colour for each characte
        VDP_MODE_MULTICOLOR,                                    // 00 010       TILES   pseudo-graphic, one character divided into four block
        VDP_MODE_GRAPHIC1,                                              // 00 000       TILES   32 characters per one line of text, the COLOURed character available
        VDP_MODE_GRAPHIC2,                                              // 00 100       TILES   256 x 192, the colour is specififed for each 8 dots
#if (MSX_VERSION >= MSX_2)
        VDP_MODE_MSX2,                                                  // V9938 video modes
        VDP_MODE_TEXT2       = VDP_MODE_MSX2,   // 01 001       TEXT    80 characters per line of text, character blinkable selection
        VDP_MODE_GRAPHIC3,                                              // 01 000       TILES   GRAPHIC 2 which can use sprite mode 2
        VDP_MODE_GRAPHIC4,                                              // 01 100       BITMAP  256 x 212; 16 colours are available for each dot
        VDP_MODE_GRAPHIC5,                                              // 10 000       BITMAP  512 x 212; 4 colours are available for each dot
        VDP_MODE_GRAPHIC6,                                              // 10 100       BITMAP  512 x 212; 16 colours are available for each dot
        VDP_MODE_GRAPHIC7,                                              // 11 100       BITMAP  256 x 212; 256 colours are available for each dot
#endif
        //.........................................................................
        // BASIC screen modes
        VDP_MODE_SCREEN0     = VDP_MODE_TEXT1,
        VDP_MODE_SCREEN0_W40 = VDP_MODE_SCREEN0,
        VDP_MODE_SCREEN1     = VDP_MODE_GRAPHIC1,
        VDP_MODE_SCREEN2     = VDP_MODE_GRAPHIC2,
        VDP_MODE_SCREEN3     = VDP_MODE_MULTICOLOR,
#if (MSX_VERSION >= MSX_2)
        VDP_MODE_SCREEN0_W80 = VDP_MODE_TEXT2,
        VDP_MODE_SCREEN4     = VDP_MODE_GRAPHIC3,
        VDP_MODE_SCREEN5     = VDP_MODE_GRAPHIC4,
        VDP_MODE_SCREEN6     = VDP_MODE_GRAPHIC5,
        VDP_MODE_SCREEN7     = VDP_MODE_GRAPHIC6,
        VDP_MODE_SCREEN8     = VDP_MODE_GRAPHIC7,
        VDP_MODE_SCREEN9,
        VDP_MODE_SCREEN9_40  = VDP_MODE_SCREEN9,
        VDP_MODE_SCREEN9_80,
#endif
#if (MSX_VERSION >= MSX_2P)
        VDP_MODE_MSX2P,                                                 // V9958 video modes
        VDP_MODE_SCREEN10    = VDP_MODE_MSX2P,
        VDP_MODE_SCREEN11,
        VDP_MODE_SCREEN12,
#endif
        //.........................................................................
        // Undocumented screen modes
#if (VDP_USE_UNDOCUMENTED)
        VDP_MODE_UNDOC,                                                 // Undocumented video modes. Only available on TMS 9918A
        VDP_MODE_UNDOC_0_2   = VDP_MODE_UNDOC,  // 00 101
        VDP_MODE_UNDOC_1_2,                                             // 00 100
        VDP_MODE_UNDOC_3_2,                                             // 00 110
#if (MSX_VERSION >= MSX_2)                                      // GRAPHIC 3 with mirrored bank      Strip | 0 1 2 3 |
        VDP_MODE_GRAPHIC3_MIRROR_0,                             // Bank 0 on all strips                    | 0 0 0 0 |
        VDP_MODE_GRAPHIC3_MIRROR_01,                    // Bank 0 and 1 alternated                 | 0 1 0 1 |
        VDP_MODE_GRAPHIC3_MIRROR_02,                    // Bank 0 twice then bank 2 twice          | 0 0 2 2 |
        VDP_MODE_GRAPHIC3_MIRROR = VDP_MODE_GRAPHIC3_MIRROR_0,
#endif
#endif
        //.........................................................................
        VDP_MODE_MAX,
};


// Register bits (subset)
#ifndef R01_IE0
#define R01_IE0						0x20
#endif
#ifndef R01_MAG
#define R01_MAG						0x01
#endif
#ifndef R01_ST
#define R01_ST						0x02
#endif
#ifndef R08_SPD
#define R08_SPD						0x02
#endif
#ifndef R09_IL
#define R09_IL						0x08
#endif
#ifndef R09_EO
#define R09_EO						0x04
#endif
#ifndef R09_NT
#define R09_NT						0x02
#endif
#ifndef R09_LN
#define R09_LN						0x80
#endif

#ifndef R25_YJK
#define R25_YJK						0x08
#endif
#ifndef R25_YAE
#define R25_YAE						0x10
#endif

// Frequency
#ifndef VDP_FREQ_60HZ
#define VDP_FREQ_60HZ				0
#endif
#ifndef VDP_FREQ_50HZ
#define VDP_FREQ_50HZ				R09_NT
#endif

// YJK mode
#ifndef VDP_YJK_OFF
#define VDP_YJK_OFF					0
#endif
#ifndef VDP_YJK_ON
#define VDP_YJK_ON					R25_YJK
#endif
#ifndef VDP_YJK_YAE
#define VDP_YJK_YAE					(R25_YJK|R25_YAE)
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

#ifndef VDP_CMD_HMMV
#define VDP_CMD_HMMV				0xC0
#endif
#ifndef VDP_CMD_HMMM
#define VDP_CMD_HMMM				0xD0
#endif
