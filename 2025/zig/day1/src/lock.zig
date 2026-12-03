const std = @import("std");

pub const Direction = enum { left, right };

pub const LockError = error{
    InvalidDirection,
    MissingAmount,
    InvalidAmount,
};

pub const Lock = struct {
    maxDial: u32,
    currentPosition: u32,
    zeroLandingCount: u32,

    pub fn init(maxDial: u32, start: u32) Lock {
        std.debug.assert(maxDial > 0);
        return .{
            .maxDial = maxDial,
            .currentPosition = start % maxDial,
            .zeroLandingCount = 0,
        };
    }

    pub fn rotate(self: *Lock, direction: Direction, amount: u32) void {
        if (amount == 0 or self.maxDial == 1) return;

        const amount_i64: i64 = @intCast(amount);
        const signedAmount: i64 = switch (direction) {
            .right => amount_i64,
            .left => -amount_i64,
        };

        const current_pos: i64 = @intCast(self.currentPosition);
        const next = current_pos + signedAmount;
        self.currentPosition = self.wrap(next);
        if (self.currentPosition == 0) self.zeroLandingCount += 1;
    }

    pub fn current(self: Lock) u32 {
        return self.currentPosition;
    }

    pub fn zeroHits(self: Lock) u32 {
        return self.zeroLandingCount;
    }

    pub fn applyInstruction(self: *Lock, instruction: []const u8) LockError!void {
        const trimmed = std.mem.trim(u8, instruction, " \t\r\n");
        if (trimmed.len == 0) return;

        const dir = switch (trimmed[0]) {
            'L' => Direction.left,
            'R' => Direction.right,
            else => return error.InvalidDirection,
        };

        if (trimmed.len == 1) return error.MissingAmount;

        const amount = std.fmt.parseUnsigned(u32, trimmed[1..], 10) catch {
            return error.InvalidAmount;
        };

        self.rotate(dir, amount);
    }

    pub fn applyInstructions(self: *Lock, instructions: []const u8) LockError!void {
        var it = std.mem.splitScalar(u8, instructions, '\n');
        while (it.next()) |line| {
            const sanitized = std.mem.trimRight(u8, line, "\r");
            try self.applyInstruction(sanitized);
        }
    }

    fn wrap(self: Lock, value: i64) u32 {
        const modulus: i64 = @intCast(self.maxDial);
        var reduced = @rem(value, modulus);
        if (reduced < 0) reduced += modulus;
        const result: u32 = @intCast(reduced);
        return result;
    }
};

test "basic rotation wraps correctly" {
    var combo = Lock.init(10, 5);
    combo.rotate(.right, 3);
    try std.testing.expectEqual(@as(u32, 8), combo.current());

    combo.rotate(.left, 5);
    try std.testing.expectEqual(@as(u32, 3), combo.current());
    try std.testing.expectEqual(@as(u32, 0), combo.zeroHits());
}

test "applying instruction text" {
    var combo = Lock.init(10, 0);
    try combo.applyInstructions("R3\nL1\nR12");
    try std.testing.expectEqual(@as(u32, 4), combo.current());
}

test "count zero landings" {
    var combo = Lock.init(10, 0);
    combo.rotate(.right, 10);
    combo.rotate(.left, 10);
    combo.rotate(.right, 5);
    combo.rotate(.left, 5);
    try std.testing.expectEqual(@as(u32, 3), combo.zeroHits());
}
