// a shell over the console, as a program on the zincos kernel
const shell = @import("shell.zig");

pub fn main() ?u8 {
    return shell.run_until_exit();
}
