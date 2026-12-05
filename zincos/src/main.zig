const std = @import("std");

const arch = @import("arch.zig");
const console = @import("console.zig");

// the loader jumps to the target's entry point; nothing calls it from zig,
// so we export it here under the name the linker script expects
comptime {
    @export(&arch.start, .{ .name = "_start" });
}

pub fn oh_no(msg: []const u8, first_trace_addr: ?usize) noreturn {
    if (first_trace_addr) |addr| {
        console.print("OH NO! error at addr=0x{d}: {s}\n", .{addr, msg});
    } else {
        console.print("OH NO! {s}\n", .{msg});
    }

    while (true) asm volatile ("cli; hlt;");
}
pub const panic = std.debug.FullPanic(oh_no);

pub fn kmain() callconv(.c) noreturn {
    arch.init();
    console.init();

    console.print("hello {s} kernel!\n", .{"zig"});
    while (true) {
        asm volatile ("hlt");
    }
}
