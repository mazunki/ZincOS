// com1: a 16550 uart, the pc's serial port
// https://wiki.osdev.org/Serial_Ports
const port = @import("../port.zig");

const base = 0x3f8;

// register offsets from base
const Register = enum(u16) {
    data             = 0,
    interrupt_enable = 1,
    fifo_control     = 2,
    line_control     = 3,
    modem_control    = 4,
    line_status      = 5,
};

const InterruptEnable = packed struct(u8) {
    received_data:  bool = false, // bit 0
    transmit_empty: bool = false, // bit 1
    line_status:    bool = false, // bit 2
    modem_status:   bool = false, // bit 3
    _reserved:      u4 = 0,       // bits 4-7
};

const FifoControl = packed struct(u8) {
    enable:         bool = false,  // bit 0
    clear_receive:  bool = false,  // bit 1
    clear_transmit: bool = false,  // bit 2
    dma_mode:       bool = false,  // bit 3
    _reserved:      u2   = 0,      // bits 4-5
    trigger:   enum(u2) {          // bits 6-7
        bytes_1,
        bytes_4,
        bytes_8,
        bytes_14
    } = .bytes_1,
};

const LineControl = packed struct(u8) {
    word_length:   enum(u2) {    // bits 0-1
        bits_5,
        bits_6,
        bits_7,
        bits_8
    } = .bits_8,

    two_stop_bits: bool = false, // bit 2
    parity: enum(u3) {           // bit 3-5
        none  = 0,
        odd   = 0b001,
        even  = 0b011,
        mark  = 0b101,
        space = 0b111
    } = .none,

    send_break: bool = false,    // bit 6
    dlab: bool = false,          // bit 7
};

const ModemControl = packed struct(u8) {
    dtr:       bool = false,  // bit 0
    rts:       bool = false,  // bit 1
    out1:      bool = false,  // bit 2
    out2:      bool = false,  // bit 3
    loopback:  bool = false,  // bit 4
    _reserved: u3 = 0,        // bits 5-7
};

const LineStatus = packed struct(u8) {
    data_ready:       bool,  // bit 0
    overrun_error:    bool,  // bit 1
    parity_error:     bool,  // bit 2
    framing_error:    bool,  // bit 3
    break_interrupt:  bool,  // bit 4
    transmit_empty:   bool,  // bit 5
    transmitter_idle: bool,  // bit 6
    fifo_error:       bool,  // bit 7
};

fn set(reg: Register, value: anytype) void {
    const byte: u8 = switch (@TypeOf(value)) {
        u8, comptime_int => value,
        else => @bitCast(value),
    };
    port.out8(base + @intFromEnum(reg), byte);
}

fn get(reg: Register) u8 {
    return port.in8(base + @intFromEnum(reg));
}

fn status() LineStatus {
    return @bitCast(get(.line_status));
}

// sets up 115200 8n1 and checks the chip answers
// false means there's no uart
pub fn init() bool {
    set(.interrupt_enable, InterruptEnable{}); // we poll

    // baud rate = 115200 / divisor
    set(.line_control, LineControl{ .dlab = true });
    set(.data, 1);
    set(.interrupt_enable, 0);
    set(.line_control, LineControl{ .word_length = .bits_8, .parity = .none });

    set(.fifo_control, FifoControl{ .enable = true, .clear_receive = true, .clear_transmit = true, .trigger = .bytes_14 });

    // loopback: what we send should come straight back
    set(.modem_control, ModemControl{ .rts = true, .out1 = true, .out2 = true, .loopback = true });
    set(.data, 0xae);
    if (get(.data) != 0xae) return false;

    set(.modem_control, ModemControl{ .dtr = true, .rts = true, .out1 = true, .out2 = true });
    return true;
}

pub fn write_byte(byte: u8) void {
    while (!status().transmit_empty) {}
    set(.data, byte);
}

pub fn write(bytes: []const u8) void {
    for (bytes) |byte| {
        // terminals on the other end need a carriage return to start the line over
        if (byte == '\n') write_byte('\r');
        write_byte(byte);
    }
}

// a received byte, or null if nothing has arrived
pub fn read_byte() ?u8 {
    if (!status().data_ready) return null;
    return get(.data);
}

// fills buf with what has arrived so far, without waiting; returns the filled part
pub fn read(buf: []u8) []u8 {
    var n: usize = 0;
    while (n < buf.len) : (n += 1) {
        buf[n] = read_byte() orelse break;
    }
    return buf[0..n];
}
