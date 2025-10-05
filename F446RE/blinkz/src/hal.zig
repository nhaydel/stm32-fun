pub const FREQ = 16000000;

pub const rcc = extern struct {
    CR: u32,
    PLLCFGR: u32,
    CFGR: u32,
    CIR: u32,
    AHB1RSTR: u32,
    AHB2RSTR: u32,
    AHB3RSTR: u32,
    RESERVED0: u32,
    APB1RSTR: u32,
    APB2RSTR: u32,
    RESERVED1: [2]u32,
    AHB1ENR: u32,
    AHB2ENR: u32,
    AHB3ENR: u32,
    RESERVED2: u32,
    APB1ENR: u32,
    APB2ENR: u32,
    RESERVED3: [2]u32,
    AHB1LPENR: u32,
    AHB2LPENR: u32,
    AHB3LPENR: u32,
    RESERVED4: u32,
    APB1LPENR: u32,
    APB2LPENR: u32,
    RESERVED5: [2]u32,
    BDCR: u32,
    CSR: u32,
    RESERVED6H: u32,
    RESERVEDK: u32,
    SSCGR: u32,
    PLLI2SCFGR: u32,
};

pub const gpio = extern struct {
    MODER: u32,
    OTYPER: u32,
    OSPEEDR: u32,
    PUPDR: u32,
    IDR: u32,
    ODR: u32,
    BSRR: u32,
    LCKR: u32,
    AFR: [2]u32,
};

// Arm Cortex-M4 TRM defines systic as having
// 4 registers CTRL, LOAD, VAL, CALIB starting
// at address 0xE000E010
pub const systick = extern struct {
    CTRL: u32,
    LOAD: u32,
    VAL: u32,
    CALIB: u32,
};

pub const SYSTICK: *volatile systick = @ptrFromInt(0xE000E010);

pub inline fn initialize_systick(ticks: u32) void {
    if ((ticks - 1) > 0xffffff)
        // Prevent providing a ticks value larger than the timer
        return; // Systick timer is 24 bit
    SYSTICK.LOAD = ticks - 1; // Value to store in VAL on the next clock tick
    SYSTICK.VAL = 0; // Current val, will be set to ticks - 1 on the next tick
    // Enable systick - bit 0 enables the timer, bit 1 says use an internal clock, bit 3 says call an interrupt handler when reaching 0
    SYSTICK.CTRL = BIT(0) | BIT(1) | BIT(2);
    RCC.APB2ENR |= BIT(11); // Enable SYSCFG
}
// Useful GPIO pins
// A, 5 = On board LED
//
pub const GPIO_MODE = enum(u3) { INPUT, OUTPUT, AF, ANALOG };

// Address of RCC from datasheet
pub const RCC: *volatile rcc = @ptrFromInt(0x40023800);

pub inline fn GPIO(bank: u32) *gpio {
    // Address of GPIO start address from data sheet
    return @ptrFromInt((0x40020000 + 0x400 * (bank)));
}

pub inline fn PINBANK(pin: u16) u32 {
    // Given a PIN number get the bank number
    const bank = pin >> 8;
    return bank;
}

pub inline fn PINNO(pin: u16) u16 {
    // Zero's out the upper byte of a pin number which holds the bank number.
    const number = pin & 255;
    return number;
}

pub inline fn BIT(x: u32) u32 {
    // Get a 32 bit unsigned integer with only the xth bit
    // Set to 1. All other values will be 0.
    // Useful for turning on 1 bit in a register
    const bit_value: u32 = @as(u32, 1) << @intCast(x);
    return bit_value;
}

pub inline fn PIN(comptime bank: u32, comptime num: u32) u16 {
    // Calculate the pin offset from a root address. Ex.
    // B, 5 => get bank num by subtracting 'A' (Bank 0) from
    // bank input and or with pin num to get exact pin address.

    const pin_value = ((bank - 'A') << 8) | num;
    return pin_value;
}

pub inline fn gpio_set_mode(pin: u16, comptime mode: GPIO_MODE) void {
    // Get GPIO bank from a pin number
    const gpio_: *gpio = GPIO(PINBANK(pin));

    // Extract the pin number from the address
    const n: u16 = PINNO(pin);

    // Enable the gpio
    RCC.AHB1ENR |= BIT(PINBANK(pin));
    const mask: u32 = @as(u32, 3) << @intCast((n * 2));
    const mode_value: u32 = @as(u32, (@intFromEnum(mode) & 3)) << @intCast((n * 2));
    gpio_.MODER &= ~mask;
    gpio_.MODER |= mode_value;
}

pub inline fn gpio_set_af(pin: u16, comptime af_num: u8) void {
    // Get GPIO bank from a pin number
    const gpio_: *gpio = GPIO(PINBANK(pin));

    // Extract the pin number from the address
    const n: u16 = PINNO(pin);

    // Enable the gpio
    RCC.AHB1ENR |= BIT(PINBANK(pin));

    gpio_.AFR[n >> 3] &= ~(@as(u32, 15) << @intCast(((n & 7) * 4)));
    gpio_.AFR[n >> 3] |= (af_num << (@intCast((n & 7) * 4)));
}

pub inline fn gpio_write(pin: u16, val: bool) void {
    const gpio_: *gpio = GPIO(PINBANK(pin));

    // BSRR register is a 32 bit register used to set pins. The upper 16 bits used to set
    // PINNO to 0 lower 16 to set PINNO to 1. This is why if val is false we shift the PINNO by
    // 16 bits to set it to 0
    gpio_.BSRR = @as(u32, 1) << @intCast(PINNO(pin)) << ((if (val) 0 else 16));
}
pub inline fn gpio_read(pin: u16) bool {
    const gpio_: *gpio = GPIO(PINBANK(pin));
    const idr_value: u32 = gpio_.IDR; // Read the Input Data Register
    // Get the pin number and mask the corresponding bit
    return ((idr_value & @as(u32, 1) << @intCast(PINNO(pin))) != 0);
}
