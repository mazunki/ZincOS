// a pc (or rather, qemu. lol)
const Platform = @import("../platform.zig").Platform;
const console = @import("pc/console.zig");

pub const platform: Platform = .{
    .console = .{
        .init = console.init,
        .write = console.write,
    },
};
