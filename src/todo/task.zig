const std = @import("std");

pub const Task = struct {
    buffer: []u8,
    allocator: std.mem.Allocator,

    pub fn init(text: []const u8, allocator: std.mem.Allocator) !Task {
        const buffer = try allocator.alloc(u8, text.len);
        @memcpy(buffer, text);
        return .{ .buffer = buffer, .allocator = allocator };
    }

    pub fn deinit(self: *Task) void {
        self.allocator.free(self.buffer);
    }
};
