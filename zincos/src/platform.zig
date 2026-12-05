// the machine around the cpu: devices, buses, firmware
const builtin = @import("builtin");

pub const Platform = struct {
    console: Console,

    // shut down the machine cleanly
    shutdown: fn (?u8) noreturn,

    // kill the machine now
    abort: fn () noreturn,
};

pub const Console = struct {
    init: fn () void,
    write: fn (bytes: []const u8) void,
    // fills the buffer with what has arrived so far, without waiting; returns the filled part
    read: fn (buf: []u8) []u8,
};

const impl: Platform = switch (builtin.cpu.arch) {
    .x86, .x86_64 => @import("platform/pc.zig").platform,
    else => @compileError("no platform for architecture: " ++ @tagName(builtin.cpu.arch)),
};

pub const console = impl.console;
pub const shutdown = impl.shutdown;
pub const abort = impl.abort;
