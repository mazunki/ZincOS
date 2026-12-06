const std = @import("std");
const qemu = @import("qemu");

const usage =
    \\usage: zincos <command> [options] <kernel.elf> [kernel args...]
    \\
    \\commands:
    \\  qemu    boot the kernel, with its serial console in this terminal
    \\  debug   like qemu, but paused until a debugger attaches on :1234
    \\  gdb     attach gdb to a kernel started with debug
    \\
    \\options for qemu and debug:
    \\  --display <backend>   a qemu display for vga screen (e.g. gtk)
    \\  --logs <dir>          debugcon.log output (default: ${{kernel}}/../logs/)
    \\
;

const Command = enum { qemu, debug, gdb, help };

const Boot = struct {
    display: []const u8 = "none",
    logs: ?[]const u8 = null,
    kernel: []const u8,
    kernel_args: []const []const u8,
};

pub fn main(init: std.process.Init) !u8 {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);

    if (args.len < 2) return fail(usage, .{});
    const command = std.meta.stringToEnum(Command, args[1]) orelse
        return fail("unknown command: {s}\n\n" ++ usage, .{args[1]});

    switch (command) {
        .help => {
            std.debug.print(usage, .{});
            return 0;
        },
        .gdb => {
            if (args.len != 3) return fail(usage, .{});
            return gdb(init.io, args[2]);
        },
        .qemu, .debug => {
            const boot = parseBoot(args[2..]) orelse return 2;
            return run(init.io, arena, boot, command == .debug);
        },
    }
}

fn fail(comptime fmt: []const u8, args: anytype) u8 {
    std.debug.print(fmt, args);
    return 2;
}

fn parseBoot(args: []const [:0]const u8) ?Boot {
    var boot: Boot = .{ .kernel = undefined, .kernel_args = undefined };
    var i: usize = 0;
    while (i < args.len and std.mem.startsWith(u8, args[i], "--")) : (i += 2) {
        if (i + 1 == args.len) {
            _ = fail("{s} needs a value\n", .{args[i]});
            return null;
        }
        const value = args[i + 1];
        if (std.mem.eql(u8, args[i], "--display")) {
            boot.display = value;
        } else if (std.mem.eql(u8, args[i], "--logs")) {
            boot.logs = value;
        } else {
            _ = fail("unknown option: {s}\n\n" ++ usage, .{args[i]});
            return null;
        }
    }
    if (i == args.len) {
        _ = fail(usage, .{});
        return null;
    }
    boot.kernel = args[i];
    boot.kernel_args = args[i + 1 ..];
    return boot;
}

fn run(io: std.Io, arena: std.mem.Allocator, boot: Boot, debug: bool) !u8 {
    const logs = boot.logs orelse
        try std.fs.path.join(arena, &.{ std.fs.path.dirname(boot.kernel) orelse ".", "..", "logs" });
    try std.Io.Dir.cwd().createDirPath(io, logs);

    // `-append` passes exactly one string, it doesn't do any argument splitting
    var cmdline: std.ArrayList(u8) = .empty;
    for (boot.kernel_args, 0..) |arg, i| {
        if (i > 0) try cmdline.append(arena, ' ');
        try cmdline.print(arena, "\"{s}\"", .{arg});
    }

    var argv: std.ArrayList([]const u8) = .empty;
    try argv.appendSlice(arena, &.{
        "qemu-system-i386",
        "-M",         "pc",
        "-m",         "128M",
        "-no-reboot",
        "-serial",    "mon:stdio",
        "-echr",      "0x1d", // the escape key becomes ^]
        "-display",   boot.display,
        "-debugcon",  try std.fmt.allocPrint(arena, "file:{s}/debugcon.log", .{logs}),
        "-device",    try std.fmt.allocPrint(arena, "isa-debug-exit,iobase=0x{x},iosize=4", .{qemu.debug_exit.port}),
        "-kernel",    boot.kernel,
        "-append",    cmdline.items,
    });
    if (debug) {
        try argv.appendSlice(arena, &.{ "-s", "-S" });
        std.debug.print("+> waiting for a debugger on :1234 (zincos gdb {s})\n", .{boot.kernel});
    }

    var child = try std.process.spawn(io, .{ .argv = argv.items });
    const status = switch (try child.wait(io)) {
        .exited => |status| status,
        else => |term| {
            std.debug.print("+> qemu stopped: {any}\n", .{term});
            return 1;
        },
    };

    if (qemu.debug_exit.decode(status)) |code| {
        std.debug.print("+> kernel exited with {d}\n", .{code});
        return code;
    }
    if (status == 1) {
        std.debug.print("+> qemu failed\n", .{});
    } else {
        std.debug.print("+> qemu exited with {d}\n", .{status});
    }
    return status;
}

fn gdb(io: std.Io, kernel: []const u8) u8 {
    const err = std.process.replace(io, .{ .argv = &.{
        "gdb",           "-q",           kernel,
        "-ex",           "target remote :1234",
        "-ex",           "break main.kmain",
        "-ex",           "continue",
    } });
    return fail("gdb: {s}\n", .{@errorName(err)});
}
