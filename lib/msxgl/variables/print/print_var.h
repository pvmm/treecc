#pragma once
#include "../../types/print/print_data.h"

#if (PRINT_USE_MULTIFONT)
extern Print_Data* g_PrintData;
#define PRINT_DATA (*g_PrintData)
#else
extern Print_Data g_PrintData;
#define PRINT_DATA (g_PrintData)
#endif
