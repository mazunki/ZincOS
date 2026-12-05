// https://wiki.osdev.org/Zig_Bare_Bones#src/main.zig

pub const header_magic = 0x1BADB002;

pub const MB_FLAG_ALIGN = 1 << 0;
pub const MB_FLAG_MEMINFO = 1 << 1;
pub const FLAGS = MB_FLAG_ALIGN | MB_FLAG_MEMINFO;

pub const Flags = packed struct(u32) {
    align_modules:  bool = false, // bit 0
    memory_info:    bool = false, // bit 1
    video_mode:     bool = false, // bit 2
    _reserved0:     u13  = 0,     // bits 3-15
    address_fields: bool = false, // bit 16
    _reserved1:     u15  = 0,     // bits 17-31

    pub fn bits(flags: Flags) u32 {
        return @bitCast(flags);
    }
};

pub const Header = extern struct {
    magic: u32 = header_magic,
    flags: Flags,
    checksum: u32,

    pub fn init(flags: Flags) Header {
        const checksum = 0 -% (header_magic +% flags.bits());

        return .{
            .magic = header_magic,
            .flags = flags,
            .checksum = checksum,
        };
    }
};
