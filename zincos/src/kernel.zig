// entry and exit point for the kernel
// sets up stuff
const arch = @import("arch");
const multiboot = @import("multiboot");

const console = @import("console");

const banner =
    \\ _____  _                  ___   ____    /\_/\
    \\|__  / (_) _ __    ___    / _ \ / ___|  ( o.o )
    \\  / /  | || '_ \  / __|  | | | |\___ \   > ^ <  ~
    \\ / /_  | || | | || (__   | |_| | ___) | /     \ /
    \\/____| |_||_| |_| \___|   \___/ |____/  \_|_|_/
;

pub fn init(magic: u32, info: *const multiboot.Info) void {
    if (magic != multiboot.bootloader_magic) {
        console.warn("not started by a multiboot loader", .{});
    }
    _ = info;

    arch.init();
    console.init();

    console.println("", .{});
    console.println("{s}", .{banner});
    console.println("", .{});
}
