// entry and exit point for the kernel
// sets up stuff
const std = @import("std");

const arch = @import("arch");
const multiboot = @import("multiboot");
const zincos = @import("zincos");

const console = @import("console");

const banner =
    \\ _____  _                  ___   ____    /\_/\
    \\|__  / (_) _ __    ___    / _ \ / ___|  ( o.o )
    \\  / /  | || '_ \  / __|  | | | |\___ \   > ^ <  ~
    \\ / /_  | || | | || (__   | |_| | ___) | /     \ /
    \\/____| |_||_| |_| \___|   \___/ |____/  \_|_|_/
;

const MAX_ARGV = 32;
var argv_buf: [MAX_ARGV][]const u8 = undefined;
// the args themselves, without their quotes, so they can't point into cmdline
var arg_bytes: [1024]u8 = undefined;

// splits at spaces, like a shell: "a b" is one arg, and the quotes go away
// (tools/qemu quotes every arg, so spaces inside one survive the trip)
fn splitArgs(cmdline: []const u8) []const []const u8 {
    var argc: usize = 0;
    var used: usize = 0;
    var i: usize = 0;
    while (true) {
        while (i < cmdline.len and cmdline[i] == ' ') i += 1;
        if (i == cmdline.len) break;

        if (argc == argv_buf.len) {
            console.warn("more than {d} args, ignoring the rest", .{argv_buf.len});
            break;
        }

        const start = used;
        var quoted = false;
        while (i < cmdline.len and (quoted or cmdline[i] != ' ')) : (i += 1) {
            if (cmdline[i] == '"') {
                quoted = !quoted;
                continue;
            }
            if (used == arg_bytes.len) {
                console.warn("command line longer than {d} bytes, ignoring the rest", .{arg_bytes.len});
                return argv_buf[0..argc];
            }
            arg_bytes[used] = cmdline[i];
            used += 1;
        }
        argv_buf[argc] = arg_bytes[start..used];
        argc += 1;
    }

    return argv_buf[0..argc];
}

pub fn init(magic: u32, info: *const multiboot.Info) zincos.KernelInfo {
    if (magic != multiboot.bootloader_magic) {
        console.warn("not started by a multiboot loader", .{});
    }

    const cmdline_p: [*:0]const u8 = @ptrFromInt(info.cmdline);
    const cmdline = std.mem.span(cmdline_p);

    var kinfo: zincos.KernelInfo = .{
        .cmdline = cmdline,
        .argv = splitArgs(cmdline),
    };

    arch.init();
    console.init();

    console.println("", .{});
    console.println("{s}", .{banner});
    console.println("", .{});

    kinfo = kinfo;
    return kinfo;
}
