const std = @import("std");

const arch = @import("arch");
const console = @import("console");
const platform = @import("platform");
const multiboot = @import("multiboot");

const debug = @import("debug");
const shell = @import("shell.zig");

// the loader jumps to the target's entry point; nothing calls it from zig,
// so we export it here under the name the linker script expects
comptime {
    @export(&arch.start, .{ .name = "_start" });
}

pub const panic = std.debug.FullPanic(debug.oh_no);

pub fn kmain(magic: u32, info: *const multiboot.Info) callconv(.c) noreturn {
    if (magic != multiboot.bootloader_magic) {
        console.warn("not started by a multiboot loader", .{});
    }
    _ = info;

    init();
    console.println("hello {s} kernel!", .{"zig"});

    const ret = main();
    platform.shutdown(ret);

    console.warn("oh no! you shouldn't be seeing this");
}

fn init() void {
    arch.init();
    console.init();
}

fn main() ?u8 {
    return shell.run_until_exit();
}
