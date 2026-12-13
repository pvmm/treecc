// Function: VDP_CommandHMMV
// Header: vdp.h

// Function: VDP_CommandHMMV
// High speed move VDP to VRAM. [MSX2/2+/TR]
//
// This function fills a rectangular area (dx,dy)-(dx+nx,dy+ny) with the byte col.
//
// Parameters:
//   dx  - X coordinate of the destination area
//   dy  - Y coordinate of the destination area
//   nx  - Width of the area
//   ny  - Height of the area
//   col - Color data
void VDP_CommandHMMV(u16 dx, u16 dy, u16 nx, u16 ny, u8 col)
{
	g_VDP_Command.DX = dx;
	g_VDP_Command.DY = dy;
	g_VDP_Command.NX = nx;
	g_VDP_Command.NY = ny;
	g_VDP_Command.CLR = col;
	g_VDP_Command.ARG = 0;
	g_VDP_Command.CMD = VDP_CMD_HMMV;
	VDP_CommandSetupR36();
}
