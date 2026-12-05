// the shell's commands
const std = @import("std");
const os = @import("zincos");
const console = os.io;

const Command = enum {
    help,
    echo,
    exit,
    q,
    panic,

    fn usage(command: Command) []const u8 {
        return switch (command) {
            .help => "help: list the commands",
            .echo => "echo <words>: print the words",
            .exit => "exit [code]: stop the kernel, with code 0 by default",
            .panic => "panic the kernel",
            .q => "q [code]: same as exit",
        };
    }
};

const Words = std.mem.TokenIterator(u8, .scalar);

// an exit code means the shell should stop
pub fn execute(input: []const u8) ?u8 {
    var words = std.mem.tokenizeScalar(u8, input, ' ');
    const word = words.next() orelse return null;

    const command = std.meta.stringToEnum(Command, word) orelse {
        console.eprintln("unknown command: {s}", .{word});
        return null;
    };

    return switch (command) {
        .q => execute_exit(&words),
        // every other command runs the function named execute_<command>
        inline else => |c| @field(@This(), "execute_" ++ @tagName(c))(&words),
    };
}

fn execute_help(_: *Words) ?u8 {
    for (std.enums.values(Command)) |c| console.println("{s}", .{c.usage()});
    return null;
}

fn execute_echo(words: *Words) ?u8 {
    console.println("{s}", .{words.rest()});
    return null;
}

fn execute_exit(words: *Words) ?u8 {
    const arg = words.next() orelse return 0;
    return std.fmt.parseInt(u8, arg, 10) catch {
        console.eprintln("exit: not a code from 0 to 255: {s}", .{arg});
        return null;
    };
}

fn execute_panic(msg: *Words) ?u8 {  // noreturn
    console.println("we about to do some crime hehe", .{});
    console.println("message was: \"{s}\"", .{msg.buffer});
    var v: u8 = 255;
    v += 1;
    console.print("PANIC FAILED: you should not see this!", .{});
    return null;
}
