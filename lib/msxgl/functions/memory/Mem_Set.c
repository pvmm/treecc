// Function: Mem_Set
// Fill a memory block with a given value (minimal size: 2)
void Mem_Set(u8 val, void* dest, u16 size) __NAKED // Stack: 4 bytes
{
	val;	// A
	dest;	// DE
	size;	// SP[2]

	__asm
	push	de
	pop		hl
	ld		(hl), a
	inc		de
	// Get parameters
	pop		iy							// 16 cc (return address)
	pop		bc							// 11 cc (retrieve size) | stack adjusted
#if (MEM_USE_VALIDATOR)
	// Skip if size < 2
	ld		a, b
	or		a, c
	jp		z, mem_fill_end
	dec		bc
	ld		a, b
	or		a, c
	jp		z, mem_fill_end
#else
	dec		bc
#endif
	// Do fill
	ldir								// 23/18 cc
mem_fill_end:
	jp		(iy)						// 10 cc
	__endasm;
}
