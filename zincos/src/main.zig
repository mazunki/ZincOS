// wrapper around the unikernel, bootstrapping the kernel and other state
const std = @import("std");

const arch = @import("arch");
const platform = @import("platform");
const multiboot = @import("multiboot");
const debug = @import("debug");

const kernel = @import("kernel.zig");

// the program to run, from programs/<name>/main.zig
const program = @import("program");

// the loader jumps to the target's entry point; nothing calls it from zig,
// so we export it here under the name the linker script expects
comptime {
    @export(&arch.start, .{ .name = "_start" });
}

pub const panic = std.debug.FullPanic(debug.oh_no);

// boot.zig calls this once the stack is set up
pub fn kmain(magic: u32, info: *const multiboot.Info) callconv(.c) noreturn {
    kernel.init(magic, info);

    const ret = program.main();

    platform.shutdown(ret);
}
