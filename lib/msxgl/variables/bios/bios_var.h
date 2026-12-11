#pragma once
#include "../../types/core.h"

// BIOS system variables
#ifndef M_CLIKSW
#define M_CLIKSW 0xF3DB
#endif

#ifndef g_CLIKSW
#define g_CLIKSW (*(volatile u8*)M_CLIKSW)
#endif
