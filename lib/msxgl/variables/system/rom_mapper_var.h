#pragma once
#include "../../types/core.h"

// NEO-8 exposes six 8 KB banks. Keep the definitions overridable so the
// generated functions can follow a different mapper when one is configured.
#ifndef MAPPER_BANKS
#define MAPPER_BANKS 6
#endif

#ifndef ADDR_BANK_0
#define ADDR_BANK_0 0x5000
#endif
#ifndef ADDR_BANK_1
#define ADDR_BANK_1 0x5800
#endif
#ifndef ADDR_BANK_2
#define ADDR_BANK_2 0x6000
#endif
#ifndef ADDR_BANK_3
#define ADDR_BANK_3 0x6800
#endif
#ifndef ADDR_BANK_4
#define ADDR_BANK_4 0x7000
#endif
#ifndef ADDR_BANK_5
#define ADDR_BANK_5 0x7800
#endif

// Segment value backup, defined by the generated rom_mapper source.
extern u16 g_Bank0Segment[MAPPER_BANKS];
