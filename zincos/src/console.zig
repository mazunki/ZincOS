// all kernel output goes through here, and is sent to all the sinks.
// the sinks belong to the platform, see platform/*/console.zig
const std = @import("std");
const vga = @import("console/vga.zig");
const debugcon = @import("console/debugcon.zig");

pub fn init() void {
    vga.init();
}

pub fn write(bytes: []const u8) void {
    vga.printString(bytes);
    debugcon.write(bytes);
}

// unbuffered (for now, anywyay)
// maybe consider buffering if/when we split error output from stdout
var writer: std.Io.Writer = .{
    .vtable = &.{ .drain = drain },
    .buffer = &.{},
};

fn drain(w: *std.Io.Writer, data: []const []const u8, splat: usize) std.Io.Writer.Error!usize {
    write(w.buffered());
    w.end = 0;

    var written: usize = 0;
    for (data[0 .. data.len - 1]) |bytes| {
        write(bytes);
        written += bytes.len;
    }
    const pattern = data[data.len - 1];
    for (0..splat) |_| write(pattern);
    return written + pattern.len * splat;
}

pub fn print(comptime fmt: []const u8, args: anytype) void {
    writer.print(fmt, args) catch {};
}
