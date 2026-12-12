#pragma once
#include "ei-di.h"
#include "port.h"

#ifndef OUTI
#define OUTI(_n)	\
	.rept _n-1		\
		outi		\
	.endm			\
	VDP_EI			\
	outi
#endif

#ifndef ASM_REG_WRITE_INC
#define ASM_REG_WRITE_INC(_addr, _reg, _count)		\
	__asm											\
		ld		a, HASH(_reg)						\
		VDP_DI										\
		out		(P_VDP_ADDR), a						\
		ld		a, HASH(VDP_REG(17))				\
		VDP_EI_DEF									\
		out		(P_VDP_ADDR), a						\
		ld		hl, HASH(_##_addr)					\
		ld		c, HASH(P_VDP_IREG)					\
		VDP_DI_DEF									\
		OUTI(_count) ; 'ei' included				\
	__endasm
#endif
