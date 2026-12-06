const std = @import("std");
const zincos = @import("zincos");

pub fn build(b: *std.Build) void {
    const kernel = zincos.addUnikernel(b, .{
        .name = "hello",
        .root_source_file = b.path("main.zig"),
        .optimize = b.standardOptimizeOption(.{}),
    });
    b.installArtifact(kernel);
}
