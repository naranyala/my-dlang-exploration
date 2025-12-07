#!/usr/bin/env rdmd
/**
 * Raylib + D Language Demo
 * Demonstrates basic raylib features with D
 * 
 * Compile: dmd raylib_demo.d -L-lraylib
 * Or run directly: rdmd raylib_demo.d (if rdmd is configured)
 */

import std.math : sin, cos, PI;

// Raylib C bindings - minimal declarations
extern(C) @nogc nothrow {
    // Core functions
    void InitWindow(int width, int height, const char* title);
    void CloseWindow();
    bool WindowShouldClose();
    void SetTargetFPS(int fps);
    
    // Drawing functions
    void BeginDrawing();
    void EndDrawing();
    void ClearBackground(Color color);
    
    // Shapes
    void DrawCircle(int centerX, int centerY, float radius, Color color);
    void DrawCircleV(Vector2 center, float radius, Color color);
    void DrawRectangle(int posX, int posY, int width, int height, Color color);
    void DrawRectangleRounded(Rectangle rec, float roundness, int segments, Color color);
    
    // Text
    void DrawText(const char* text, int posX, int posY, int fontSize, Color color);
    void DrawFPS(int posX, int posY);
    
    // Timing
    float GetFrameTime();
    double GetTime();
    
    // Input
    bool IsKeyPressed(int key);
    bool IsKeyDown(int key);
    Vector2 GetMousePosition();
    bool IsMouseButtonPressed(int button);
    
    // Structs
    struct Vector2 {
        float x, y;
    }
    
    struct Rectangle {
        float x, y, width, height;
    }
    
    struct Color {
        ubyte r, g, b, a;
    }
    
    // Colors - defined as constants
    enum Color RAYWHITE   = Color(245, 245, 245, 255);
    enum Color LIGHTGRAY  = Color(200, 200, 200, 255);
    enum Color GRAY       = Color(130, 130, 130, 255);
    enum Color DARKGRAY   = Color(80, 80, 80, 255);
    enum Color YELLOW     = Color(253, 249, 0, 255);
    enum Color GOLD       = Color(255, 203, 0, 255);
    enum Color ORANGE     = Color(255, 161, 0, 255);
    enum Color PINK       = Color(255, 109, 194, 255);
    enum Color RED        = Color(230, 41, 55, 255);
    enum Color MAROON     = Color(190, 33, 55, 255);
    enum Color GREEN      = Color(0, 228, 48, 255);
    enum Color LIME       = Color(0, 158, 47, 255);
    enum Color DARKGREEN  = Color(0, 117, 44, 255);
    enum Color SKYBLUE    = Color(102, 191, 255, 255);
    enum Color BLUE       = Color(0, 121, 241, 255);
    enum Color DARKBLUE   = Color(0, 82, 172, 255);
    enum Color PURPLE     = Color(200, 122, 255, 255);
    enum Color VIOLET     = Color(135, 60, 190, 255);
    enum Color DARKPURPLE = Color(112, 31, 126, 255);
    enum Color BEIGE      = Color(211, 176, 131, 255);
    enum Color BROWN      = Color(127, 106, 79, 255);
    enum Color DARKBROWN  = Color(76, 63, 47, 255);
    enum Color WHITE      = Color(255, 255, 255, 255);
    enum Color BLACK      = Color(0, 0, 0, 255);
    enum Color MAGENTA    = Color(255, 0, 255, 255);
    
    // Key constants
    enum {
        KEY_SPACE = 32,
        KEY_RIGHT = 262,
        KEY_LEFT = 263,
        KEY_DOWN = 264,
        KEY_UP = 265,
        KEY_R = 82,
        KEY_ESCAPE = 256,
        MOUSE_BUTTON_LEFT = 0
    }
}

pragma(lib, "raylib");

// Simple @nogc compatible random number generator
struct SimpleRandom {
    uint state = 12345;
    
    void seed(uint s) @nogc nothrow {
        state = s;
    }
    
    uint next() @nogc nothrow {
        state = state * 1103515245 + 12345;
        return state;
    }
    
    float nextFloat(float min, float max) @nogc nothrow {
        return min + (next() % 10000) / 10000.0f * (max - min);
    }
}

__gshared SimpleRandom rng;

// Ball structure
struct Ball {
    Vector2 position;
    Vector2 velocity;
    float radius;
    Color color;
    
    void update(float deltaTime, int screenWidth, int screenHeight) @nogc nothrow {
        position.x += velocity.x * deltaTime;
        position.y += velocity.y * deltaTime;
        
        // Bounce off walls
        if (position.x - radius <= 0 || position.x + radius >= screenWidth) {
            velocity.x = -velocity.x;
            position.x = position.x - radius <= 0 ? radius : screenWidth - radius;
        }
        if (position.y - radius <= 0 || position.y + radius >= screenHeight) {
            velocity.y = -velocity.y;
            position.y = position.y - radius <= 0 ? radius : screenHeight - radius;
        }
    }
    
    void draw() @nogc nothrow {
        DrawCircleV(position, radius, color);
    }
}

// Particle effect
struct Particle {
    Vector2 position;
    Vector2 velocity;
    float lifetime;
    float maxLifetime;
    Color color;
    bool active;
    
    void spawn(Vector2 pos, Color col) @nogc nothrow {
        position = pos;
        color = col;
        float angle = rng.nextFloat(0.0f, 2.0f * PI);
        float speed = rng.nextFloat(50.0f, 150.0f);
        velocity.x = cos(angle) * speed;
        velocity.y = sin(angle) * speed;
        maxLifetime = rng.nextFloat(0.5f, 1.5f);
        lifetime = maxLifetime;
        active = true;
    }
    
