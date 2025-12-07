#!/usr/bin/env rdmd
/**
 * Snake Game using Raylib + D Language
 * 
 * Compile: dmd snake_game.d -L-lraylib
 * Or run directly: rdmd snake_game.d
 */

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
    void DrawRectangle(int posX, int posY, int width, int height, Color color);
    void DrawRectangleRounded(Rectangle rec, float roundness, int segments, Color color);
    void DrawCircle(int centerX, int centerY, float radius, Color color);
    
    // Text
    void DrawText(const char* text, int posX, int posY, int fontSize, Color color);
    void DrawFPS(int posX, int posY);
    
    // Timing
    float GetFrameTime();
    
    // Input
    bool IsKeyPressed(int key);
    bool IsKeyDown(int key);
    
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
    
    // Colors
    enum Color DARKGREEN  = Color(0, 117, 44, 255);
    enum Color GREEN      = Color(0, 228, 48, 255);
    enum Color LIME       = Color(0, 158, 47, 255);
    enum Color RED        = Color(230, 41, 55, 255);
    enum Color GOLD       = Color(255, 203, 0, 255);
    enum Color ORANGE     = Color(255, 161, 0, 255);
    enum Color DARKBLUE   = Color(0, 82, 172, 255);
    enum Color SKYBLUE    = Color(102, 191, 255, 255);
    enum Color WHITE      = Color(255, 255, 255, 255);
    enum Color BLACK      = Color(0, 0, 0, 255);
    enum Color GRAY       = Color(130, 130, 130, 255);
    enum Color LIGHTGRAY  = Color(200, 200, 200, 255);
    enum Color DARKGRAY   = Color(80, 80, 80, 255);
    enum Color RAYWHITE   = Color(245, 245, 245, 255);
    
    // Key constants
    enum {
        KEY_SPACE = 32,
        KEY_ENTER = 257,
        KEY_RIGHT = 262,
        KEY_LEFT = 263,
        KEY_DOWN = 264,
        KEY_UP = 265,
        KEY_W = 87,
        KEY_A = 65,
        KEY_S = 83,
        KEY_D = 68,
        KEY_R = 82,
        KEY_ESCAPE = 256,
    }
}

pragma(lib, "raylib");

// Direction enum
enum Direction {
    UP,
    DOWN,
    LEFT,
    RIGHT
}

// Game states
enum GameState {
    MENU,
    PLAYING,
    GAME_OVER,
    PAUSED
}

// Game constants
const int GRID_SIZE = 20;
const int CELL_SIZE = 30;
const int GRID_WIDTH = 20;
const int GRID_HEIGHT = 15;
const int SCREEN_WIDTH = GRID_WIDTH * CELL_SIZE + 200; // Extra space for UI
const int SCREEN_HEIGHT = GRID_HEIGHT * CELL_SIZE;

// Simple random number generator
struct SimpleRandom {
    uint state = 12345;
    
    void seed(uint s) @nogc nothrow {
        state = s;
    }
    
    uint next() @nogc nothrow {
        state = state * 1103515245 + 12345;
        return state;
    }
    
    int nextInt(int min, int max) @nogc nothrow {
        return min + (next() % (max - min + 1));
    }
}

__gshared SimpleRandom rng;

// Snake segment
struct SnakeSegment {
    int x, y;
    
    this(int x, int y) @nogc nothrow {
        this.x = x;
        this.y = y;
    }
}

// Food
struct Food {
    int x, y;
    bool active;
    Color color;
    float timer;
    
    void spawn() @nogc nothrow {
        x = rng.nextInt(0, GRID_WIDTH - 1);
        y = rng.nextInt(0, GRID_HEIGHT - 1);
        active = true;
        color = RED;
        timer = 0;
    }
    
    void update(float deltaTime) @nogc nothrow {
        timer += deltaTime;
        // Make food pulse
        float pulse = 0.5f + 0.5f * sin(timer * 4);
        color.r = cast(ubyte)(230 * pulse);
        color.g = cast(ubyte)(41 * pulse);
        color.b = 55;
    }
    
    void draw() @nogc nothrow {
        if (!active) return;
        
        int screenX = x * CELL_SIZE;
        int screenY = y * CELL_SIZE;
        
        // Draw apple-like shape
        DrawRectangle(screenX + 5, screenY + 5, CELL_SIZE - 10, CELL_SIZE - 10, color);
        DrawRectangle(screenX + 8, screenY + 2, CELL_SIZE - 16, 8, DARKGREEN);
        
        // Draw shine effect
        DrawRectangle(screenX + 10, screenY + 10, 8, 8, Color(255, 255, 255, 128));
    }
}

