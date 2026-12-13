#pragma once
#include "../core.h"

#ifndef P_PPI_SLOT
#define P_PPI_SLOT 0xA8
#endif

#ifndef P_VDP_DATA
#define P_VDP_DATA 0x98
#endif
#ifndef P_VDP_REG
#define P_VDP_REG  0x99
#endif
#ifndef P_VDP_ADDR
#define P_VDP_ADDR 0x99
#endif
#ifndef P_VDP_STAT
#define P_VDP_STAT 0x99
#endif
#ifndef P_VDP_PAL
#define P_VDP_PAL  0x9A
#endif
#ifndef P_VDP_IREG
#define P_VDP_IREG 0x9B
#endif

#ifdef __SDCC
__sfr __at(P_PPI_SLOT) io_PPI_Slot;
__sfr __at(P_VDP_DATA) io_VDP_Data;
__sfr __at(P_VDP_REG)  io_VDP_Reg;
__sfr __at(P_VDP_ADDR) io_VDP_Addr;
__sfr __at(P_VDP_STAT) io_VDP_Stat;
__sfr __at(P_VDP_PAL)  io_VDP_Pal;
__sfr __at(P_VDP_IREG) io_VDP_IReg;
#else
extern volatile u8 io_PPI_Slot;
extern volatile u8 io_VDP_Data;
extern volatile u8 io_VDP_Reg;
extern volatile u8 io_VDP_Addr;
extern volatile u8 io_VDP_Stat;
extern volatile u8 io_VDP_Pal;
extern volatile u8 io_VDP_IReg;
#endif
