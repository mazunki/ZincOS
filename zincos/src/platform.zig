// the machine around the cpu: devices, buses, firmware
const builtin = @import("builtin");

pub const Platform = struct {
    console: Console,
};

pub const Console = struct {
    init: fn () void,
    write: fn (bytes: []const u8) void,
};

const impl: Platform = switch (builtin.cpu.arch) {
    .x86, .x86_64 => @import("platform/pc.zig").platform,
    else => @compileError("no platform for architecture: " ++ @tagName(builtin.cpu.arch)),
};

pub const console = impl.console;
