// vga text screen
// 80x25 cells of a character and its colors
// video memory at 0xb8000, cursor via the crt controller
//
// https://wiki.osdev.org/Text_UI and https://wiki.osdev.org/Text_Mode_Cursor
const port = @import("../port.zig");

const Vga = @This();

pub const width = 80;
pub const height = 25;

pub const Color = enum(u4) {
    black,     blue,          green,       cyan,
    red,       magenta,       brown,       light_gray,
    dark_gray, light_blue,    light_green, light_cyan,
    light_red, light_magenta, yellow,      white,
};

// vga calls the color byte of a cell its attribute
pub const Attribute = packed struct(u8) {
    fg: Color = .light_gray,
    bg: Color = .black,
};

const Cell = packed struct(u16) {
    char: u8,
    attribute: Attribute,
};

const screen: *volatile [height][width]Cell = @ptrFromInt(0xb8000);

// crt controller: the part of the card that draws the screen, cursor included
// pick a register on the index port, then write it on the data port
const crtc = struct {
    const index_port = 0x3d4;
    const data_port = 0x3d5;

    const Register = enum(u8) {
        cursor_high = 0x0e,
        cursor_low = 0x0f,
    };

    fn set(register: Register, value: u8) void {
        port.out8(index_port, @intFromEnum(register));
        port.out8(data_port, value);
    }
};

pub const Pos = struct {
    x: usize = 0,
    y: usize = 0,

    pub fn move(pos: Pos) void {
        const index: u16 = @intCast(pos.y * width + pos.x);
        crtc.set(.cursor_low, @truncate(index));
        crtc.set(.cursor_high, @truncate(index >> 8));
    }
};

cursor: Pos = .{},
attribute: Attribute = .{},

pub fn init() Vga {
    var vga: Vga = .{};
    vga.clear();
    return vga;
}

pub fn clear(vga: *Vga) void {
    for (screen) |*line| clearRow(line, vga.attribute);
    vga.cursor = .{};
    vga.cursor.move();
}

pub fn write(vga: *Vga, bytes: []const u8) void {
    for (bytes) |byte| vga.put(byte);
    vga.cursor.move();
}

pub fn write_byte(vga: *Vga, byte: u8) void {
    vga.write(&.{byte});
}

fn put(vga: *Vga, byte: u8) void {
    switch (byte) {
        '\n' => vga.newline(),
        '\x08' => if (vga.cursor.x > 0) { // backspace
            vga.cursor.x -= 1;
        } else if (vga.cursor.y > 0) {
            vga.cursor = .{ .x = width - 1, .y = vga.cursor.y - 1 };
        },
        else => {
            screen[vga.cursor.y][vga.cursor.x] = .{ .char = byte, .attribute = vga.attribute };
            vga.cursor.x += 1;
            if (vga.cursor.x == width) vga.newline();
        },
    }
}

fn newline(vga: *Vga) void {
    vga.cursor.x = 0;
    if (vga.cursor.y < height - 1) {
        vga.cursor.y += 1;
        return;
    }

    for (1..height) |row| screen[row - 1] = screen[row];
    clearRow(&screen[height - 1], vga.attribute);
}

fn clearRow(line: *volatile [width]Cell, attribute: Attribute) void {
    for (line) |*cell|
        cell.* = .{
            .char = ' ',
            .attribute = attribute
        };
}
