#pragma once

#ifndef COMPRESS_USE_RLEP_DEFAULT
	#define COMPRESS_USE_RLEP_DEFAULT FALSE
#endif
#ifndef COMPRESS_USE_RLEP_FIXSIZE
	#define COMPRESS_USE_RLEP_FIXSIZE FALSE
#endif

#if (COMPRESS_USE_RLEP_DEFAULT)
	#define RLEP_DEFAULT_SET	u8 def = *src++;
	#define RLEP_DEFAULT_GET	def
#else
	#define RLEP_DEFAULT_SET
	#define RLEP_DEFAULT_GET	0
#endif

#if (COMPRESS_USE_RLEP_FIXSIZE)
	#define RLEP_FIXSIZE_PARAM	, u16 size
	#define RLEP_FIXSIZE_WHILE	while (((u16)dst - start) < size)
#else
	#define RLEP_FIXSIZE_PARAM
	#define RLEP_FIXSIZE_WHILE	while (*src != 0)
#endif
