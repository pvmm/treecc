#pragma once
#include "../../types/core.h"

#ifndef M_EXPTBL
#define M_EXPTBL 0xFCC1
#endif
#ifndef g_EXPTBL
#define g_EXPTBL ((volatile const u8*)M_EXPTBL)
#endif

#ifndef M_SLTSL
#define M_SLTSL 0xFFFF
#endif
#ifndef g_SLTSL
#define g_SLTSL (*(volatile u8*)M_SLTSL)
#endif
