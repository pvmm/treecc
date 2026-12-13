#pragma once
#include "../../types/core.h"

// BIOS system variables
#ifndef M_CLIKSW
#define M_CLIKSW 0xF3DB
#endif

#ifndef g_CLIKSW
#define g_CLIKSW (*(volatile u8*)M_CLIKSW)
#endif

#ifndef M_JIFFY
#define M_JIFFY 0xFC9E
#endif

#ifndef g_JIFFY
#define g_JIFFY (*(volatile u16*)M_JIFFY)
#endif

#ifndef R_CGTABL
#define R_CGTABL 0x0004
#endif

#ifndef g_CGTABL
#define g_CGTABL (*(const u16*)R_CGTABL)
#endif
