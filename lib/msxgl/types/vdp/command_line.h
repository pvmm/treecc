#pragma once
#include "../core.h"

// VDP command: draw line (LINE)
void VDP_CommandLINE(u16 dx, u16 dy, u16 nx, u16 ny, u8 col, u8 arg, u8 op);
