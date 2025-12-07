#!/usr/bin/env rdmd
/**
 * Breakout — written in D + raylib
 * Compile: dmd breakout.d -L-lraylib
 */

import std.math : sin, cos, PI;

/* ---------- minimal raylib C bindings (same style as your demo) ---------- */
extern(C) @nogc nothrow {

    void InitWindow(int w, int h, const char* t);
    void CloseWindow();
    bool WindowShouldClose();
    void SetTargetFPS(int fps);

    void BeginDrawing();
    void EndDrawing();
    void ClearBackground(Color c);

    void DrawRectangle(int x, int y, int w, int h, Color c);
    void DrawCircleV(Vector2 p, float r, Color c);
    void DrawText(const char* txt, int x, int y, int sz, Color c);
    void DrawFPS(int x, int y);

    bool IsKeyDown(int k);
    bool IsKeyPressed(int k);
    int GetKeyPressed();

    float GetFrameTime();

    struct Vector2 { float x, y; }
    struct Rectangle { float x, y, width, height; }
    struct Color { ubyte r, g, b, a; }

    /* same colour palette as demo */
    enum Color RAYWHITE = Color(245, 245, 245, 255);
    enum Color BLACK    = Color(  0,   0,   0, 255);
    enum Color RED      = Color(230,  41,  55, 255);
    enum Color ORANGE   = Color(255, 161,   0, 255);
    enum Color GREEN    = Color(  0, 228,  48, 255);
    enum Color BLUE     = Color(  0, 121, 241, 255);
    enum Color GRAY     = Color(130, 130, 130, 255);
    enum Color DARKGRAY = Color( 80,  80,  80, 255);
    enum Color YELLOW   = Color(253, 249,   0, 255);

    enum { KEY_LEFT = 263, KEY_RIGHT = 262, KEY_ESCAPE = 256 }
}

pragma(lib, "raylib");

/* ----------------------------- game code -------------------------------- */

alias float ft;

enum int SCREEN_W = 800;
enum int SCREEN_H = 600;

enum int PADDLE_W  = 100;
enum int PADDLE_H  = 16;
enum int PADDLE_Y  = SCREEN_H - 40;

enum int BALL_R    = 8;
enum int BRICK_W   = 75;
enum int BRICK_H   = 25;
enum int BRICK_GAP = 5;

enum int BRICKS_X  = 10;
enum int BRICKS_Y  = 6;

struct Paddle {
    int x;
    int speed = 350;
    
    void update(ft dt) @nogc nothrow {
        if (IsKeyDown(KEY_LEFT))  x -= cast(int)(speed * dt);
        if (IsKeyDown(KEY_RIGHT)) x += cast(int)(speed * dt);
        if (x < 0) x = 0;
        if (x + PADDLE_W > SCREEN_W) x = SCREEN_W - PADDLE_W;
    }
    
    void draw() const @nogc nothrow {
        DrawRectangle(x, PADDLE_Y, PADDLE_W, PADDLE_H, BLUE);
    }
}

struct Ball {
    Vector2 pos, vel;
    
    void reset(int px, int py) @nogc nothrow {
        pos.x = px;
        pos.y = py;
        vel.x = (px < SCREEN_W / 2) ? 250.0f : -250.0f;
        vel.y = -280.0f;
    }
    
    void update(ft dt) @nogc nothrow {
        pos.x += vel.x * dt;
        pos.y += vel.y * dt;
        
        /* wall bounce */
        if (pos.x - BALL_R <= 0 || pos.x + BALL_R >= SCREEN_W) {
            vel.x = -vel.x;
            pos.x = pos.x - BALL_R <= 0 ? BALL_R : SCREEN_W - BALL_R;
        }
        if (pos.y - BALL_R <= 0) {
            vel.y = -vel.y;
            pos.y = BALL_R;
        }
    }
    
    void draw() const @nogc nothrow {
        DrawCircleV(pos, BALL_R, RED);
    }
    
    bool offScreen() const @nogc nothrow {
        return pos.y > SCREEN_H + 50;
    }
}

struct Brick {
    int x, y;
    bool alive = true;
    Color col;
    
    Rectangle rect() const @nogc nothrow {
        return Rectangle(x, y, BRICK_W, BRICK_H);
    }
    
    void draw() const @nogc nothrow {
        if (!alive) return;
        DrawRectangle(x, y, BRICK_W, BRICK_H, col);
    }
}

bool intersectCircleRect(Vector2 c, ft r, Rectangle rc) @nogc nothrow {
    float closestX = c.x < rc.x ? rc.x : (c.x > rc.x + rc.width  ? rc.x + rc.width  : c.x);
    float closestY = c.y < rc.y ? rc.y : (c.y > rc.y + rc.height ? rc.y + rc.height : c.y);
    float dx = c.x - closestX;
    float dy = c.y - closestY;
    return (dx * dx + dy * dy) <= r * r;
}

