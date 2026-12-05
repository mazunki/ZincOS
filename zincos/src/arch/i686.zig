// i686 (x86 in 32-bit protected mode)
const Arch = @import("../arch.zig").Arch;
const boot = @import("i686/boot.zig");

pub const arch: Arch = .{
    .start = boot.start,
    .init = init,
};

// gdt, idt and friends go here
fn init() void {}
