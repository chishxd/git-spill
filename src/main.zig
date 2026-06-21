const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io: std.Io = init.io;

    const alloc: std.mem.Allocator = init.arena.allocator();

    const argv: []const []const u8 = &[_][]const u8{ "git", "log", "--oneline" };
    const result: std.process.RunResult = try std.process.run(alloc, io, .{ .argv = argv });

    defer alloc.free(result.stdout);
    defer alloc.free(result.stderr);

    switch (result.term) {
        .exited => |code| {
            if (code == 0) {
                std.debug.print("--- Git Spill stdout ---\n{s}", .{result.stdout});
            } else {
                std.debug.print("Git exited with error code {d}:\n{s}", .{ code, result.stderr });
            }
        },
        else => {
            std.debug.print("Git process terminated unexpectedly.\n", .{});
        },
    }
}
