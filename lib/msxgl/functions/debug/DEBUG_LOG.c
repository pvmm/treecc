void DEBUG_LOG(const c8* msg)
{
#if (DEBUG_TOOL == DEBUG_OPENMSX_P)
	DEBUG_PRINT("%s", msg);
#else
	io_Debug_Mode = DEBUG_MODE_MULTI|DEBUG_MULTI_ASCII; // Multi byte ASCII mode
	while (*msg)
		io_Debug_Data = *msg++;
#endif
}
