// Function: SET_BANK_SEGMENT
// Header: rom_mapper.h

// Function: SET_BANK_SEGMENT
// Set the current segment of the given bank.
//
// Parameters:
//   b - Bank number to set (0-5, depending on the mapper)
//   s - Segment to select in this bank
void SET_BANK_SEGMENT(u8 b, u16 s)
{
	g_Bank0Segment[b] = s;
	if (b == 0)			Poke16(ADDR_BANK_0, s);
	else if (b == 1)	Poke16(ADDR_BANK_1, s);
	else if (b == 2)	Poke16(ADDR_BANK_2, s);
	else if (b == 3)	Poke16(ADDR_BANK_3, s);
	else if (b == 4)	Poke16(ADDR_BANK_4, s);
	else if (b == 5)	Poke16(ADDR_BANK_5, s);
}
