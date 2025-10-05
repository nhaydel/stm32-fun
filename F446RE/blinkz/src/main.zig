const hal = @import("hal.zig");

fn main() void {
    // Pin converts
    hal.initialize_systick(hal.FREQ / 1000);
    const led: u16 = hal.PIN('A', 5);
    hal.gpio_set_mode(led, hal.GPIO_MODE.OUTPUT);
    while (true) {
        if (counter % 1000 == 0) {
            hal.gpio_write(led, true);
        } else {
            hal.gpio_write(led, false);
        }
    }
}

// Reset Function
extern fn _estack() void;

extern const _data_loadaddr: u32;
extern var _sdata: u32;
extern const _edata: u32;
extern var _sbss: u32;
extern const _ebss: u32;

export fn _start() callconv(.c) noreturn {
    // Copy data from flash to RAM
    const data_loadaddr: [*]const u8 = @ptrCast(&_data_loadaddr);
    const data = @as([*]u8, @ptrCast(&_sdata));
    const data_size = @intFromPtr(&_edata) - @intFromPtr(&_sdata);
    @memcpy(data[0..data_size], data_loadaddr[0..data_size]);

    // Clear the bss
    const bss: [*]u8 = @ptrCast(&_sbss);
    const bss_size = @intFromPtr(&_ebss) - @intFromPtr(&_sbss);
    @memset(bss[0..bss_size], 0);

    main();
    unreachable;
}

pub var counter: u32 = 0;
pub fn systick() callconv(.c) void {
    counter += 1;
}

fn _zero() callconv(.c) void {}
// Vector Table
export const vector_table linksection(".vectors") = [_]*const fn () callconv(.c) void{ _estack, _start, _zero, _zero, _zero, _zero, _zero, _zero, _zero, _zero, _zero, _zero, _zero, _zero, _zero, systick };
