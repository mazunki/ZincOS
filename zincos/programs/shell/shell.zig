// runs a line as a command; the commands themselves are in commands.zig
const std = @import("std");
const os = @import("zincos");
const console = os.io;

const commands = @import("commands.zig");
const Command = std.meta.DeclEnum(commands);

const max_args = 32;

// what the kernel was booted with, set by main
pub var kernel_info: os.KernelInfo = undefined;

// an exit code means the shell should stop
pub fn execute(input: []const u8) ?u8 {
    // argv[0] is the command name
    var argv_buf: [max_args][]const u8 = undefined;
    var argc: usize = 0;
    var words = std.mem.tokenizeScalar(u8, input, ' ');
    while (words.next()) |word| : (argc += 1) {
        if (argc == max_args) {
            console.eprintln("more than {d} args", .{max_args});
            return null;
        }
        argv_buf[argc] = word;
    }
    if (argc == 0) return null;
    const argv = argv_buf[0..argc];

    const command = std.meta.stringToEnum(Command, argv[0]) orelse {
        console.eprintln("unknown command: {s}", .{argv[0]});
        return null;
    };

    return switch (command) {
        inline else => |c| @field(commands, @tagName(c))(argv[0], argv[1..]),
    };
}
