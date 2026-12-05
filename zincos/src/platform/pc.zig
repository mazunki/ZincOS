// a pc (or rather, qemu. lol)
const Platform = @import("../platform.zig").Platform;
const console = @import("pc/console.zig");
const arch = @import("arch");

pub const platform: Platform = .{
    .console = .{
        .init = console.init,
        .write = console.write,
        .read = console.read,
    },
    .shutdown = shutdown,
    .abort = abort,
};

fn qemu_shutdown(return_code: ?u8) void {
    // qemu isa-debug-exit
    const code: u32 = @intCast(return_code orelse 0);
    asm volatile ("outl %[code], %[port]"
        :
        : [code] "{eax}" (code+1),
          [port] "{dx}" (@as(u16, 0xf4)),
    );

}

fn acpi_shutdown() void {
    // exits as status 0
    asm volatile ("outw %[value], %[port]"
        :
        : [value] "{ax}" (@as(u16, 0x2000)),
          [port] "{dx}" (@as(u16, 0x604)),
    );
}

fn shutdown(return_code: ?u8) noreturn {
    // try shit until something works
    qemu_shutdown(return_code);
    acpi_shutdown();
    arch.halt();
}

fn abort() noreturn {
    qemu_shutdown(3);
    arch.halt();
}
