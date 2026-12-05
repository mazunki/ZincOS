const os = @import("zincos");

pub fn main() ?u8 {
    os.io.println("hello kittens!", .{});
    return 0;
}
