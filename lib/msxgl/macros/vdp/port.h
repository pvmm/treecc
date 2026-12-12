#pragma once

#define F_VDP_REG		0x80 // VDP register write port (bit 7=1 in second write)
#define F_VDP_VRAM		0x00 // VRAM address register (bit 7=0 in second write)
#define F_VDP_WRIT		0x40 // bit 6: read/write access (1=write)
#define F_VDP_READ		0x00 // bit 6: read/write access (0=read)

#define F_VDP_AII		0x80 // bit 7: Disable indirect access register auto-increment

#define VDP_REG(reg)		(F_VDP_REG | reg)
