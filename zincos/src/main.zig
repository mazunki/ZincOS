const std = @import("std");

const console = @import("console.zig");
const multiboot = @import("multiboot.zig");

export const mb_header linksection(".multiboot") = multiboot.Header.init(.{
    .align_modules = true,
    .memory_info = true,
});

var stack_bytes: [16 * 1024]u8 align(16) linksection(".bss") = undefined;

export fn _start() callconv(.naked) noreturn {
    // set up the stack
    asm volatile (
        \\ movl %[stack_top], %%esp
        \\ movl %%esp, %%ebp
        \\ call %[kmain:P]
        :
        : [stack_top] "i" (stack_bytes[stack_bytes.len..].ptr),
          [kmain] "X" (&kmain),
    );
}

noinline fn kmain() callconv(.c) noreturn {
    console.init();
    console.print("hello {s} kernel!\n", .{"zig"});

    while (true) {
        asm volatile ("hlt");
    }
}
