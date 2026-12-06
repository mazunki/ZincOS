// a consistent interface for the kernel or something idk

pub const io = @import("console");

pub const KernelInfo = struct {
    cmdline: []const u8,
    argv: []const []const u8,
};
