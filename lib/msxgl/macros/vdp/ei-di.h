#pragma once
#include "../core.h"

// Handle interruptions disabling
#if (VDP_ISR_SAFE_MODE == VDP_ISR_SAFE_ALL)
        #define VDP_DI_ALL                              di
        #define VDP_EI_ALL                              ei
        #define VDP_DI_DEF
        #define VDP_EI_DEF
#elif (VDP_ISR_SAFE_MODE == VDP_ISR_SAFE_DEFAULT)
        #define VDP_DI_ALL
        #define VDP_EI_ALL
        #define VDP_DI_DEF                              di
        #define VDP_EI_DEF                              ei
#else // (VDP_ISR_SAFE_MODE == VDP_ISR_SAFE_NONE)
        #define VDP_DI_ALL
        #define VDP_EI_ALL
        #define VDP_DI_DEF
        #define VDP_EI_DEF
#endif

#if (VDP_ISR_SAFE_MODE == VDP_ISR_SAFE_NONE)
        #define VDP_DI
        #define VDP_EI
#else
        #define VDP_DI                                  di
        #define VDP_EI                                  ei
#endif

