// qemu's isa-debug-exit device
pub const debug_exit = struct {
    pub const port = 0xf4;

    // qemu exits with (value << 1) | 1, but 1 is also its own failure status
    // so we can't return 0
    pub fn encode(code: u8) u32 {
        return @as(u32, code) + 1;
    }

    // the kernel's code from qemu's exit status, or null if qemu exited on its own
    pub fn decode(status: u8) ?u8 {
        if (status < 3 or status % 2 == 0) return null;
        return (status >> 1) - 1;
    }
};
