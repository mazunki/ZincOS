const std = @import("std");

const arch = @import("arch.zig");
const console = @import("console.zig");

// the loader jumps to the target's entry point; nothing calls it from zig,
// so we export it here under the name the linker script expects
comptime {
    @export(&arch.start, .{ .name = "_start" });
}

pub fn kmain() callconv(.c) noreturn {
    arch.init();
    console.init();
    console.print("hello {s} kernel!\n", .{"zig"});

    while (true) {
        asm volatile ("hlt");
    }
}
