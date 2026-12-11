#ifndef CORE_TYPES_DECL
#define CORE_TYPES_DECL

//
// core types
//

#include <stdarg.h>
#include <stdint.h>

typedef uint8_t u8;
typedef const int8_t c8;
typedef int8_t i8;
typedef uint16_t u16;
typedef int i16;
typedef int32_t i32;
typedef uint32_t u32;

// core.h
#define __FASTCALL					__z88dk_fastcall
#define __PRESERVES					__preserves_regs
#define __NAKED						__naked

#endif // CORE_TYPES_DECL
