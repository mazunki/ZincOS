const std = @import("std");

const console = @import("console");
const platform = @import("platform");

pub fn todo(src: std.builtin.SourceLocation, args: anytype) void {
    _ = src;
    _ = args;
}

const panic_soft_limit = 3;
const panic_hard_limit = 8;
var panic_count: u8 = 0;
pub fn oh_no(msg: []const u8, first_trace_addr: ?usize) noreturn {
    panic_count += 1;
    if (panic_count >= panic_hard_limit) {
        platform.abort();  // even shutting down causes a panic!
    }
    if (panic_count >= panic_soft_limit) {
        platform.shutdown(2);  // panic during panic... stop printing
    }

    if (first_trace_addr) |addr| {
        console.eprintln("OH NO! error at addr=0x{x}: {s}", .{addr, msg});
    } else {
        console.eprintln("OH NO! {s}", .{msg});
    }

    platform.shutdown(1);
}
