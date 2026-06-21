const std = @import("std");

const Commit = struct {
    hash: []const u8,
    author: []const u8,
    timestamp: i64,
    message: []const u8,
};

//Get Raw Git Logs
fn getRawCommitLogs(allocator: std.mem.Allocator, io: std.Io) ![]const u8 {

    //Don't be afraid of this field... it's not so pretty to humans but pretty for parsing idea for regex
    //so as I was using \n as separator for different commits and | for different fields, i will just replace it with
    //%x1e for different commits and %x1f for different fields..
    //I am doing this because I would need to parse whole bodies of commit messages with newlines and maybe | too..
    //and the %s in old command only shows subject... not subject + body
    //so %h is hash, then %x1f(field) then %an for author name, another %x1f and simmilarly %at standing for timestamp for the commit
    //and finally, the B, raw body (unwrapped subject and body)... finally to mark end of this entry, we added %x1e
    const argv: []const []const u8 = &[_][]const u8{ "git", "log", "--pretty=format:%h%x1f%an%x1f%at%x1f%B%x1e" };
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

    var commits_iter = std.mem.splitScalar(u8, raw_logs, 0x1e);

    while (commits_iter.next()) |commit_block| {
        const trimmed = std.mem.trim(u8, commit_block, " \t\r\n");
        if (trimmed.len == 0) {
            continue;
        }
        var fields = std.mem.splitScalar(u8, trimmed, 0x1f);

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
    }

    return try commit_list.toOwnedSlice(allocator);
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
    std.debug.print("*[The Novelist]* Earned by {s} with:\n {s} ({d} characters)\n", .{ novelist, longest_commit, longest_commit.len });

    //TODO: Add more achievements later

}

pub fn main(init: std.process.Init) !void {
    const io: std.Io = init.io;

    const alloc: std.mem.Allocator = init.arena.allocator();

    const raw_logs = try getRawCommitLogs(alloc, io);
    defer alloc.free(raw_logs);

    const commits = try parseGitCommits(alloc, raw_logs);
    defer alloc.free(commits);

    spill(commits);
}
