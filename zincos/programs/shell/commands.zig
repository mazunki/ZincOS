const std = @import("std");
const os = @import("zincos");

const Argv: []const u8;
const Return: ?u8;

const usage = .{
    .help = "help: list the commands",
    .echo = "echo <words>: print the words",
    .exit = "exit [code]: stop the kernel, with code 0 by default",
    .q = "q [code]: same as exit",
    .panic = "panic: panic the kernel",
};

pub fn help(_: Argv) Return {
    inline for (comptime std.meta.declarations(@This())) |name| {
        os.io.println("{s}", .{@field(usage, name)});
    }
    return null;
}

pub fn echo(argv: Argv) Return {
    os.io.println("{s}", .{argv});
    return null;
}

pub fn exit(argv: Argv) Return {
    if (argv.len == 0) return 0;
    return std.fmt.parseInt(u8, argv, 10) catch {
        os.io.eprintln("exit: not a code from 0 to 255: {s}", .{argv});
        return null;
    };
}

pub const q = exit;

pub fn panic(argv: Argv) Return { // noreturn
    os.io.println("we about to do some crime hehe", .{});
    os.io.println("message was: \"{s}\"", .{argv});
    var v: u8 = 255;
    v += 1;
    os.io.print("PANIC FAILED: you should not see this!", .{});
    return null;
}

comptime {
    for (std.meta.declarations(@This())) |name| {
        if (!@hasField(@TypeOf(usage), name)) {
            @compileError("command '" ++ name ++ "' has no usage line");
        }
    }
}
