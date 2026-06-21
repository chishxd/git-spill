const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io: std.Io = init.io;

    const alloc: std.mem.Allocator = init.arena.allocator();

    const argv: []const []const u8 = &[_][]const u8{ "git", "log", "--pretty=format:%h|%an|%at|%s" };
    const result: std.process.RunResult = try std.process.run(alloc, io, .{ .argv = argv });

    defer alloc.free(result.stdout);
    defer alloc.free(result.stderr);

    switch (result.term) {
        .exited => |code| {
            if (code == 0) {
                var lines = std.mem.splitScalar(u8, result.stdout, '\n');
                var commit_idx: usize = 0;

                while (lines.next()) |line| {
                    if (line.len == 0) {
                        continue;
                    }

                    var fields = std.mem.splitScalar(u8, line, '|');

                    const hash = fields.next() orelse "unknown";
                    const author = fields.next() orelse "unknown";
                    const timestamp = fields.next() orelse "unknown";
                    const message = fields.next() orelse "unknown";

                    std.debug.print("Commit [{d}]:\n Hash: {s}\n Authot: {s}\n Time: {s}\n Msg: {s}\n", .{ commit_idx, hash, author, timestamp, message });
                    commit_idx += 1;
                }
            } else {
                std.debug.print("Git exited with error code {d}:\n{s}", .{ code, result.stderr });
            }
        },
        else => {
            std.debug.print("Git process terminated unexpectedly.\n", .{});
        },
    }
}
