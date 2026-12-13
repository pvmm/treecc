#pragma once
#ifndef __MSXGL_CORE_TYPES__
#define __MSXGL_CORE_TYPES__

#include <stdarg.h>
#include <stdint.h>
#include <stdbool.h>

#ifndef NULL
#define NULL ((void*)0)
#endif

#ifndef TRUE
#define TRUE						(1)
#endif
#ifndef FALSE
#define FALSE						(0)
#endif

#define TOGGLE(a)					(a) = !(a)
#define IS_TRUE(a)					((a) != FALSE)
#define IS_FALSE(a)					((a) == FALSE)

typedef uint8_t u8;
typedef const int8_t c8;
typedef int8_t i8;
typedef uint16_t u16;
typedef int i16;
typedef int32_t i32;
typedef uint32_t u32;

typedef void (*callback)(void);

#ifndef __FASTCALL
#define __FASTCALL					__z88dk_fastcall
#endif
#ifndef __PRESERVES
#define __PRESERVES					__preserves_regs
#endif
#ifndef __NAKED
#define __NAKED						__naked
#endif

#define MACRO_MERGE(a, b)			a##b
#define HASH #
#define numberof(tab)				(sizeof(tab) / sizeof(tab[0]))
#define loop(a, b)					for (u8 a = 0; a < (b); ++a)
#define loopx(a)					for (u8 MACRO_MERGE(i,__LINE__) = 0; MACRO_MERGE(i,__LINE__) < a; ++MACRO_MERGE(i,__LINE__))
#define loop16(a, b)				for (u16 a = 0; a < (b); ++a)
#define loopx16(a)					for (u16 MACRO_MERGE(i,__LINE__) = 0; MACRO_MERGE(i,__LINE__) < a; ++MACRO_MERGE(i,__LINE__))

#endif // __MSXGL_CORE_TYPES__
