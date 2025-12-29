const std = @import("std");
const haga = @import("haga"); // See build.zig
const config = @import("config"); // See build.zig

pub fn main() !void {
    // Strict allocations.
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer {
        if (gpa.deinit() == .leak) @panic("SEPPUKU: Memory Leak Detected");
    }
    const allocator = gpa.allocator();

    // Smoke test.
    const test_doc =
        \\scope system {
        \\  must strategy "zfs-impermanence"
        \\}
    ;

    var parser = haga.Parser.init(allocator, test_doc);
    var manifest = try parser.parseManifest();
    defer manifest.deinit(allocator);

    const stdout = haga.sys.Writer.getStdOut(); // Fetch platform-appropriate STDOUT handle.
    try stdout.print("Kozane Disk Image Sealer [v{s}]\n", .{config.version});
    try stdout.print("Parser Verify: Found {d} statements.\n", .{manifest.statements.items.len});
}
