const std = @import("std");

const arch = @import("arch");
const console = @import("console");
const platform = @import("platform");
const debug = @import("debug");
const shell = @import("shell.zig");

// the loader jumps to the target's entry point; nothing calls it from zig,
// so we export it here under the name the linker script expects
comptime {
    @export(&arch.start, .{ .name = "_start" });
}

pub const panic = std.debug.FullPanic(debug.oh_no);

pub fn kmain() callconv(.c) noreturn {
    arch.init();
    console.init();

    console.print("hello {s} kernel!\n", .{"zig"});

    platform.shutdown(shell.run_until_exit());
    console.print("oh no! you shouldn't be seeing this");
}
