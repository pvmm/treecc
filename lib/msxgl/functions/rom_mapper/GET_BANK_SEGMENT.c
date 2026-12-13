// Function: GET_BANK_SEGMENT
// Header: rom_mapper.h

// Function: GET_BANK_SEGMENT
// Get the current segment of the given bank.
//
// Parameters:
//   b - Bank number to get (0-5, depending on the mapper)
//
// Return:
//   Segment selected in this bank
u16 GET_BANK_SEGMENT(u8 b) { return g_Bank0Segment[b]; }
