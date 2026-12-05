// line editing for the shell: everything between the prompt and enter
const std = @import("std");
const os = @import("zincos");
const console = os.io;

// reads one line with emacs-style editing
// returns once enter is pressed, or null on ^D on an empty line
//
//   ^A ^E  start, end of line              ^B ^F  ← →  one character left, right
//   ^W     delete word before the cursor   ^U  ^K      delete everything before, after the cursor
//   backspace, ^D, delete            the character before, under the cursor
//
// only prints characters and \x08 (one left), so it should work on vga as well as serial
// (note that on qemu, ^A is the escape key by default)
pub fn read(buf: []u8) ?[]u8 {
    var line: Line = .{ .buf = buf };
    while (true) {
        switch (readByte()) {
            '\r', '\n' => {
                line.moveTo(line.len);
                console.write("\n");
                return buf[0..line.len];
            },
            0x01 => line.moveTo(0), // ^A
            0x05 => line.moveTo(line.len), // ^E
            0x02 => line.moveTo(line.pos -| 1), // ^B
            0x06 => line.moveTo(@min(line.pos + 1, line.len)), // ^F
            0x04 => { // ^D: end of input on an empty line, else delete under the cursor
                if (line.len == 0) {
                    console.write("\n");
                    return null;
                }
                line.delete(line.pos, @min(line.pos + 1, line.len));
            },
            0x7f, 0x08 => line.delete(line.pos -| 1, line.pos), // backspace, ^H
            0x17 => line.delete(line.wordStart(), line.pos), // ^W
            0x15 => line.delete(0, line.pos), // ^U
            0x0b => line.delete(line.pos, line.len), // ^K
            0x1b => line.escape(), // arrows and friends
            else => |byte| if (byte >= ' ' and byte <= '~') line.insert(byte),
        }
    }
}

const Line = struct {
    buf: []u8,
    len: usize = 0,
    // where the cursor is, from 0 to len
    pos: usize = 0,

    fn insert(line: *Line, byte: u8) void {
        if (line.len == line.buf.len) return;
        std.mem.copyBackwards(u8, line.buf[line.pos + 1 .. line.len + 1], line.buf[line.pos..line.len]);
        line.buf[line.pos] = byte;
        line.len += 1;
        // redraw from the new character on, then come back to just after it
        console.write(line.buf[line.pos..line.len]);
        line.pos += 1;
        left(line.len - line.pos);
    }

    // removes buf[from..to] and leaves the cursor at from
    fn delete(line: *Line, from: usize, to: usize) void {
        if (from == to) return;
        line.moveTo(from);
        const gone = to - from;
        std.mem.copyForwards(u8, line.buf[from .. line.len - gone], line.buf[to..line.len]);
        line.len -= gone;

        // redraw the rest, blank out what's left over from before, and come back
        console.write(line.buf[from..line.len]);
        for (0..gone) |_| console.write_byte(' ');

        left(line.len - from + gone);
    }

    fn moveTo(line: *Line, target: usize) void {
        if (target < line.pos) {
            left(line.pos - target);
        } else {
            // vga doesn't understand "one right"
            console.write(line.buf[line.pos..target]);
        }
        line.pos = target;
    }

    // marker for ^W
    fn wordStart(line: Line) usize {
        var i = line.pos;
        while (i > 0 and line.buf[i - 1] == ' ') i -= 1;
        while (i > 0 and line.buf[i - 1] != ' ') i -= 1;
        return i;
    }

    // terminals send keys like the arrows as ESC [ <letter>
    fn escape(line: *Line) void {
        if (readByte() != '[') return;
        switch (readByte()) {
            'D' => line.moveTo(line.pos -| 1), // ←
            'C' => line.moveTo(@min(line.pos + 1, line.len)), // →
            'H' => line.moveTo(0), // home
            'F' => line.moveTo(line.len), // end
            '3' => if (readByte() == '~') line.delete(line.pos, @min(line.pos + 1, line.len)), // delete
            else => {},
        }
    }
};

fn readByte() u8 {
    while (true) {
        if (console.read_byte()) |byte| return byte;
    }
}

// move cursor leftwards
fn left(n: usize) void {
    for (0..n) |_| console.write_byte(0x08);
}
