// a tiny line-based shell over the console
const std = @import("std");
const os = @import("zincos");
const console = os.io;

const prompt = "> ";

pub fn run_until_exit() u8 {
    var line: [128]u8 = undefined;
    while (true) {
        console.write(prompt);
        // ^D on an empty line: end of input, like exit
        const input = readLine(&line) orelse return 0;
        if (execute(std.mem.trim(u8, input, " "))) |code|
            return code;
    }
}

const Command = enum {
    help,
    echo,
    exit,
    q,
    panic,

    fn usage(command: Command) []const u8 {
        return switch (command) {
            .help => "help: list the commands",
            .echo => "echo <words>: print the words",
            .exit => "exit [code]: stop the kernel, with code 0 by default",
            .panic => "panic the kernel",
            .q => "q [code]: same as exit",
        };
    }
};

const Words = std.mem.TokenIterator(u8, .scalar);

// an exit code means the shell should stop
fn execute(input: []const u8) ?u8 {
    var words = std.mem.tokenizeScalar(u8, input, ' ');
    const word = words.next() orelse return null;

    const command = std.meta.stringToEnum(Command, word) orelse {
        console.eprintln("unknown command: {s}", .{word});
        return null;
    };

    return switch (command) {
        .q => execute_exit(&words),
        // every other command runs the function named execute_<command>
        inline else => |c| @field(@This(), "execute_" ++ @tagName(c))(&words),
    };
}

fn execute_help(_: *Words) ?u8 {
    for (std.enums.values(Command)) |c| console.println("{s}", .{c.usage()});
    return null;
}

fn execute_echo(words: *Words) ?u8 {
    console.println("{s}", .{words.rest()});
    return null;
}

fn execute_exit(words: *Words) ?u8 {
    const arg = words.next() orelse return 0;
    return std.fmt.parseInt(u8, arg, 10) catch {
        console.eprintln("exit: not a code from 0 to 255: {s}", .{arg});
        return null;
    };
}

fn execute_panic(msg: *Words) ?u8 {  // noreturn
    console.println("we about to do some crime hehe", .{});
    console.println("message was: \"{s}\"", .{msg.buffer});
    var v: u8 = 255;
    v += 1;
    console.print("PANIC FAILED: you should not see this!", .{});
    return null;
}


// reads one line with emacs-style editing
// returns once enter is pressed, or null on ^D on an empty line
//
//   ^A ^E  start, end of line              ^B ^F  ← →  one character left, right
//   ^W     delete word before the cursor   ^U  ^K      delete everything before, after the cursor
//   backspace, ^D, delete            the character before, under the cursor
//
// only prints characters and \x08 (one left), so it should work on vga as well as serial
// (note that on qemu, ^A is the escape key by default)
fn readLine(buf: []u8) ?[]u8 {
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
