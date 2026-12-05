// qemu's debug console
// bytes written to port 0xE9 come out of -debugcon
const port = @import("../port.zig");

pub fn write_byte(byte: u8) void {
    port.out8(0xE9, byte);
}

pub fn write(bytes: []const u8) void {
    for (bytes) |byte| write_byte(byte);
}

pub fn is_detected() bool {
    // work on bochs and qemu
    return port.in8(0xE9) == 0xE9;
}

pub fn init() void {
    // nothing to do
}
