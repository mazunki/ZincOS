const std = @import("std");
const os = @import("zincos");
const shell = @import("shell.zig");

const Progname = []const u8;
const Args = []const []const u8;
const Return = ?u8;

const usage = .{
    .help = "help: list the commands",
    .echo = "echo <words>: print the words",
    .exit = "exit [code]: stop the kernel, with code 0 by default",
    .q = "q [code]: same as exit",
    .panic = "panic: panic the kernel",
    .cmdline = "cmdline: print the kernel's arguments",
};

pub fn help(_: Progname, _: Args) Return {
    inline for (comptime std.meta.declarations(@This())) |name| {
        os.io.println("{s}", .{@field(usage, name)});
    }
    return null;
}

pub fn echo(_: Progname, args: Args) Return {
    for (args, 0..) |arg, i| {
        if (i > 0) os.io.print(" ", .{});
        os.io.print("{s}", .{arg});
    }
    os.io.println("", .{});
    return null;
}

pub fn exit(prog: Progname, args: Args) Return {
    if (args.len == 0) return 0;
    return std.fmt.parseInt(u8, args[0], 10) catch {
        os.io.eprintln("{s}: not a code from 0 to 255: {s}", .{ prog, args[0] });
        return null;
    };
}

pub const q = exit;

pub fn panic(_: Progname, args: Args) Return { // noreturn
    os.io.println("we about to do some crime hehe", .{});
    os.io.println("message was: \"{s}\"", .{if (args.len > 0) args[0] else ""});
    var v: u8 = 255;
    v += 1;
    os.io.print("PANIC FAILED: you should not see this!", .{});
    return null;
}

pub fn cmdline(_: Progname, _: Args) Return {
    for (0.., shell.kernel_info.argv) |i, arg|
        os.io.println("arg{d}: \"{s}\"", .{i, arg});
    return null;
}

comptime {
    for (std.meta.declarations(@This())) |name| {
        if (!@hasField(@TypeOf(usage), name)) {
            @compileError("command '" ++ name ++ "' has no usage line");
        }
    }
}
