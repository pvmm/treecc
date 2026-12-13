// Function: Keyboard_IsKeyPressed
// Header: keyboard.h

// Function: Keyboard_IsKeyPressed
// Check if a given keyboard key is pressed.
//
// Parameters:
//   key - The key ID to check
//
// Return:
//   TRUE if key is pressed
bool Keyboard_IsKeyPressed(u8 key)
{
#if (INPUT_USE_KEYBOARD_BUFFER)
	return (g_InputBufferNew[((key) & 0x0F)] & (u8)(1 << ((key) >> 4))) == 0;
#else
	return (Keyboard_Read(((key) & 0x0F)) & (u8)(1 << ((key) >> 4))) == 0;
#endif
}
