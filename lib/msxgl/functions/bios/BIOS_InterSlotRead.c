// Function: BIOS_InterSlotRead
// Header: bios.h
// Source: bios.c

// Function: BIOS_InterSlotRead
// Reads the value of an address in another slot.
// Wrapper for RDSLT routine.
u8 BIOS_InterSlotRead(u8 slot, u16 addr) __NAKED
{
	slot; // A
	addr; // DE

	__asm
		ex		de, hl
		call	0x000C ; R_RDSLT
		ei
		ret
	__endasm;
}
