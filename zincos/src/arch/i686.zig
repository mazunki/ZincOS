// i686 (x86 in 32-bit protected mode)
const Arch = @import("../arch.zig").Arch;
const boot = @import("i686/boot.zig");

pub const arch: Arch = .{
    .start = boot.start,
    .init = init,
    .halt = halt,
};

// gdt, idt and friends go here
fn init() void {}

fn halt() noreturn {
    while (true) {
        asm volatile ("cli; hlt;");
    }
}
