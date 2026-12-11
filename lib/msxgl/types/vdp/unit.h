#ifndef VDP_UNIT_DECL
#define VDP_UNIT_DECL

#if (VDP_UNIT == VDP_UNIT_U8)
        #define UX                                              u8
        #define USX                                             i8
        #define UY                                              u8
        #define USY                                             i8
#elif (VDP_UNIT == VDP_UNIT_U16)
        #define UX                                              u16
        #define USX                                             i16
        #define UY                                              u16
        #define USY                                             i16
#elif (VDP_UNIT == VDP_UNIT_X16)
        #define UX                                              u16
        #define USX                                             i16
        #define UY                                              u8
        #define USY                                             i8
#elif (VDP_UNIT == VDP_UNIT_Y16)
        #define UX                                              u8
        #define USX                                             i8
        #define UY                                              u16
        #define USY                                             i16
#else
#error undefined unit types
#endif

#endif // VDP_UNIT_DECL
