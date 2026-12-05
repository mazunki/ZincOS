const Vga = @import("console/vga.zig");
const debugcon = @import("console/debugcon.zig");
const serial = @import("console/serial.zig");

var enabled: struct {
    vga: bool = true,
    debugcon: bool = false,
    serial: bool = true,  // we want some basic output to see errors before kernel initialization
} = .{};

var vga: Vga = undefined;

pub fn init() void {
    enabled.debugcon = debugcon.is_detected();
    enabled.serial = serial.init();
    if (enabled.vga) vga = .init();
}

pub fn write(bytes: []const u8) void {
    if (enabled.vga) vga.write(bytes);
    if (enabled.debugcon) debugcon.write(bytes);
    if (enabled.serial) serial.write(bytes);
}

pub fn read(buf: []u8) []u8 {
    // only serial can receive for now
    // the vga screen has no keyboard driver yet :(
    if (enabled.serial) return serial.read(buf);

    return buf[0..0];
}
