const os = @import("zincos");

// pub fn main() ?u8 {
//     os.io.println("hello kittens!", .{});
//     return 0;
// }

pub fn main(argv: []const []const u8) ?u8 {
    for (0.., argv) |i, arg|
      os.io.println("arg{d}: \"{s}\"", .{i, arg});
    return 0;
}
