const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const min = init.minimal;
    const alloc = init.arena.allocator();

    const args = try min.args.toSlice(alloc);

    for (args, 0..) |arg, i| {
        std.log.info("arg[{d}]: {s}", .{ i, arg });
    }
}
