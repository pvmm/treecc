#pragma once
#include "../core.h"

enum MSXMUSIC_DETECTION
{
	MSXMUSIC_NOTFOUND = 0,
	MSXMUSIC_INTERNAL = 1,
	MSXMUSIC_EXTERNAL = 2,
};

#define MSXMUSIC_REG_CTRL_1			0x20
#define MSXMUSIC_REG_RHYTHM			0x0E

#if (MSXMUSIC_USE_PAUSE)
extern bool g_MSXMusic_DoBackup;
#define MSXMUSIC_DOBACKUP(do) g_MSXMusic_DoBackup = (do)
#else
#define MSXMUSIC_DOBACKUP(do)
#endif

#define P_MSXMUSIC_INDEX			0x7C
#define P_MSXMUSIC_DATA				0x7D

#ifdef __SDCC
__sfr __at(P_MSXMUSIC_INDEX) io_MSXMusic_Reg;
__sfr __at(P_MSXMUSIC_DATA)  io_MSXMusic_Data;
#else
extern volatile u8 io_MSXMusic_Reg;
extern volatile u8 io_MSXMusic_Data;
#endif