// Snake
struct Snake {
    SnakeSegment[] body;
    Direction direction;
    Direction nextDirection;
    int length;
    float moveTimer;
    float moveDelay;
    bool alive;
    Color headColor;
    Color bodyColor;
    
    void initialize() @nogc nothrow {
        // Start with 3 segments in the middle
        body.length = 3;
        body[0] = SnakeSegment(GRID_WIDTH / 2, GRID_HEIGHT / 2);
        body[1] = SnakeSegment(GRID_WIDTH / 2 - 1, GRID_HEIGHT / 2);
        body[2] = SnakeSegment(GRID_WIDTH / 2 - 2, GRID_HEIGHT / 2);
        
        direction = Direction.RIGHT;
        nextDirection = Direction.RIGHT;
        length = 3;
        moveTimer = 0;
        moveDelay = 0.15f; // Start speed
        alive = true;
        headColor = DARKGREEN;
        bodyColor = LIME;
    }
    
    void update(float deltaTime, ref Food food) @nogc nothrow {
        if (!alive) return;
        
        moveTimer += deltaTime;
        
        if (moveTimer >= moveDelay) {
            moveTimer = 0;
            
            // Update direction
            direction = nextDirection;
            
            // Save tail position for growth
            int tailX = body[length - 1].x;
            int tailY = body[length - 1].y;
            
            // Move body segments
            for (int i = length - 1; i > 0; i--) {
                body[i].x = body[i - 1].x;
                body[i].y = body[i - 1].y;
            }
            
            // Move head based on direction
            switch (direction) {
                case Direction.UP:
                    body[0].y--;
                    break;
                case Direction.DOWN:
                    body[0].y++;
                    break;
                case Direction.LEFT:
                    body[0].x--;
                    break;
                case Direction.RIGHT:
                    body[0].x++;
                    break;
            }
            
            // Check wall collision
            if (body[0].x < 0 || body[0].x >= GRID_WIDTH ||
                body[0].y < 0 || body[0].y >= GRID_HEIGHT) {
                alive = false;
                return;
            }
            
            // Check self collision
            for (int i = 1; i < length; i++) {
                if (body[0].x == body[i].x && body[0].y == body[i].y) {
                    alive = false;
                    return;
                }
            }
            
            // Check food collision
            if (food.active && body[0].x == food.x && body[0].y == food.y) {
                // Grow snake
                length++;
                if (length > body.length) {
                    body.length = length;
                }
                body[length - 1] = SnakeSegment(tailX, tailY);
                
                // Increase speed
                moveDelay = 0.15f - (length * 0.002f);
                if (moveDelay < 0.05f) moveDelay = 0.05f;
                
                // Spawn new food
                food.spawn();
                
                // Make sure food doesn't spawn on snake
                bool foodOnSnake;
                do {
                    foodOnSnake = false;
                    for (int i = 0; i < length; i++) {
                        if (food.x == body[i].x && food.y == body[i].y) {
                            foodOnSnake = true;
                            food.spawn();
                            break;
                        }
                    }
                } while (foodOnSnake);
            }
        }
    }
    
    void handleInput() @nogc nothrow {
        if (IsKeyPressed(KEY_UP) || IsKeyPressed(KEY_W)) {
            if (direction != Direction.DOWN) nextDirection = Direction.UP;
        }
        else if (IsKeyPressed(KEY_DOWN) || IsKeyPressed(KEY_S)) {
            if (direction != Direction.UP) nextDirection = Direction.DOWN;
        }
        else if (IsKeyPressed(KEY_LEFT) || IsKeyPressed(KEY_A)) {
            if (direction != Direction.RIGHT) nextDirection = Direction.LEFT;
        }
        else if (IsKeyPressed(KEY_RIGHT) || IsKeyPressed(KEY_D)) {
            if (direction != Direction.LEFT) nextDirection = Direction.RIGHT;
        }
    }
    
