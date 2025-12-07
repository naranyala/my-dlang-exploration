#!/usr/bin/bash 

dmd raylib_demo.d -L-lraylib -L-lGL -L-lm -L-lpthread -L-ldl -L-lrt -L-lX11
dmd breakout_play.d -L-lraylib -L-lGL -L-lm -L-lpthread -L-ldl -L-lrt -L-lX11
# dmd snake_game.d -L-lraylib -L-lGL -L-lm -L-lpthread -L-ldl -L-lrt -L-lX11
