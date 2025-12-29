const std = @import("std");
const builtin = @import("builtin");

pub fn build(b: *std.Build) void {
    // Strict version check (simplify when Zig's API stabilizes)
    const current = builtin.zig_version;
    const min_major = 0;
    const min_minor = 13;
    if (min_major == 0 and current.minor < min_minor) {
        @compileError(std.fmt.comptimePrint(
            "Kozane requires Zig {d}.{d}.0+, but found {d}.{d}.{d}",
            .{ min_major, min_minor, current.major, current.minor, current.patch }
        ));
    }

    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Resolve the "haga" dependency
    const haga_dep = b.dependency("haga", .{
        .target = target,
        .optimize = optimize,
    });
    const haga_mod = haga_dep.module("haga");

    // Build options "config"
    const version = comptime getVersion();
    const options = b.addOptions();
    options.addOption([]const u8, "version", version);

    // Define the "seal" executable
    const exe = b.addExecutable(.{
        .name = "seal",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/seal.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    // Link modules
    exe.root_module.addImport("haga", haga_mod);
    exe.root_module.addOptions("config", options);

    b.installArtifact(exe);
    addRunStep(b, exe);
    // addTestStep(b, target, optimize); (TODO)
}

// Not safe with random Internet files, but this .zon is trusted.
// Maybe someday there will be a nice API for this in Zig.
fn getVersion() []const u8 {
    const zon = @embedFile("build.zig.zon");
    const needle = ".version = \"";

    if (std.mem.indexOf(u8, zon, needle)) |idx| {
        const start = idx + needle.len;
        if (std.mem.indexOf(u8, zon[start..], "\"")) |end_offset| {
            return zon[start .. start + end_offset];
        }
    }
    @compileError("Could not extract \"version\" from build.zig.zon");
}

// Register "run" step
fn addRunStep(b: *std.Build, exe: *std.Build.Step.Compile) void {
    const run_cmd = b.addRunArtifact(exe);

    // Ensure the artifact is installed before running
    run_cmd.step.dependOn(b.getInstallStep());

    // Pass CLI args: `zig build run -- --help`
    if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    const run_step = b.step("run", "Seal a system manifest");
    run_step.dependOn(&run_cmd.step);
}
