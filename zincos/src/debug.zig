const std = @import("std");

const console = @import("console");
const arch = @import("arch");

pub fn todo(src: std.builtin.SourceLocation, args: anytype) void {
    _ = src;
    _ = args;
}

pub fn oh_no(msg: []const u8, first_trace_addr: ?usize) noreturn {
    if (first_trace_addr) |addr| {
        console.print("OH NO! error at addr=0x{x}: {s}\n", .{addr, msg});
    } else {
        console.print("OH NO! {s}\n", .{msg});
    }

    arch.halt();
}