    void update(float deltaTime) @nogc nothrow {
        if (!active) return;
        
        position.x += velocity.x * deltaTime;
        position.y += velocity.y * deltaTime;
        lifetime -= deltaTime;
        
        if (lifetime <= 0) active = false;
    }
    
    void draw() @nogc nothrow {
        if (!active) return;
        
        float alpha = lifetime / maxLifetime;
        Color drawColor = color;
        drawColor.a = cast(ubyte)(255 * alpha);
        DrawCircleV(position, 3, drawColor);
    }
}

void main() {
    const int screenWidth = 800;
    const int screenHeight = 600;
    
    InitWindow(screenWidth, screenHeight, "D + Raylib Demo - Interactive");
    SetTargetFPS(60);
    
    // Initialize random number generator with current time
    import core.stdc.time : time;
    rng.seed(cast(uint)time(null));
    
    // Create bouncing balls
    Ball[5] balls;
    balls[0] = Ball(Vector2(400, 300), Vector2(200, 150), 25, SKYBLUE);
    balls[1] = Ball(Vector2(200, 200), Vector2(-180, 200), 20, RED);
    balls[2] = Ball(Vector2(600, 400), Vector2(150, -180), 22, GREEN);
    balls[3] = Ball(Vector2(300, 500), Vector2(-160, -160), 18, YELLOW);
    balls[4] = Ball(Vector2(700, 100), Vector2(140, 190), 23, PURPLE);
    
    // Particle system
    Particle[100] particles;
    foreach (ref p; particles) p.active = false;
    
    // Interactive rectangle
    Rectangle player = Rectangle(350, 250, 100, 100);
    bool dragging = false;
    Vector2 dragOffset;
    
    int mode = 0; // 0: balls, 1: particles, 2: interactive
    
    while (!WindowShouldClose()) {
        float deltaTime = GetFrameTime();
        double timeTick = GetTime();
        
        // Input handling
        if (IsKeyPressed(KEY_SPACE)) {
            mode = (mode + 1) % 3;
        }
        
        if (IsKeyPressed(KEY_R)) {
            // Reset balls
            foreach (ref ball; balls) {
                ball.position.x = rng.nextFloat(50.0f, screenWidth - 50.0f);
                ball.position.y = rng.nextFloat(50.0f, screenHeight - 50.0f);
                ball.velocity.x = rng.nextFloat(-250.0f, 250.0f);
                ball.velocity.y = rng.nextFloat(-250.0f, 250.0f);
            }
        }
        
        // Update
        if (mode == 0 || mode == 2) {
            foreach (ref ball; balls) {
                ball.update(deltaTime, screenWidth, screenHeight);
            }
        }
        
        if (mode == 1) {
            // Spawn particles at mouse position
            Vector2 mousePos = GetMousePosition();
            if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) {
                foreach (ref p; particles) {
                    if (!p.active) {
                        p.spawn(mousePos, balls[cast(int)(timeTick * 100) % balls.length].color);
                        break;
                    }
                }
            }
            
            foreach (ref p; particles) {
                p.update(deltaTime);
            }
        }
        
        if (mode == 2) {
            // Interactive draggable rectangle
            Vector2 mousePos = GetMousePosition();
            
            if (IsMouseButtonPressed(MOUSE_BUTTON_LEFT)) {
                if (mousePos.x >= player.x && mousePos.x <= player.x + player.width &&
                    mousePos.y >= player.y && mousePos.y <= player.y + player.height) {
                    dragging = true;
                    dragOffset.x = mousePos.x - player.x;
                    dragOffset.y = mousePos.y - player.y;
                }
            }
            
            if (!IsMouseButtonPressed(MOUSE_BUTTON_LEFT) && dragging) {
                dragging = false;
            }
            
            if (dragging) {
                player.x = mousePos.x - dragOffset.x;
                player.y = mousePos.y - dragOffset.y;
            }
        }
        
        // Draw
        BeginDrawing();
        ClearBackground(RAYWHITE);
        
        if (mode == 0) {
            // Draw balls
            foreach (ref ball; balls) {
                ball.draw();
            }
            DrawText("Mode: Bouncing Balls", 10, 10, 20, DARKGRAY);
            DrawText("Press SPACE to switch modes", 10, 40, 16, GRAY);
            DrawText("Press R to reset balls", 10, 60, 16, GRAY);
        } else if (mode == 1) {
            // Draw particles
            foreach (ref p; particles) {
                p.draw();
            }
            DrawText("Mode: Particle System", 10, 10, 20, DARKGRAY);
            DrawText("Click to spawn particles!", 10, 40, 16, GRAY);
            DrawText("Press SPACE to switch modes", 10, 60, 16, GRAY);
        } else if (mode == 2) {
            // Draw balls and interactive rectangle
            foreach (ref ball; balls) {
                ball.draw();
            }
            
            Color rectColor = dragging ? GOLD : ORANGE;
            DrawRectangleRounded(player, 0.2f, 8, rectColor);
            DrawText("Drag me!", cast(int)player.x + 15, cast(int)player.y + 40, 20, WHITE);
            
            DrawText("Mode: Interactive", 10, 10, 20, DARKGRAY);
            DrawText("Drag the orange box!", 10, 40, 16, GRAY);
            DrawText("Press SPACE to switch modes", 10, 60, 16, GRAY);
        }
        
        DrawFPS(screenWidth - 80, 10);
        DrawText("Made with D + raylib", 10, screenHeight - 30, 14, LIGHTGRAY);
        
        EndDrawing();
    }
    
    CloseWindow();
}
