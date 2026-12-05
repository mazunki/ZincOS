// the cpu the kernel is built for

const builtin = @import("builtin");

pub const Arch = struct {
    // where the loader jumps to; main.zig exports it as _start
    start: fn () callconv(.naked) noreturn,

    // cpu setup: gdt, idt and friends
    init: fn () void,

    // immediately kill the machine
    halt: fn () void,

    // shut down the machine cleanly
    shutdown: fn (?usize) void,
};

const impl: Arch = switch (builtin.cpu.arch) {
    .x86 => @import("arch/i686.zig").arch,
    else => @compileError("unsupported architecture: " ++ @tagName(builtin.cpu.arch)),
};

pub const start = impl.start;
pub const init = impl.init;
pub const halt = impl.halt;
pub const shutdown = impl.shutdown;
