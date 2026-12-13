#pragma once
#include "../../types/core.h"

#ifndef SLOT_NOTFOUND
#define SLOT_NOTFOUND 0xFF
#endif

extern u8 g_MSXMusic_RegBackup[16];
extern u8 g_MSXMusic_ChanKey[9];
extern u8 g_MSXMusic_ChanTrig[9];
extern u8 g_MSXMusic_ChanRhythm;
extern u8 g_MSXMusic_ChanRhyTrig;
extern u8 g_MSXMusic_SlotId;

extern const c8 g_MSXMusic_Ident[];

#if (MSXMUSIC_USE_PAUSE)
extern bool g_MSXMusic_DoBackup;
#endif
