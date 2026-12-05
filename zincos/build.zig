const std = @import("std");

const Arch = enum {
    i686,

    fn target(arch: Arch, b: *std.Build) std.Build.ResolvedTarget {
        return switch (arch) {
            .i686 => b.resolveTargetQuery(.{
                .cpu_arch = .x86,
                .cpu_model = .{ .explicit = &std.Target.x86.cpu.i686 },
                .os_tag = .freestanding,
                .abi = .none,
            }),
        };
    }

    fn linkerScript(arch: Arch, b: *std.Build) std.Build.LazyPath {
        return switch (arch) {
            .i686 => b.path("src/arch/i686/linker.ld"),
        };
    }
};

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});
    const arch = b.option(Arch, "arch", "architecture to build for") orelse .i686;

    const multiboot = b.createModule(.{
        .root_source_file = b.path("src/multiboot.zig"),
    });

    const kernel = b.addExecutable(.{
        .name = "zincos",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = arch.target(b),
            .optimize = optimize,
            .code_model = .kernel,
            .imports = &.{
                .{ .name = "multiboot", .module = multiboot },
            },
        }),
        .use_lld = true,
    });
    kernel.setLinkerScript(arch.linkerScript(b));
    b.installArtifact(kernel);

    // zls runs this on save to report compile errors
    b.step("check", "check for compile errors").dependOn(&kernel.step);

    const run = std.Build.Step.Run.create(b, "qemu");
    run.addFileArg(b.path("tools/qemu"));
    run.addArtifactArg(kernel);
    run.addPassthruArgs();
    run.stdio = .inherit;

    b.step("run-qemu", "boot the kernel in qemu").dependOn(&run.step);
}
