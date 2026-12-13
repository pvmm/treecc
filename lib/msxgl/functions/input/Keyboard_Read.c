// Function: Keyboard_Read
// Header: keyboard.h

// Function: Keyboard_Read
// Read keyboard matrix row.
//
// Parameters:
//   row - Matrix row to read
//
// Return:
//   Row state bitmask (bit=0: pressed)
u8 Keyboard_Read(u8 row) __NAKED __FASTCALL __PRESERVES(b, c, d, e, h, iyl, iyh)
{
	row; // L

__asm
	in		a, (0xAA)
	and		#0xF0					// only change bits 0-3
	or		l						// take row number from L
	out		(0xAA), a
	in		a, (0xA9)				// read row into A
	ld		l, a

	ret
__endasm;
}
