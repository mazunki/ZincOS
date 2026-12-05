// qemu's debug console
// bytes written to port 0xe9 come out of -debugcon
const port = @import("../port.zig");

pub fn write(bytes: []const u8) void {
    for (bytes) |byte| port.out8(0xe9, byte);
}
