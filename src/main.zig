const std = @import("std");
const Storage = @import("todo/storage.zig").Storage;
const Task = @import("todo/task.zig").Task;

pub fn main(init: std.process.Init.Minimal) !void {
    var threaded: std.Io.Threaded = .init(std.heap.page_allocator, .{});
    defer threaded.deinit();

    const io = threaded.io();

    var arena: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena.deinit();

    var storage: Storage = .{};
    defer storage.deinit(io);

    const args = try init.args.toSlice(arena.allocator());
    if (args.len <= 1) {
        @panic("Invalid command");
    }

    const command = args[1];

    if (std.mem.eql(u8, command, "add")) {
        if (args.len <= 2) {
            @panic("Invalid add command");
        }

        try storage.appendTask(io, args[2]);

        return;
    }

    if (std.mem.eql(u8, command, "list")) {
        var tasks = try storage.listTasks(io, std.heap.page_allocator);
        defer {
            for (tasks.items) |*task| {
                task.deinit();
            }
            tasks.deinit(std.heap.page_allocator);
        }

        for (tasks.items, 1..tasks.items.len + 1) |*task, i| {
            std.debug.print("{}. {s}\n", .{ i, task.buffer });
        }

        return;
    }

    if (std.mem.eql(u8, command, "done")) {
        if (args.len <= 2) {
            @panic("Invalid done command");
        }

        if (std.mem.eql(u8, args[2], "all")) {
            try storage.removeAll(io);
            return;
        }

        const index = try std.fmt.parseInt(u32, args[2], 10);
        if (index <= 0) {
            @panic("Invalid task index");
        }

        try storage.removeTask(io, index - 1);

        return;
    }
}
