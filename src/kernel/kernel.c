#include <stdint.h>

#define SCREEN_WIDTH 320
#define SCREEN_HEIGHT 200
#define VIDEO_MEMORY 0xA0000

typedef struct {
    int x, y, w, h;
    uint8_t color;
    char* title;
} Window;

void put_pixel(int x, int y, uint8_t color) {
    if (x >= 0 && x < SCREEN_WIDTH && y >= 0 && y < SCREEN_HEIGHT) {
        uint8_t* screen = (uint8_t*)VIDEO_MEMORY;
        screen[y * SCREEN_WIDTH + x] = color;
    }
}

void draw_rect(int x, int y, int w, int h, uint8_t color) {
    for (int i = 0; i < h; i++) {
        for (int j = 0; j < w; j++) {
            put_pixel(x + j, y + i, color);
        }
    }
}

void draw_window(Window* win) {
    // Window Border
    draw_rect(win->x, win->y, win->w, win->h, 7); // Light gray
    // Title bar
    draw_rect(win->x, win->y, win->w, 10, 1); // Blue
}

// Simple GPU Translation/Emulation layer
// This emulates a "GPU chip" that executes parallel commands
typedef struct {
    uint32_t pc;
    uint32_t regs[16];
    uint8_t* memory;
} GPUEmu;

void gpu_execute(GPUEmu* gpu, uint8_t* bytecode, int size) {
    // This is where "instruction translation" happens
    // In a real scenario, we would translate this to PTX or GCN
    for (int i = 0; i < size; i += 4) {
        uint8_t opcode = bytecode[i];
        // Simplified instruction set for "graphic chips"
        switch (opcode) {
            case 0x01: // DRAW_PIXEL (x_reg, y_reg, color_reg)
                put_pixel(gpu->regs[bytecode[i+1]], gpu->regs[bytecode[i+2]], (uint8_t)gpu->regs[bytecode[i+3]]);
                break;
            case 0x02: // SET_REG
                gpu->regs[bytecode[i+1]] = bytecode[i+2];
                break;
        }
    }
}

/**
 * Expansion Ideas:
 * - Network Chips: Offload TCP/IP to NIC SoCs with flashable BIOS (e.g., iPXE compatible).
 * - Controller Chips: Use FPGAs to translate custom OS ISA to GPU SASS/GCN ISA in real-time.
 */

int mx = 160, my = 100;
Window main_win = {50, 50, 150, 100, 7, "GXOS App Terminal"};

void draw_cursor(int x, int y, uint8_t color) {
    put_pixel(x, y, color);
    put_pixel(x+1, y, color);
    put_pixel(x, y+1, color);
}

void handle_input() {
    // Mock keyboard/mouse input logic
    // In a real OS, this would be an interrupt handler for PS/2
    // If we detect mouse click on window corner, we resize it
    if (mx > main_win.x + main_win.w - 5 && mx < main_win.x + main_win.w + 5 &&
        my > main_win.y + main_win.h - 5 && my < main_win.y + main_win.h + 5) {
        // Simple resizing logic - resize window to mouse pos
        main_win.w = mx - main_win.x;
        main_win.h = my - main_win.y;
    }
}

void kernel_main() {
    // Clear screen
    draw_rect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, 0);

    // Hello World
    // Drawing 'H'
    draw_rect(10, 10, 2, 10, 15);
    draw_rect(16, 10, 2, 10, 15);
    draw_rect(10, 14, 8, 2, 15);

    // Initial Window
    draw_window(&main_win);

    // Simulate an "app" running on the "GPU chip"
    GPUEmu virtual_gpu;
    virtual_gpu.regs[0] = 60; // x
    virtual_gpu.regs[1] = 60; // y
    virtual_gpu.regs[2] = 14; // color (yellow)
    
    uint8_t app_code[] = {
        0x01, 0, 1, 2, // DRAW_PIXEL at (60, 60) with color 14
        0x02, 0, 61, 0, // SET_REG x to 61
        0x01, 0, 1, 2  // DRAW_PIXEL at (61, 60) with color 14
    };
    
    gpu_execute(&virtual_gpu, app_code, sizeof(app_code));

    while (1) {
        // Redraw cycle
        draw_rect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, 0); // Clear
        draw_window(&main_win);
        handle_input();
        draw_cursor(mx, my, 15);
        
        // Mock movement
        mx++; if (mx >= SCREEN_WIDTH) mx = 0;
        my++; if (my >= SCREEN_HEIGHT) my = 0;
        
        // Limit frame rate (simulated)
        for(int i=0; i<1000000; i++);
    }
}
