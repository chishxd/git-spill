const std = @import("std");

const Commit = struct {
    hash: []const u8,
    author: []const u8,
    timestamp: i64,
    message: []const u8,
};

//Get Raw Git Logs
fn getRawCommitLogs(allocator: std.mem.Allocator, io: std.Io) ![]const u8 {
    const argv: []const []const u8 = &[_][]const u8{ "git", "log", "--pretty=format:%h|%an|%at|%s" };
    const result: std.process.RunResult = try std.process.run(allocator, io, .{ .argv = argv });

    errdefer allocator.free(result.stdout);
    defer allocator.free(result.stderr);

    switch (result.term) {
        .exited => |code| {
            if (code != 0) {
                std.debug.print("Git error dump: \n{s}", .{result.stderr});
                return error.GitCommandFailed;
            }
        },
        else => return error.GitProcessTerminated,
    }

    return result.stdout;
}

fn parseGitCommits(allocator: std.mem.Allocator, raw_logs: []const u8) ![]Commit {
    var commit_list: std.ArrayList(Commit) = .empty;
    errdefer commit_list.deinit(allocator);

    var lines = std.mem.splitScalar(u8, raw_logs, '\n');

    while (lines.next()) |line| {
        if (line.len == 0) {
            continue;
        }
        var fields = std.mem.splitScalar(u8, line, '|');

        const hash = fields.next() orelse "unknown";
        const author = fields.next() orelse "unknown";
        const timestamp_str = fields.next() orelse "unknown";
        const message = fields.next() orelse "unknown";

        const timestamp = std.fmt.parseInt(i64, timestamp_str, 10) catch 0;

        try commit_list.append(allocator, .{
            .hash = hash,
            .author = author,
            .timestamp = timestamp,
            .message = message,
        });
        return try commit_list.toOwnedSlice(allocator);
    }
}

//Crafting Achievements
fn spill(commits: []const Commit) void {
    std.debug.print("Spilled on total {d} commits.\n", .{commits.len});

    if (commits.len == 0) return;

    //Let's add a small example achievement for now

    var longest_commit: []const u8 = "";
    var novelist: []const u8 = "Nobody";

    for (commits) |commit| {
        if (commit.message.len > longest_commit.len) {
            longest_commit = commit.message;
            novelist = commit.author;
        }
    }

    std.debug.print("\n=== Achievements ===\n", .{});
    std.debug.print("*[The Novelist]* Earned by {s} with: \"{s}\" ({d} characters)\n", .{ novelist, longest_commit, longest_commit.len });

    //TODO: Add more achievements later

}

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
