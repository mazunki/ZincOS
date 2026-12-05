const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});

    const x86 = b.resolveTargetQuery(.{
        .cpu_arch = .x86,
        .cpu_model = .{.explicit = &std.Target.x86.cpu.i686},
        .os_tag = .freestanding,
        .abi = .none,
    });

    const kernel = b.addExecutable(.{
        .name = "zincos",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = x86,
            .optimize = optimize,
            .code_model = .kernel,
        }),
        .use_lld = true,
    });
    kernel.setLinkerScript(b.path("src/linker.ld"));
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
