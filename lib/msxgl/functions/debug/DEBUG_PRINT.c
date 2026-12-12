void DEBUG_PRINT(const c8* format, ...)
{
#if (DEBUG_TOOL == DEBUG_OPENMSX_P)
    va_list args;
    va_start(args, format);
    u16 val = ((u16)args - sizeof(format));
	va_end(args);

	io_Debug_Mode = 1;
	io_Debug_Data = val & 0xFF; // low byte
	io_Debug_Data = val >> 8; // high byte
#else
	static c8 g_DebugBuffer[64];

	va_list args;
	va_start(args, format);
	String_FormatVA(g_DebugBuffer, format, args);
	va_end(args);

	DEBUG_LOG(g_DebugBuffer);
#endif
}
