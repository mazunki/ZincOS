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

const Layers = struct {
    multiboot: *std.Build.Module,
    platform: *std.Build.Module,
    console: *std.Build.Module,
    arch: *std.Build.Module,
    debug: *std.Build.Module,
    zincos: *std.Build.Module,

    fn create(b: *std.Build) Layers {
        const layers: Layers = .{
            .multiboot = b.createModule(.{ .root_source_file = b.path("src/multiboot.zig") }),
            .platform = b.createModule(.{ .root_source_file = b.path("src/platform.zig") }),
            .console = b.createModule(.{ .root_source_file = b.path("src/console.zig") }),
            .arch = b.createModule(.{ .root_source_file = b.path("src/arch.zig") }),
            .debug = b.createModule(.{ .root_source_file = b.path("src/debug.zig") }),
            .zincos = b.createModule(.{ .root_source_file = b.path("src/zincos.zig") }),
        };

        layers.console.addImport("platform", layers.platform);
        layers.platform.addImport("arch", layers.arch);
        layers.arch.addImport("multiboot", layers.multiboot);
        layers.debug.addImport("console", layers.console);
        layers.debug.addImport("platform", layers.platform);
        layers.zincos.addImport("console", layers.console);

        return layers;
    }
};

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});
    const arch = b.option(Arch, "arch", "architecture to build for") orelse .i686;
    const program_option = b.option([]const u8, "program", "directory with the program's main.zig");

    const program_dir: std.Build.LazyPath = if (program_option) |dir| .{ .cwd_relative = dir } else b.path("programs/shell");
    const program = std.fs.path.basename(program_dir.getDisplayName());

    const layers = Layers.create(b);

    const program_module = b.createModule(.{
        .root_source_file = program_dir.path(b, "main.zig"),
        .imports = &.{.{ .name = "zincos", .module = layers.zincos }},
    });

    const kernel = b.addExecutable(.{
        .name = b.fmt("zincos-{s}", .{program}),
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = arch.target(b),
            .optimize = optimize,
            .imports = &.{
                .{ .name = "arch", .module = layers.arch },
                .{ .name = "console", .module = layers.console },
                .{ .name = "platform", .module = layers.platform },
                .{ .name = "debug", .module = layers.debug },
                .{ .name = "multiboot", .module = layers.multiboot },
                .{ .name = "program", .module = program_module },
                .{ .name = "zincos", .module = layers.zincos },
            },
        }),
        .use_lld = true,
    });
    kernel.setLinkerScript(arch.linkerScript(b));
    b.installArtifact(kernel);

    b.step("unikernel", "build the kernel with its program").dependOn(&b.addInstallArtifact(kernel, .{}).step);

    // zls runs this on save to report compile errors
    b.step("check", "check for compile errors").dependOn(&kernel.step);

    const run = std.Build.Step.Run.create(b, "qemu");
    run.addFileArg(b.path("tools/qemu"));
    run.addArtifactArg(kernel);
    run.addPassthruArgs();
    run.stdio = .inherit;

    b.step("run-qemu", "boot the kernel in qemu").dependOn(&run.step);
}
