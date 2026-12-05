// a tiny line-based shell over the console
const std = @import("std");
const console = @import("console");

const prompt = "> ";

// runs until the user types exit (or q); returns the exit code
pub fn run() u8 {
    var line: [128]u8 = undefined;
    while (true) {
        console.write(prompt);
        const input = readLine(&line);
        if (execute(std.mem.trim(u8, input, " "))) |code| return code;
    }
}

const Command = enum {
    help,
    echo,
    exit,
    q,

    fn usage(command: Command) []const u8 {
        return switch (command) {
            .help => "help: list the commands",
            .echo => "echo <words>: print the words",
            .exit => "exit [code]: stop the kernel, with code 0 by default",
            .q => "q [code]: same as exit",
        };
    }
};

// an exit code means the shell should stop
fn execute(input: []const u8) ?u8 {
    var words = std.mem.tokenizeScalar(u8, input, ' ');
    const word = words.next() orelse return null;

    const command = std.meta.stringToEnum(Command, word) orelse {
        console.print("unknown command: {s}\n", .{word});
        return null;
    };

    switch (command) {
        .help => for (std.enums.values(Command)) |c| console.print("{s}\n", .{c.usage()}),
        .echo => console.print("{s}\n", .{words.rest()}),
        .exit, .q => {
            const arg = words.next() orelse return 0;
            return std.fmt.parseInt(u8, arg, 10) catch {
                console.print("exit: not a code from 0 to 255: {s}\n", .{arg});
                return null;
            };
        },
    }
    return null;
}

// echoes what's typed and handles backspace
// returns once enter is pressed
fn readLine(buf: []u8) []u8 {
    var len: usize = 0;
    while (true) {
        const byte = console.read_byte() orelse continue;
        switch (byte) {
            '\r', '\n' => {
                console.write("\n");
                return buf[0..len];
            },
            0x7f, 0x08 => if (len > 0) { // backspace, ^H
                len -= 1;
                console.write("\x08 \x08");
            },
            ' '...'~' => if (len < buf.len) {
                buf[len] = byte;
                len += 1;
                console.write_byte(byte);
            },
            else => {},
        }
    }
}
