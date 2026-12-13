// Function: Mem_Copy
// Copy a memory block from a source address to another
void Mem_Copy(const void* src, void* dest, u16 size) __NAKED // Stack: 4 bytes
{
	src;	// HL
	dest;	// DE
	size;	// SP[2]

	__asm
	// Get parameters
	pop		iy							// 16 cc (return address)
	pop		bc							// 11 cc (retrieve size) | stack adjusted
#if (MEM_USE_VALIDATOR)
	// Skip if size == 0
	ld		a, b
	or		a, c
	jp		z, mem_copy_end
#endif
	// Do copy
	ldir								// 23/18 cc
mem_copy_end:
	jp		(iy)						// 10 cc
	__endasm;
}
