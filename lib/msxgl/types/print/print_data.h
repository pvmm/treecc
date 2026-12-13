#ifndef PRINT_PRINT_DATA_DECL
#define PRINT_PRINT_DATA_DECL
#include "msxgl_config.h"
#include "../vdp/unit.h"
#include "print_drawchar.h"

// Print module configuration structure
typedef struct Print_Data
{
        u8 PatternX;                            //< X size of a character in screen unit (0-15)
        u8 PatternY;                            //< Y size of a character in screen unit (0-15)
        u8 UnitX;                                       //< X size of a character in screen unit (0-15)
        u8 UnitY;                                       //< Y size of a character in screen unit (0-15)
        u8 TabSize;                                     //< Tabulation size in pixel (must be a power of 2 like 16, 32, 64, ...)
        UX CursorX;                                     //< Current X position (screen coordinate)
        UY CursorY;                                     //< Current Y position (screen coordinate)
#if (PRINT_COLOR_NUM == 1)
        u8 TextColor;                           //< Text color
#else // (PRINT_COLOR_NUM > 1)
        u8 TextColor[PRINT_COLOR_NUM]; //< Text colors (1 per line)
#endif
        u8 BGColor;                                     //< Background color
        u8 CharFirst;                           //< ASCII code of the first character of the current font
        u8 CharLast;                            //< ASCII code of the last character of the current font
        u8 CharCount;                           //< Characters count (/!\ max is 255)
        print_drawchar DrawChar;        //< Default function to draw a character (depend of the current mode)
        u8 SourceMode       : 4;        //< Character display mode : RAM, VRAM or Sprite (@see PRINT_MODE)
        u16 ScreenWidth;                        //< Screen width
        // Bitmap from RAM
// #if (PRINT_USE_)
        const u8* FontPatterns;         //< Forms of the font
        const u8* FontAddr;                     //< Address of the virtual index 0 character (used to quick drawing in DrawChar_GX functions)
// #endif
#if (PRINT_USE_VRAM)
        // Bitmap from VRAM
        UY FontVRAMY;                           //< Y position of the font in VRAM
        u8 CharPerLine;
#endif
#if (PRINT_USE_SPRITE)
        // Sprites
        u8 SpritePattern;                       //< Pattern index of the 1st sprite character
        u8 SpriteID;                            //< Index of the current sprite
#endif
#if (PRINT_USE_TEXT)
        // Text mode
        u8 PatternOffset;
#endif
#if ((PRINT_USE_FX_SHADOW) || (PRINT_USE_FX_OUTLINE))
        u8 FX;
#endif
#if (PRINT_USE_FX_SHADOW)
        u8 ShadowOffsetX        : 3;    //< Shadow X offset (0:7 => -3:+4)
        u8 ShadowOffsetY        : 3;    //< Shadow Y offset (0:7 => -3:+4)
        u8 ShadowColor;                         //< Shadow color
#endif
#if (PRINT_USE_FX_OUTLINE)
        u8 OutlineColor;                        //< Outline color
#endif
        u8 Buffer[16];                          //< Mode specifique buffer (used to pre-compute color combinations)
#if (PRINT_USE_DIRECTION)
        i8 Direction;                           //< 
#endif
} Print_Data;

#endif // PRINT_PRINT_DATA_DECL