/* @nogc quick integer-to-string helpers */
__gshared char[16] scoreBuf;
__gshared char[16] livesBuf;

const(char)* intToStr(int v, ref char[16] buffer) @nogc nothrow {
    char* p = &buffer[15];
    *p = '\0';
    if (v == 0) {
        *--p = '0';
    } else {
        while (v > 0) {
            *--p = cast(char)('0' + v % 10);
            v /= 10;
        }
    }
    return p;
}

void main() {
    InitWindow(SCREEN_W, SCREEN_H, "Breakout - D + raylib");
    SetTargetFPS(60);

    Paddle paddle;
    paddle.x = SCREEN_W / 2 - PADDLE_W / 2;

    Ball ball;
    ball.reset(paddle.x + PADDLE_W / 2, PADDLE_Y - BALL_R - 4);

    Brick[BRICKS_X * BRICKS_Y] bricks;
    
    /* ---------- initialize bricks ---------- */
    for (int y = 0; y < BRICKS_Y; ++y) {
        for (int x = 0; x < BRICKS_X; ++x) {
            int idx = y * BRICKS_X + x;
            bricks[idx].x = x * (BRICK_W + BRICK_GAP) + BRICK_GAP;
            bricks[idx].y = y * (BRICK_H + BRICK_GAP) + 60;
            bricks[idx].alive = true;
            bricks[idx].col = (y == 0 || y == 1) ? RED : 
                               (y == 2 || y == 3) ? ORANGE : GREEN;
        }
    }

    int score = 0;
    int lives = 3;

    while (!WindowShouldClose()) {
        float dt = GetFrameTime();

        paddle.update(dt);
        ball.update(dt);

        /* paddle collision */
        Rectangle pr = Rectangle(paddle.x, PADDLE_Y, PADDLE_W, PADDLE_H);
        if (intersectCircleRect(ball.pos, BALL_R, pr) && ball.vel.y > 0) {
            ball.vel.y = -ball.vel.y;
            /* add some english based on hit position */
            ft hit = (ball.pos.x - (paddle.x + PADDLE_W / 2.0f)) / (PADDLE_W / 2.0f);
            ball.vel.x = hit * 220.0f;
        }

        /* ---------- brick collision ---------- */
        brick_loop:
        for (int y = 0; y < BRICKS_Y; ++y) {
            for (int x = 0; x < BRICKS_X; ++x) {
                int idx = y * BRICKS_X + x;
                if (!bricks[idx].alive) continue;
                
                Rectangle rc = bricks[idx].rect();
                if (intersectCircleRect(ball.pos, BALL_R, rc)) {
                    bricks[idx].alive = false;
                    ball.vel.y = -ball.vel.y;
                    score += 10;
                    break brick_loop;   // only hit one brick per frame
                }
            }
        }

        /* lost ball ? */
        if (ball.offScreen()) {
            lives--;
            if (lives <= 0) {
                /* game over — simple restart */
                lives = 3;
                score = 0;
                for (int y = 0; y < BRICKS_Y; ++y) {
                    for (int x = 0; x < BRICKS_X; ++x) {
                        int idx = y * BRICKS_X + x;
                        bricks[idx].alive = true;
                    }
                }
            }
            ball.reset(paddle.x + PADDLE_W / 2, PADDLE_Y - BALL_R - 4);
        }

        /* win ? */
        bool win = true;
        for (int y = 0; y < BRICKS_Y && win; ++y) {
            for (int x = 0; x < BRICKS_X; ++x) {
                int idx = y * BRICKS_X + x;
                if (bricks[idx].alive) {
                    win = false;
                    break;
                }
            }
        }
        
        if (win) {
            /* next level — just reset bricks */
            for (int y = 0; y < BRICKS_Y; ++y) {
                for (int x = 0; x < BRICKS_X; ++x) {
                    int idx = y * BRICKS_X + x;
                    bricks[idx].alive = true;
                }
            }
        }

        /* draw */
        BeginDrawing();
        ClearBackground(RAYWHITE);

        for (int y = 0; y < BRICKS_Y; ++y) {
            for (int x = 0; x < BRICKS_X; ++x) {
                int idx = y * BRICKS_X + x;
                bricks[idx].draw();
            }
        }
        
        paddle.draw();
        ball.draw();

        DrawText("Score:", 10, 10, 20, DARKGRAY);
        DrawText(intToStr(score, scoreBuf), 90, 10, 20, DARKGRAY);
        DrawText("Lives:", SCREEN_W - 120, 10, 20, DARKGRAY);
        DrawText(intToStr(lives, livesBuf), SCREEN_W - 50, 10, 20, DARKGRAY);
        DrawFPS(SCREEN_W - 80, SCREEN_H - 30);
        
        EndDrawing();
    }

    CloseWindow();
}
