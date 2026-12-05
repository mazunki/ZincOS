// 32-bit entry
// loaded by a multiboot 1 loader (e.g. protected mode, no paging)
const root = @import("root");
const multiboot = @import("multiboot");

export const mb_header linksection(".multiboot") = multiboot.Header.init(.{
    .align_modules = true,
    .memory_info = true,
});

var stack_bytes: [16 * 1024]u8 align(16) linksection(".bss") = undefined;

pub fn start() callconv(.naked) noreturn {
    asm volatile (
        // set up the stack
        \\ movl %[stack_top], %%esp
        \\ movl %%esp, %%ebp

        // pass args (ebx=info, eax=magic)
        \\ pushl %%ebx
        \\ pushl %%eax
        \\ call %[kmain:P]
        :
        : [stack_top] "i" (stack_bytes[stack_bytes.len..].ptr),
          [kmain] "X" (&root.kmain),
    );
}
