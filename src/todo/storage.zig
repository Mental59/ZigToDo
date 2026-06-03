const std = @import("std");
const Task = @import("task.zig").Task;

pub const Storage = struct {
    file: ?std.Io.File = null,

    pub fn deinit(self: *Storage, io: std.Io) void {
        if (self.file) |file| {
            file.close(io);
        }
    }

    pub fn listTasks(self: *Storage, io: std.Io, allocator: std.mem.Allocator) !std.ArrayList(Task) {
        const file = try self.getFile(io);
        return try readTasksFromFile(file, io, allocator);
    }

    pub fn appendTask(self: *Storage, io: std.Io, text: []const u8) !void {
        const file = try self.getFile(io);
        const file_length = try file.length(io);

        var write_buffer: [1024]u8 = undefined;

        var writer = file.writer(io, &write_buffer);
        try writer.seekTo(file_length);

        try writer.interface.writeAll(text);
        try writer.interface.writeAll("\n");
        try writer.interface.flush();
    }

    pub fn removeTask(self: *Storage, io: std.Io, index: u32) !void {
        const file = try self.getFile(io);

        var tasks = try readTasksFromFile(file, io, std.heap.page_allocator);
        defer {
            for (tasks.items) |*task| {
                task.deinit();
            }
            tasks.deinit(std.heap.page_allocator);
        }

        var write_buffer: [1024]u8 = undefined;

        try file.setLength(io, 0);

        var writer = file.writer(io, &write_buffer);
        try writer.seekTo(0);

        for (tasks.items, 0..tasks.items.len) |task, i| {
            if (i != index) {
                try writer.interface.writeAll(task.buffer);
                try writer.interface.writeAll("\n");
            }
        }

        try writer.flush();
    }

    pub fn removeAll(self: *Storage, io: std.Io) !void {
        const file = try self.getFile(io);
        try file.setLength(io, 0);
    }

    fn getFile(self: *Storage, io: std.Io) !std.Io.File {
        if (self.file) |file| {
            return file;
        } else {
            const file = try std.Io.Dir.cwd().createFile(io, "storage", .{ .read = true, .truncate = false });
            self.file = file;
            return file;
        }
    }

    fn readTasksFromFile(file: std.Io.File, io: std.Io, allocator: std.mem.Allocator) !std.ArrayList(Task) {
        var read_buffer: [4096]u8 = undefined;

        var reader = file.reader(io, &read_buffer);
        try reader.seekTo(0);

        var tasks: std.ArrayList(Task) = try .initCapacity(allocator, 64);

        while (true) {
            const line = reader.interface.takeDelimiterInclusive('\n') catch |err| switch (err) {
                error.EndOfStream => break,
                else => return err,
            };
            try tasks.append(allocator, try .init(line[0 .. line.len - 1], allocator));
        }

        return tasks;
    }
};
