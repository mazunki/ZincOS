const std = @import("std");

pub const Arch = enum {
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

pub const Unikernel = struct {
    name: []const u8,
    // the program's main.zig
    root_source_file: std.Build.LazyPath,
    optimize: std.builtin.OptimizeMode,
    arch: Arch = .i686,
};

// for a program's build.zig: the kernel, with the program linked in
pub fn addUnikernel(b: *std.Build, options: Unikernel) *std.Build.Step.Compile {
    return createUnikernel(b, b.dependencyFromBuildZig(@This(), .{}).builder, options);
}

// b is the program's build, zincos the kernel's own (it is the same one in this file's build())
fn createUnikernel(b: *std.Build, zincos: *std.Build, options: Unikernel) *std.Build.Step.Compile {
    const layers = Layers.create(zincos);

    const program = b.createModule(.{
        .root_source_file = options.root_source_file,
        .imports = &.{.{ .name = "zincos", .module = layers.zincos }},
    });

    const kernel = b.addExecutable(.{
        .name = b.fmt("zincos-{s}", .{options.name}),
        .root_module = b.createModule(.{
            .root_source_file = zincos.path("src/main.zig"),
            .target = options.arch.target(b),
            .optimize = options.optimize,
            .imports = &.{
                .{ .name = "arch", .module = layers.arch },
                .{ .name = "console", .module = layers.console },
                .{ .name = "platform", .module = layers.platform },
                .{ .name = "debug", .module = layers.debug },
                .{ .name = "multiboot", .module = layers.multiboot },
                .{ .name = "program", .module = program },
                .{ .name = "zincos", .module = layers.zincos },
            },
        }),
        .use_lld = true,
    });
    kernel.setLinkerScript(options.arch.linkerScript(zincos));
    return kernel;
}

pub fn build(b: *std.Build) void {
    const kernel = createUnikernel(b, b, .{
        .name = "hello",
        .root_source_file = b.path("../programs/hello/main.zig"),
        .optimize = b.standardOptimizeOption(.{}),
        .arch = b.option(Arch, "arch", "architecture to build for") orelse .i686,
    });

    // zls runs this on save to report compile errors
    b.step("check", "check for compile errors").dependOn(&kernel.step);
}