    void draw() @nogc nothrow {
        // Draw body
        for (int i = 1; i < length; i++) {
            int screenX = body[i].x * CELL_SIZE;
            int screenY = body[i].y * CELL_SIZE;
            
            // Alternate colors for a nice effect
            Color segmentColor = (i % 2 == 0) ? bodyColor : GREEN;
            DrawRectangleRounded(
                Rectangle(cast(float)screenX + 2, cast(float)screenY + 2, 
                         CELL_SIZE - 4, CELL_SIZE - 4),
                0.3f, 8, segmentColor
            );
            
            // Draw inner highlight
            DrawRectangleRounded(
                Rectangle(cast(float)screenX + 6, cast(float)screenY + 6, 
                         CELL_SIZE - 12, CELL_SIZE - 12),
                0.3f, 8, Color(255, 255, 255, 64)
            );
        }
        
        // Draw head
        if (length > 0) {
            int screenX = body[0].x * CELL_SIZE;
            int screenY = body[0].y * CELL_SIZE;
            
            DrawRectangleRounded(
                Rectangle(cast(float)screenX + 2, cast(float)screenY + 2, 
                         CELL_SIZE - 4, CELL_SIZE - 4),
                0.4f, 8, headColor
            );
            
            // Draw eyes based on direction
            Color eyeColor = WHITE;
            switch (direction) {
                case Direction.RIGHT:
                    DrawCircle(screenX + CELL_SIZE - 8, screenY + 8, 4, eyeColor);
                    DrawCircle(screenX + CELL_SIZE - 8, screenY + CELL_SIZE - 8, 4, eyeColor);
                    break;
                case Direction.LEFT:
                    DrawCircle(screenX + 8, screenY + 8, 4, eyeColor);
                    DrawCircle(screenX + 8, screenY + CELL_SIZE - 8, 4, eyeColor);
                    break;
                case Direction.UP:
                    DrawCircle(screenX + 8, screenY + 8, 4, eyeColor);
                    DrawCircle(screenX + CELL_SIZE - 8, screenY + 8, 4, eyeColor);
                    break;
                case Direction.DOWN:
                    DrawCircle(screenX + 8, screenY + CELL_SIZE - 8, 4, eyeColor);
                    DrawCircle(screenX + CELL_SIZE - 8, screenY + CELL_SIZE - 8, 4, eyeColor);
                    break;
            }
        }
    }
    
    int getScore() @nogc nothrow {
        return (length - 3) * 10;
    }
}

