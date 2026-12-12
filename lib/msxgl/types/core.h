#pragma once

#include <stdarg.h>
#include <stdint.h>
#include <stdbool.h>

// Boolean (MSXgl conventions)
#ifndef TRUE
#define TRUE						(1)
#endif
#ifndef FALSE
#define FALSE						(0)
#endif

#define TOGGLE(a)					(a) = !(a)
#define IS_TRUE(a)					((a) != FALSE)
#define IS_FALSE(a)					((a) == FALSE)

// Integer
typedef signed char					i8;
typedef unsigned char				u8;
typedef signed short				i16;
typedef unsigned short				u16;
typedef signed long					i32;
typedef unsigned long				u32;
typedef signed long long			i64;
typedef unsigned long long			u64;

// Float
typedef float						f32;

// Character
typedef unsigned char				c8;
typedef unsigned short				c16;

// Pointer
typedef void*						ptr;
#ifndef NULL
#define NULL						((void*)0)
#endif

// Functions
typedef void (*callback)(void);

// SDCC attributes / calling conventions
#ifndef __FASTCALL
#define __FASTCALL					__z88dk_fastcall
#endif
#ifndef __PRESERVES
#define __PRESERVES					__preserves_regs
#endif
#ifndef __NAKED
#define __NAKED						__naked
#endif

// Helper macros
#define MACRO_MERGE(a, b)			a##b
#define HASH #

#define numberof(tab)				(sizeof(tab) / sizeof(tab[0]))

#define loop(a, b)					for (u8 a = 0; a < (b); ++a)
#define loopx(a)					for (u8 MACRO_MERGE(i,__LINE__) = 0; MACRO_MERGE(i,__LINE__) < a; ++MACRO_MERGE(i,__LINE__))
#define loop16(a, b)				for (u16 a = 0; a < (b); ++a)
#define loopx16(a)					for (u16 MACRO_MERGE(i,__LINE__) = 0; MACRO_MERGE(i,__LINE__) < a; ++MACRO_MERGE(i,__LINE__))
