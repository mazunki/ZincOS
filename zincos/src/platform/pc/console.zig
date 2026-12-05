const vga = @import("console/vga.zig");
const debugcon = @import("console/debugcon.zig");

pub fn init() void {
    vga.init();
}

pub fn write(bytes: []const u8) void {
    vga.printString(bytes);
    debugcon.write(bytes);
}
