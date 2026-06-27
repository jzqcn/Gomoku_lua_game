# Gomoku | 五子棋

A Gomoku (Five-in-a-Row) game with AI opponent, built with the [Usagi](https://usagiengine.com) engine in Lua.

基于 [Usagi](https://usagiengine.com) 引擎开发的五子棋人机对弈游戏。

---

## Features | 功能

- Human vs AI gameplay | 人机对弈
- Choose turn order (player first or AI first) | 可选先后手
- Alpha-Beta search AI with depth 4 | 4 层 Alpha-Beta 搜索 AI
- Chinese / English language toggle | 中英文切换
- Restart anytime | 随时重新开始

---

## Screenshots | 截图

Game board with right-side info panel:

![Game Screenshot](Snipaste_game.png)

---

## How to Run | 运行方式


### Run | 运行

```sh
cd Gomoku_lua_game
usagi dev
```


---

## How to Play | 游戏说明

1. Select turn order on the right panel (default: player first / 玩家先手)
2. Click **Start / 开始游戏** to begin
3. Click on the board to place your stone
4. First to connect five stones in a row wins
5. Click **Restart / 重新开始** to reset
6. Click the language button (**EN / 中文**) to toggle Chinese/English UI

---

## Project Structure | 项目结构

```
Gomoku_lua_game/
  main.lua           # Game logic, AI, rendering (single-file project)
  sprites.png        # Sprite sheet
  font.png           # Custom font (CJK support)
  Snipaste_game.png  # Screenshot image
  usagi.exe          # Usagi engine executable (Windows)
  README.md
```

---

## AI Algorithm | AI 算法

- **Evaluation**: Pattern-based scoring — open-four, four-with-one-end, open-three, etc.
- **Search**: Alpha-Beta pruning with depth 4
- **Tactics**: Immediate win detection, opponent win blocking, forced-move prioritization
- **Candidate generation**: Position scoring + center bonus, sorted and limited per depth

---

## Tech Stack | 技术栈

- **Engine**: [Usagi](https://usagiengine.com) — 2D game engine for Lua
- **Language**: Lua 5.5
- **Font**: Custom pixel font with CJK support

---

## License | 许可

This project is open source. Feel free to use and modify.
