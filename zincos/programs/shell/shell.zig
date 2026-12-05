// runs a line as a command; the commands themselves are in commands.zig
const std = @import("std");
const os = @import("zincos");
const console = os.io;

const commands = @import("commands.zig");
const Command = std.meta.DeclEnum(commands);

// an exit code means the shell should stop
pub fn execute(input: []const u8) ?u8 {
    var words = std.mem.tokenizeScalar(u8, input, ' ');
    const word = words.next() orelse return null;

    const command = std.meta.stringToEnum(Command, word) orelse {
        console.eprintln("unknown command: {s}", .{word});
        return null;
    };

    const argv = std.mem.trim(u8, words.rest(), " ");
    return switch (command) {
        inline else => |c| @field(commands, @tagName(c))(argv),
    };
}
