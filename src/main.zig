const std = @import("std");

const Commit = struct {
    hash: []const u8,
    author: []const u8,
    timestamp: i64,
    message: []const u8,
};

const AuthorStats = struct {
    commit_count: usize = 0,
    late_night_commits: usize = 0,
    weekend_commits: usize = 0,
    total_message_len: usize = 0,
    longest_message_len: usize = 0,
    longest_message: []const u8 = "",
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

fn createAuthorHashMap(allocator: std.mem.Allocator, commits: []const Commit) !std.StringHashMap(AuthorStats) {
    var author_map: std.StringHashMap(AuthorStats) = .init(allocator);
    errdefer author_map.deinit();

    if (commits.len == 0) return author_map;

    for (commits) |commit| {
        const epoch_seconds = std.time.epoch.EpochSeconds{ .secs = @intCast(commit.timestamp) };

        const days_secs = epoch_seconds.getDaySeconds();
        const hours = days_secs.getHoursIntoDay();

        const epoch_day: std.time.epoch.EpochDay = epoch_seconds.getEpochDay();
        const day_of_week = @mod(epoch_day.day + 4, 7);

        const gop = try author_map.getOrPut(commit.author);
        if (!gop.found_existing) {
            gop.value_ptr.* = .{};
        }

        const stats = gop.value_ptr;
        stats.commit_count += 1;
        stats.total_message_len += commit.message.len;

        if (commit.message.len > stats.longest_message_len) {
            stats.longest_message_len = commit.message.len;
            stats.longest_message = commit.message;
        }
        if (hours >= 0 and hours <= 4) {
            stats.late_night_commits += 1;
        }

        if (day_of_week == 6 or day_of_week == 0) {
            stats.weekend_commits += 1;
        }
    }

    return author_map;
}

//Crafting Achievements
fn spill(author_map: std.StringHashMap(AuthorStats)) !void {
    // We will evalute the hashmap now.. yeah ik I should refactor it.. But atleast I could get something working right now..
    // refactoring zig is less painful than Rust

    var mvp_name: []const u8 = "Nobody";
    var max_count: usize = 0;

    var vampire_name: []const u8 = "Nobody";
    var max_night_count: usize = 0;

    var weeknd_name: []const u8 = "Nobody";
    var max_weeknd: usize = 0;

    var novelist_name: []const u8 = "Nobody";
    var longest_msg: []const u8 = "";

    var iterator = author_map.iterator();
    while (iterator.next()) |entry| {
        const author = entry.key_ptr.*;
        const stats = entry.value_ptr.*;

        if (stats.commit_count > max_count) {
            max_count = stats.commit_count;
            mvp_name = author;
        }

        if (stats.late_night_commits > max_night_count) {
            max_night_count = stats.late_night_commits;
            vampire_name = author;
        }

        if (stats.weekend_commits > max_weeknd) {
            max_weeknd = stats.weekend_commits;
            weeknd_name = author;
        }

        if (stats.longest_message.len > longest_msg.len) {
            longest_msg = stats.longest_message;
            novelist_name = author;
        }
    }

    std.debug.print(
        \\
        \\ REPO AWARDS
        \\──────────────────────────────────────────────────
        \\  MVP             : {s} ({d} commits)
        \\  Vampire         : {s} ({d} late-night commits)
        \\  Weekend Warrior : {s} ({d} weekend commits)
        \\  Novelist        : {s} ({d} chars longest message)
        \\
        \\
    , .{
        mvp_name,      max_count,
        vampire_name,  max_night_count,
        weeknd_name,   max_weeknd,
        novelist_name, longest_msg.len,
    });
}

pub fn main(init: std.process.Init) !void {
    const io: std.Io = init.io;

    const alloc: std.mem.Allocator = init.arena.allocator();

    const raw_logs = try getRawCommitLogs(alloc, io);
    defer alloc.free(raw_logs);

    const commits = try parseGitCommits(alloc, raw_logs);
    defer alloc.free(commits);

    var author_map = try createAuthorHashMap(alloc, commits);
    defer author_map.deinit();
    try spill(author_map);
}
