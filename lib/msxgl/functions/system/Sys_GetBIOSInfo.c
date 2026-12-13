// Function: Sys_GetBIOSInfo
// Header: system.h
// Source: system.c

// Function: Sys_GetBIOSInfo
// Get BIOS information (ROM version byte)
//
// Return:
//   The BIOS ROM version (0=MSX1, 1=MSX2, 2=MSX2+, 3=Turbo-R)
inline u8 Sys_GetBIOSInfo() { return *((volatile u8*)0x002D); }