void main() {
    InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, "Snake Game - D + Raylib");
    SetTargetFPS(60);
    
    // Initialize random
    import core.stdc.time : time;
    rng.seed(cast(uint)time(null));
    
    // Game objects
    Snake snake;
    snake.initialize();
    
    Food food;
    food.spawn();
    
    GameState gameState = GameState.MENU;
    int highScore = 0;
    
    while (!WindowShouldClose()) {
        float deltaTime = GetFrameTime();
        
        // Handle global input
        if (IsKeyPressed(KEY_ESCAPE)) {
            if (gameState == GameState.PLAYING) {
                gameState = GameState.PAUSED;
            } else if (gameState == GameState.PAUSED) {
                gameState = GameState.PLAYING;
            }
        }
        
        // Update based on game state
        switch (gameState) {
            case GameState.MENU:
                if (IsKeyPressed(KEY_SPACE) || IsKeyPressed(KEY_ENTER)) {
                    snake.initialize();
                    food.spawn();
                    gameState = GameState.PLAYING;
                }
                break;
                
            case GameState.PLAYING:
                snake.handleInput();
                snake.update(deltaTime, food);
                food.update(deltaTime);
                
                if (!snake.alive) {
                    if (snake.getScore() > highScore) {
                        highScore = snake.getScore();
                    }
                    gameState = GameState.GAME_OVER;
                }
                
                if (IsKeyPressed(KEY_R)) {
                    snake.initialize();
                    food.spawn();
                }
                break;
                
            case GameState.GAME_OVER:
                if (IsKeyPressed(KEY_SPACE) || IsKeyPressed(KEY_ENTER)) {
                    snake.initialize();
                    food.spawn();
                    gameState = GameState.PLAYING;
                }
                break;
                
            case GameState.PAUSED:
                if (IsKeyPressed(KEY_SPACE) || IsKeyPressed(KEY_ENTER)) {
                    gameState = GameState.PLAYING;
                }
                break;
        }
        
        // Draw everything
        BeginDrawing();
        ClearBackground(RAYWHITE);
        
        // Draw game area
        DrawRectangle(0, 0, GRID_WIDTH * CELL_SIZE, GRID_HEIGHT * CELL_SIZE, DARKBLUE);
        
        // Draw grid lines
        for (int x = 0; x <= GRID_WIDTH; x++) {
            DrawRectangle(x * CELL_SIZE - 1, 0, 2, GRID_HEIGHT * CELL_SIZE, Color(0, 0, 50, 255));
        }
        for (int y = 0; y <= GRID_HEIGHT; y++) {
            DrawRectangle(0, y * CELL_SIZE - 1, GRID_WIDTH * CELL_SIZE, 2, Color(0, 0, 50, 255));
        }
        
        // Draw game objects
        food.draw();
        snake.draw();
        
        // Draw UI panel
        int panelX = GRID_WIDTH * CELL_SIZE;
        DrawRectangle(panelX, 0, SCREEN_WIDTH - panelX, SCREEN_HEIGHT, Color(40, 40, 60, 255));
        
        // Draw game state specific UI
        switch (gameState) {
            case GameState.MENU:
                DrawText("SNAKE GAME", panelX + 20, 50, 32, GOLD);
                DrawText("Press SPACE to Start", panelX + 20, 120, 20, WHITE);
                DrawText("Controls:", panelX + 20, 180, 24, SKYBLUE);
                DrawText("Arrow Keys or WASD", panelX + 30, 220, 18, LIGHTGRAY);
                DrawText("ESC: Pause", panelX + 30, 250, 18, LIGHTGRAY);
                DrawText("R: Restart", panelX + 30, 280, 18, LIGHTGRAY);
                DrawText("Made with D + raylib", panelX + 20, SCREEN_HEIGHT - 40, 14, GRAY);
                break;
                
            case GameState.PLAYING:
                DrawText("SCORE:", panelX + 20, 50, 28, GOLD);
                char[20] scoreText;
                import core.stdc.stdio : sprintf;
                scoreText[0..sprintf(scoreText.ptr, "%d", snake.getScore())];
                DrawText(scoreText.ptr, panelX + 30, 90, 36, WHITE);
                
                DrawText("HIGH SCORE:", panelX + 20, 150, 20, SKYBLUE);
                char[20] highScoreText;
                highScoreText[0..sprintf(highScoreText.ptr, "%d", highScore)];
                DrawText(highScoreText.ptr, panelX + 30, 180, 28, WHITE);
                
                DrawText("LENGTH:", panelX + 20, 240, 20, LIME);
                char[20] lengthText;
                lengthText[0..sprintf(lengthText.ptr, "%d", snake.length)];
                DrawText(lengthText.ptr, panelX + 30, 270, 28, WHITE);
                
                DrawText("SPEED:", panelX + 20, 330, 20, ORANGE);
                char[20] speedText;
                speedText[0..sprintf(speedText.ptr, "%.2f", 1.0f / snake.moveDelay)];
                DrawText(speedText.ptr, panelX + 30, 360, 28, WHITE);
                DrawText("moves/sec", panelX + 30, 390, 16, LIGHTGRAY);
                
                DrawText("ESC: Pause", panelX + 20, SCREEN_HEIGHT - 80, 18, GRAY);
                DrawText("R: Restart", panelX + 20, SCREEN_HEIGHT - 50, 18, GRAY);
                break;
                
            case GameState.GAME_OVER:
                DrawText("GAME OVER", panelX + 20, 50, 32, RED);
                DrawText("Score:", panelX + 20, 100, 24, WHITE);
                char[20] finalScoreText;
                finalScoreText[0..sprintf(finalScoreText.ptr, "%d", snake.getScore())];
                DrawText(finalScoreText.ptr, panelX + 30, 140, 36, GOLD);
                
                if (snake.getScore() > highScore) {
                    DrawText("NEW HIGH SCORE!", panelX + 20, 200, 22, GOLD);
                }
                
                DrawText("Press SPACE to Restart", panelX + 20, 280, 20, GREEN);
                DrawText("ESC: Back to Menu", panelX + 20, 320, 18, LIGHTGRAY);
                break;
                
            case GameState.PAUSED:
                DrawText("PAUSED", panelX + 20, 50, 32, ORANGE);
                DrawText("Press SPACE to Continue", panelX + 20, 120, 20, WHITE);
                DrawText("ESC: Resume", panelX + 20, 170, 18, LIGHTGRAY);
                DrawText("R: Restart Game", panelX + 20, 200, 18, LIGHTGRAY);
                break;
        }
        
        DrawFPS(panelX + 20, SCREEN_HEIGHT - 30);
        EndDrawing();
    }
    
    CloseWindow();
}
