// a shell over the console, as a program on the zincos kernel
const std = @import("std");
const os = @import("zincos");
const console = os.io;

const shell = @import("shell.zig");
const readline = @import("readline.zig");

const prompt = "> ";

pub fn main(info: os.KernelInfo) ?u8 {
    shell.kernel_info = info;
    var line: [128]u8 = undefined;
    while (true) {
        console.write(prompt);
        const input = readline.read(&line) orelse return 0;
        if (shell.execute(std.mem.trim(u8, input, " "))) |code|
            return code;
    }
}
