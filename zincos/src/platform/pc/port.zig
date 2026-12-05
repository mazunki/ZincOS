// x86 i/o ports

pub fn out8(port: u16, data: u8) void {
    asm volatile ("outb %[value], %[port]"
        :
        : [value] "{al}" (data),
          [port] "N{dx}" (port),
    );
}

pub fn in8(port: u16) u8 {
    return
    asm volatile ("inb %[port], %[value]"
        : [value] "={al}" (-> u8)
        : [port] "N{dx}" (port),
    );
}
