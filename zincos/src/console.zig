// all kernel output goes through here, and is sent to all the sinks.
// the sinks belong to the platform, see platform/*/console.zig
const std = @import("std");
const platform = @import("platform");

pub fn init() void {
    platform.console.init();
}

pub fn write(bytes: []const u8) void {
    platform.console.write(bytes);
}

pub fn write_byte(byte: u8) void {
    write(&.{byte});
}

// fills buf with what has arrived so far, without waiting; returns the filled part
pub fn read(buf: []u8) []u8 {
    return platform.console.read(buf);
}

// a received byte, or null if nothing has arrived
pub fn read_byte() ?u8 {
    var buf: [1]u8 = undefined;
    const got = read(&buf);
    return if (got.len == 1) got[0] else null;
}

// unbuffered (for now, anywyay)
// maybe consider buffering if/when we split error output from stdout
var writer: std.Io.Writer = .{
    .vtable = &.{ .drain = drain },
    .buffer = &.{},
};

// error output
// reuses sinks of standard output, must be unbuffered (or maybe go elsewhere)
var err_writer: std.Io.Writer = .{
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

pub fn println(comptime fmt: []const u8, args: anytype) void {
    writer.print(fmt ++ "\n", args) catch {};
}

pub fn eprint(comptime fmt: []const u8, args: anytype) void {
    err_writer.print(fmt, args) catch {};
}

pub fn eprintln(comptime fmt: []const u8, args: anytype) void {
    err_writer.print("[error] " ++ fmt ++ "\n", args) catch {};
}

pub fn warn(comptime fmt: []const u8, args: anytype) void {
    err_writer.print("[warning] " ++ fmt ++ "\n", args) catch {};
}
