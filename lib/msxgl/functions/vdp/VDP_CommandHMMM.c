// Function: VDP_CommandHMMM
// Header: vdp.h

// Function: VDP_CommandHMMM
// High speed move VRAM to VRAM. [MSX2/2+/TR]
//
// This function copies data from (sx,sy)-(sx+nx,sy+ny) to (dx,dy)-(dx+nx,dy+ny).
//
// Parameters:
//   sx - X coordinate of the source area
//   sy - Y coordinate of the source area
//   dx - X coordinate of the destination area
//   dy - Y coordinate of the destination area
//   nx - Width of the area
//   ny - Height of the area
void VDP_CommandHMMM(u16 sx, u16 sy, u16 dx, u16 dy, u16 nx, u16 ny)
{
	g_VDP_Command.SX = sx;
	g_VDP_Command.SY = sy;
	g_VDP_Command.DX = dx;
	g_VDP_Command.DY = dy;
	g_VDP_Command.NX = nx;
	g_VDP_Command.NY = ny;
	g_VDP_Command.ARG = 0;
	g_VDP_Command.CMD = VDP_CMD_HMMM;
	VDP_CommandSetupR32();
}
