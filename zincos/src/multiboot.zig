// multiboot 1: https://www.gnu.org/software/grub/manual/multiboot/multiboot.html
// started from https://wiki.osdev.org/Zig_Bare_Bones#src/main.zig

pub const header_magic = 0x1BADB002;

// what the loader leaves in eax, next to the info pointer in ebx
pub const bootloader_magic = 0x2BADB002;

pub const Header = extern struct {
    // what we ask of the loader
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

    magic:    u32   = header_magic,
    flags:    Flags,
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

// https://www.gnu.org/software/grub/manual/multiboot/multiboot.html#Boot-information-format
pub const Info = extern struct {
    // which of the fields below the loader filled in (rest is junk)
    pub const Flags = packed struct(u32) {
        memory:           bool, // mem_lower, mem_upper
        boot_device:      bool,
        cmdline:          bool,
        modules:          bool, // mods_count, mods_addr
        aout_symbols:     bool, // syms
        elf_symbols:      bool, // syms
        memory_map:       bool, // mmap_length, mmap_addr
        drives:           bool,
        config_table:     bool,
        boot_loader_name: bool,
        apm_table:        bool,
        vbe:              bool,
        framebuffer:      bool,
        _reserved:        u19,
    };

    flags:              Flags,

    // in KiB: below 1 MiB, and from 1 MiB up to the first hole
    mem_lower:          u32,
    mem_upper:          u32,

    boot_device:        u32,
    cmdline:            u32,

    mods_count:         u32,
    mods_addr:          u32,

    syms:               Symbols,

    mmap_length:        u32,
    mmap_addr:          u32,

    drives_length:      u32,
    drives_addr:        u32,

    config_table:       u32,
    boot_loader_name:   u32,
    apm_table:          u32,

    vbe:                Vbe,
    framebuffer:        Framebuffer,

    // symbol table of an a.out or elf kernel
    pub const Symbols = extern struct {
        _: [4]u32,
    };

    // vesa bios extensions
    pub const Vbe = extern struct {
        _: [4]u32,
    };

    // graphics framebuffer
    pub const Framebuffer = extern struct {
        _: [7]u32,
    };

    pub fn command_line(info: *const Info) ?[*:0]const u8 {
        if (!info.flags.cmdline) return null;
        return @ptrFromInt(info.cmdline);
    }

    pub fn modules(info: *const Info) ?[]const Module {
        if (!info.flags.modules) return null;
        const first: [*]const Module = @ptrFromInt(info.mods_addr);
        return first[0..info.mods_count];
    }

    pub fn memory_map(info: *const Info) ?MemoryMap {
        if (!info.flags.memory_map) return null;
        return .{
            .addr = info.mmap_addr,
            .end = info.mmap_addr + info.mmap_length };
    }
};

// a file the loader put in memory for us (e.g qemu -initrd)
pub const Module = extern struct {
    start:     u32,
    end:       u32,
    cmdline:   u32,
    _reserved: u32,

    pub fn bytes(module: Module) []const u8 {
        const first: [*]const u8 = @ptrFromInt(module.start);
        return first[0 .. module.end - module.start];
    }

    pub fn command_line(module: Module) [*:0]const u8 {
        return @ptrFromInt(module.cmdline);
    }
};

pub const MemoryRegion = extern struct {
    pub const Type = enum(u32) {
        available        = 1,
        reserved         = 2,
        acpi_reclaimable = 3,
        acpi_nvs         = 4,
        bad              = 5,
        _,
    };

    // the size of the rest of this entry (doesn't count itself)
    size:   u32,
    base:   u64 align(4),
    length: u64 align(4),
    type:   Type,
};

pub const MemoryMap = struct {
    addr: usize,
    end:  usize,

    pub fn next(map: *MemoryMap) ?MemoryRegion {
        if (map.addr >= map.end) return null;

        const region: *align(1) const MemoryRegion = @ptrFromInt(map.addr);
        map.addr += @sizeOf(u32) + region.size;
        return region.*;
    }
};
