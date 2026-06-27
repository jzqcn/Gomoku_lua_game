-- 五子棋游戏 - usagi项目
-- 人机博弈：可选先后手

local BOARD_SIZE = 15
local CELL_SIZE = 24
local BOARD_MARGIN = 30

local EMPTY = 0
local BLACK = 1
local WHITE = 2

local PHASE_MENU = 0
local PHASE_PLAYING = 1
local PHASE_PLAYER_WIN = 2
local PHASE_AI_WIN = 3
local PHASE_DRAW = 4

-- 方向常量（8方向，成对排列：每对是相反方向）
local DIRS = {
    {-1, 0}, {1, 0},   -- 上下
    {-1, 1}, {1, -1},  -- 右上左下
    {0, 1},  {0, -1},  -- 右左
    {1, 1},  {-1, -1}, -- 右下左上
}
local DIRS_4 = {
    {1, 0}, {1, -1}, {0, 1}, {1, 1}
}

-- ========== 国际化 ==========
local L = {
    zh = {
        title = "五子棋",
        turn_order = "先后手选择:",
        player_first = "玩家先下(执黑)",
        ai_first = "电脑先下(执黑)",
        start = "开始游戏",
        restart = "重新开始",
        lang_btn = "EN",
        rules = "--- 规则 ---",
        rule_five = "五子连珠为胜",
        rule_black = "先手执黑棋",
        you_black = "你执黑先手",
        you_white = "你执白后手",
        ai_thinking = "AI思考中...",
        your_turn = "轮到你了!",
        ai_turn = "AI回合",
        you_win = "你赢了!",
        ai_win = "AI赢了!",
        draw = "平局!",
        moves = "步数: ",
        time = "时间: ",
        controls = "--- 操作 ---",
        mouse_place = "鼠标: 落子",
        click_restart = "点击重新开始",
    },
    en = {
        title = "Gomoku",
        turn_order = "Turn order:",
        player_first = "Player(Black)",
        ai_first = "AI(Black)",
        start = "Start",
        restart = "Restart",
        lang_btn = "中文",
        rules = "--- Rules ---",
        rule_five = "5 in a row wins",
        rule_black = "First plays Black",
        you_black = "You: Black",
        you_white = "You: White",
        ai_thinking = "AI thinking...",
        your_turn = "Your turn!",
        ai_turn = "AI's turn",
        you_win = "You win!",
        ai_win = "AI wins!",
        draw = "Draw!",
        moves = "Moves: ",
        time = "Time: ",
        controls = "--- Controls ---",
        mouse_place = "Mouse: Place",
        click_restart = "Click restart",
    },
}

function T(key)
    return L[State.lang][key] or key
end

State = {
    board = {},
    phase = PHASE_MENU,
    moves = 0,
    start_time = 0,
    elapsed_time = 0,
    last_move = nil,
    ai_thinking = false,
    ai_delay = 0,
    -- 先后手设置
    first_player = 1,     -- 1=玩家先下, 2=电脑先下
    player_color = BLACK,  -- 玩家棋色
    ai_color = WHITE,      -- AI棋色
    lang = "zh",           -- 语言: zh=中文, en=英文
}

function _config()
    return {
        name = "五子棋游戏",
        game_width = 550,
        game_height = 400,
        pixel_perfect = false
    }
end

function _init()
    State.phase = PHASE_MENU
    State.first_player = 1
    State.moves = 0
    State.elapsed_time = 0
    State.last_move = nil
    State.ai_thinking = false
    State.ai_delay = 0
    input.set_mouse_visible(true)

    for i = 0, BOARD_SIZE - 1 do
        State.board[i] = {}
        for j = 0, BOARD_SIZE - 1 do
            State.board[i][j] = EMPTY
        end
    end
end

-- 开始游戏（从菜单进入）
function start_game()
    for i = 0, BOARD_SIZE - 1 do
        State.board[i] = {}
        for j = 0, BOARD_SIZE - 1 do
            State.board[i][j] = EMPTY
        end
    end

    -- 设置棋色：先手执黑，后手执白
    if State.first_player == 1 then
        State.player_color = BLACK
        State.ai_color = WHITE
    else
        State.player_color = WHITE
        State.ai_color = BLACK
    end

    State.phase = PHASE_PLAYING
    State.moves = 0
    State.start_time = usagi.elapsed
    State.elapsed_time = 0
    State.last_move = nil
    State.ai_thinking = false
    State.ai_delay = 0
    -- 电脑先下时，AI立刻落第一子
    if State.first_player == 2 then
        State.ai_thinking = true
        State.ai_delay = 0.3
    end
end

-- ========== 更新逻辑 ==========

function _update(dt)
    -- 更新计时
    if State.phase == PHASE_PLAYING then
        State.elapsed_time = usagi.elapsed - State.start_time
    end

    -- AI思考延迟
    if State.ai_thinking then
        State.ai_delay = State.ai_delay - dt
        if State.ai_delay <= 0 then
            ai_make_move()
        end
        return
    end

    -- 鼠标点击处理
    if input.mouse_pressed(input.MOUSE_LEFT) then
        local mx, my = input.mouse()
        local panel_x = 402
        local panel_y = 18

        -- 重新开始按钮（所有阶段）
        local restart_y = (State.phase == PHASE_MENU) and (panel_y + 150) or (panel_y + 132)
        if point_in_rect(mx, my, {x = panel_x + 10, y = restart_y, w = 128, h = 32}) then
            _init()
            return
        end

        -- 切换语言按钮（所有阶段）
        local lang_y = (State.phase == PHASE_MENU) and (panel_y + 186) or (panel_y + 168)
        if point_in_rect(mx, my, {x = panel_x + 10, y = lang_y, w = 128, h = 28}) then
            State.lang = (State.lang == "zh") and "en" or "zh"
            return
        end

        if State.phase == PHASE_MENU then
            -- 先手选项
            if point_in_rect(mx, my, {x = panel_x + 5, y = panel_y + 52, w = 138, h = 22}) then
                State.first_player = 1
            elseif point_in_rect(mx, my, {x = panel_x + 5, y = panel_y + 74, w = 138, h = 22}) then
                State.first_player = 2
            -- 开始游戏按钮
            elseif point_in_rect(mx, my, {x = panel_x + 10, y = panel_y + 110, w = 128, h = 36}) then
                start_game()
            end
        elseif State.phase == PHASE_PLAYING then
            -- 玩家落子
            player_click(mx, my)
        end
    end

    -- Z键重新开始（游戏结束后）
    if input.pressed(input.BTN1) and State.phase ~= PHASE_PLAYING and State.phase ~= PHASE_MENU then
        _init()
    end
end

-- ========== 菜单交互 ==========

function point_in_rect(px, py, rect)
    return px >= rect.x and px < rect.x + rect.w and py >= rect.y and py < rect.y + rect.h
end

-- ========== 玩家交互 ==========

function player_click(mx, my)
    local col = math.floor((mx - BOARD_MARGIN) / CELL_SIZE + 0.5)
    local row = math.floor((my - BOARD_MARGIN) / CELL_SIZE + 0.5)

    if col < 0 or col >= BOARD_SIZE or row < 0 or row >= BOARD_SIZE then return end
    if State.board[row][col] ~= EMPTY then return end

    -- 放置玩家棋子
    State.board[row][col] = State.player_color
    State.last_move = {row = row, col = col}
    State.moves = State.moves + 1

    -- 检查玩家获胜
    if check_win(row, col, State.player_color) then
        State.phase = PHASE_PLAYER_WIN
        return
    end

    -- 检查平局
    if State.moves >= BOARD_SIZE * BOARD_SIZE then
        State.phase = PHASE_DRAW
        return
    end

    -- 启动AI思考
    State.ai_thinking = true
    State.ai_delay = 0.05
end

function ai_make_move()
    local best_row, best_col = ai_find_best_move()

    if best_row < 0 then
        State.phase = PHASE_DRAW
        State.ai_thinking = false
        return
    end

    -- 放置AI棋子
    State.board[best_row][best_col] = State.ai_color
    State.last_move = {row = best_row, col = best_col}
    State.moves = State.moves + 1
    State.ai_thinking = false

    -- 检查AI获胜
    if check_win(best_row, best_col, State.ai_color) then
        State.phase = PHASE_AI_WIN
        return
    end

    -- 检查平局
    if State.moves >= BOARD_SIZE * BOARD_SIZE then
        State.phase = PHASE_DRAW
    end
end

-- ========== 获胜检测 ==========

function check_win(row, col, color)
    local j = 1
    while j <= #DIRS do
        local count = 1
        local dr, dc = DIRS[j][1], DIRS[j][2]
        local r, c = row + dr, col + dc
        while r >= 0 and r < BOARD_SIZE and c >= 0 and c < BOARD_SIZE and State.board[r][c] == color do
            count = count + 1
            r = r + dr; c = c + dc
        end
        dr, dc = DIRS[j + 1][1], DIRS[j + 1][2]
        r, c = row + dr, col + dc
        while r >= 0 and r < BOARD_SIZE and c >= 0 and c < BOARD_SIZE and State.board[r][c] == color do
            count = count + 1
            r = r + dr; c = c + dc
        end
        if count >= 5 then return true end
        j = j + 2
    end
    return false
end

function check_win_on_board(row, col, color)
    local j = 1
    while j <= #DIRS do
        local count = 1
        for a = 0, 1 do
            local idx = j + a
            local dr, dc = DIRS[idx][1], DIRS[idx][2]
            local r, c = row + dr, col + dc
            while r >= 0 and r < BOARD_SIZE and c >= 0 and c < BOARD_SIZE and State.board[r][c] == color do
                count = count + 1
                r = r + dr; c = c + dc
            end
        end
        if count >= 5 then return true end
        j = j + 2
    end
    return false
end

-- ========== AI算法（强化版） ==========

local S_WIN = 100000
local S_OPEN4 = 10000
local S_F4 = 1500
local S_OPEN3 = 1500
local S_F3 = 200
local S_OPEN2 = 200
local S_F2 = 20

local SEARCH_DEPTH = 4
local DEPTH_LIMITS = {15, 10, 10}

-- 快速单点评分
function ai_point_score(r, c, color)
    local score = 0
    local open3s = 0
    local f4s = 0

    local j = 1
    while j <= #DIRS do
        local count = 1
        local open_ends = 0
        for a = 0, 1 do
            local idx = j + a
            local dr, dc = DIRS[idx][1], DIRS[idx][2]
            local nr, nc = r + dr, c + dc
            while nr >= 0 and nr < BOARD_SIZE and nc >= 0 and nc < BOARD_SIZE and State.board[nr][nc] == color do
                count = count + 1
                nr = nr + dr; nc = nc + dc
            end
            if nr >= 0 and nr < BOARD_SIZE and nc >= 0 and nc < BOARD_SIZE and State.board[nr][nc] == EMPTY then
                open_ends = open_ends + 1
            end
        end
        j = j + 2

        if count >= 5 then score = score + S_WIN
        elseif count == 4 then
            if open_ends == 2 then score = score + S_OPEN4
            elseif open_ends == 1 then score = score + S_F4; f4s = f4s + 1 end
        elseif count == 3 then
            if open_ends == 2 then score = score + S_OPEN3; open3s = open3s + 1
            elseif open_ends == 1 then score = score + S_F3 end
        elseif count == 2 then
            if open_ends == 2 then score = score + S_OPEN2
            elseif open_ends == 1 then score = score + S_F2 end
        elseif count == 1 then
            score = score + open_ends * 3
        end
    end

    -- 跳棋模式
    for k = 1, #DIRS_4 do
        local dr, dc = DIRS_4[k][1], DIRS_4[k][2]
        local record = {}
        record[#record + 1] = color
        local nr, nc = r, c
        for step = 1, 4 do
            nr = nr + dr; nc = nc + dc
            if nr < 0 or nr >= BOARD_SIZE or nc < 0 or nc >= BOARD_SIZE then break end
            record[#record + 1] = State.board[nr][nc]
        end
        if #record == 5 then
            local empty_cnt = 0
            local color_cnt = 0
            for _, v in ipairs(record) do
                if v == EMPTY then empty_cnt = empty_cnt + 1 end
                if v == color then color_cnt = color_cnt + 1 end
            end
            if empty_cnt == 1 and color_cnt == 4 then
                if record[2] == EMPTY or record[4] == EMPTY then score = score + S_F4; f4s = f4s + 1 end
                if record[3] == EMPTY then score = score + S_OPEN3; open3s = open3s + 1 end
            end
            if empty_cnt == 2 and color_cnt == 3 then score = score + S_F3 end
        end
    end

    if f4s >= 2 then score = score + S_OPEN4 end
    if open3s >= 2 then score = score + S_OPEN4 end
    if f4s >= 1 and open3s >= 1 then score = score + S_OPEN4 end

    return score
end

-- 生成候选位
function ai_gen_candidates(limit)
    local ac = State.ai_color
    local pc = State.player_color
    local candidates = {}
    local visited = {}

    for i = 0, BOARD_SIZE - 1 do
        for j = 0, BOARD_SIZE - 1 do
            if State.board[i][j] == EMPTY then goto next_cell end
            for _, dir in ipairs(DIRS) do
                for step = 1, 2 do
                    local r = i + dir[1] * step
                    local c = j + dir[2] * step
                    if r < 0 or r >= BOARD_SIZE or c < 0 or c >= BOARD_SIZE then break end
                    if State.board[r][c] ~= EMPTY then break end
                    local key = r * BOARD_SIZE + c
                    if not visited[key] then
                        visited[key] = true
                        State.board[r][c] = ac
                        local attack = ai_point_score(r, c, ac)
                        State.board[r][c] = EMPTY
                        State.board[r][c] = pc
                        local defense = ai_point_score(r, c, pc)
                        State.board[r][c] = EMPTY
                        local center_bonus = math.max(0, 14 - math.abs(r - 7) - math.abs(c - 7))
                        candidates[#candidates + 1] = {r, c, attack + defense + center_bonus}
                    end
                end
            end
            ::next_cell::
        end
    end

    table.sort(candidates, function(a, b) return a[3] > b[3] end)

    if limit and #candidates > limit then
        local trimmed = {}
        for idx = 1, limit do trimmed[idx] = candidates[idx] end
        return trimmed
    end
    return candidates
end

-- 棋面全局评估（返回AI视角得分：正=AI有利）
function ai_evaluate()
    local ai_score = 0
    local player_score = 0

    for row = 0, BOARD_SIZE - 1 do
        for col = 0, BOARD_SIZE - 1 do
            local color = State.board[row][col]
            if color == EMPTY then goto continue end

            local ps = 0
            local open3s = 0
            local f4s = 0

            local j = 1
            while j <= #DIRS do
                local count = 1
                local open_ends = 0
                for a = 0, 1 do
                    local idx = j + a
                    local dr, dc = DIRS[idx][1], DIRS[idx][2]
                    local nr, nc = row + dr, col + dc
                    while nr >= 0 and nr < BOARD_SIZE and nc >= 0 and nc < BOARD_SIZE and State.board[nr][nc] == color do
                        count = count + 1
                        nr = nr + dr; nc = nc + dc
                    end
                    if nr >= 0 and nr < BOARD_SIZE and nc >= 0 and nc < BOARD_SIZE and State.board[nr][nc] == EMPTY then
                        open_ends = open_ends + 1
                    end
                end
                j = j + 2
                if count >= 5 then ps = ps + S_WIN
                elseif count == 4 then
                    if open_ends == 2 then ps = ps + S_OPEN4
                    elseif open_ends == 1 then ps = ps + S_F4; f4s = f4s + 1 end
                elseif count == 3 then
                    if open_ends == 2 then ps = ps + S_OPEN3; open3s = open3s + 1
                    elseif open_ends == 1 then ps = ps + S_F3 end
                elseif count == 2 then
                    if open_ends == 2 then ps = ps + S_OPEN2
                    elseif open_ends == 1 then ps = ps + S_F2 end
                end
            end

            for k = 1, #DIRS_4 do
                local dr, dc = DIRS_4[k][1], DIRS_4[k][2]
                local record = {}
                record[#record + 1] = color
                local nr, nc = row, col
                for step = 1, 4 do
                    nr = nr + dr; nc = nc + dc
                    if nr < 0 or nr >= BOARD_SIZE or nc < 0 or nc >= BOARD_SIZE then break end
                    record[#record + 1] = State.board[nr][nc]
                end
                if #record == 5 then
                    local empty_cnt = 0
                    local color_cnt = 0
                    for _, v in ipairs(record) do
                        if v == EMPTY then empty_cnt = empty_cnt + 1 end
                        if v == color then color_cnt = color_cnt + 1 end
                    end
                    if empty_cnt == 1 and color_cnt == 4 then
                        if record[2] == EMPTY or record[4] == EMPTY then ps = ps + S_F4; f4s = f4s + 1 end
                        if record[3] == EMPTY then ps = ps + S_OPEN3; open3s = open3s + 1 end
                    end
                    if empty_cnt == 2 and color_cnt == 3 then ps = ps + S_F3 end
                end
            end

            if f4s >= 2 then ps = ps + S_OPEN4 end
            if open3s >= 2 then ps = ps + S_OPEN4 end
            if f4s >= 1 and open3s >= 1 then ps = ps + S_OPEN4 end

            if color == State.ai_color then ai_score = ai_score + ps
            else player_score = player_score + ps end

            ::continue::
        end
    end
    return ai_score - player_score
end

-- Alpha-Beta搜索（AI视角：正=好，负=坏）
function ai_search(color, depth, alpha, beta, candidates)
    if depth >= SEARCH_DEPTH then
        return ai_evaluate()
    end

    local limit = DEPTH_LIMITS[depth] or 10
    local is_ai = (color == State.ai_color)
    local best_val
    local searched = 0

    if is_ai then
        best_val = -100000000
        for _, pos in ipairs(candidates) do
            local i, j = pos[1], pos[2]
            if State.board[i][j] ~= EMPTY then goto skip end
            searched = searched + 1
            if searched > limit then break end

            State.board[i][j] = color
            if check_win_on_board(i, j, color) then
                State.board[i][j] = EMPTY
                return 100000000 - depth
            end
            local val = ai_search(State.player_color, depth + 1, alpha, beta, candidates)
            State.board[i][j] = EMPTY

            if val > best_val then best_val = val end
            if val > alpha then alpha = val end
            if alpha >= beta then return alpha end
            ::skip::
        end
        if searched == 0 then return ai_evaluate() end
        return best_val
    else
        best_val = 100000000
        for _, pos in ipairs(candidates) do
            local i, j = pos[1], pos[2]
            if State.board[i][j] ~= EMPTY then goto skip end
            searched = searched + 1
            if searched > limit then break end

            State.board[i][j] = color
            if check_win_on_board(i, j, color) then
                State.board[i][j] = EMPTY
                return -100000000 + depth
            end
            local val = ai_search(State.ai_color, depth + 1, alpha, beta, candidates)
            State.board[i][j] = EMPTY

            if val < best_val then best_val = val end
            if val < beta then beta = val end
            if alpha >= beta then return beta end
            ::skip::
        end
        if searched == 0 then return ai_evaluate() end
        return best_val
    end
end

-- 找到AI最佳落子位置
function ai_find_best_move()
    local ac = State.ai_color
    local pc = State.player_color

    if State.moves == 0 then return 7, 7 end

    local all_cands = ai_gen_candidates(nil)

    -- 1. AI立即获胜
    for _, pos in ipairs(all_cands) do
        local i, j = pos[1], pos[2]
        State.board[i][j] = ac
        if check_win_on_board(i, j, ac) then
            State.board[i][j] = EMPTY
            return i, j
        end
        State.board[i][j] = EMPTY
    end

    -- 2. 防守对手立即获胜
    for _, pos in ipairs(all_cands) do
        local i, j = pos[1], pos[2]
        State.board[i][j] = pc
        if check_win_on_board(i, j, pc) then
            State.board[i][j] = EMPTY
            return i, j
        end
        State.board[i][j] = EMPTY
    end

    -- 3. 创造必胜棋型
    for _, pos in ipairs(all_cands) do
        local i, j = pos[1], pos[2]
        State.board[i][j] = ac
        local score = ai_point_score(i, j, ac)
        State.board[i][j] = EMPTY
        if score >= S_OPEN4 then return i, j end
    end

    -- 4. 防守对手必胜棋型
    for _, pos in ipairs(all_cands) do
        local i, j = pos[1], pos[2]
        State.board[i][j] = pc
        local score = ai_point_score(i, j, pc)
        State.board[i][j] = EMPTY
        if score >= S_OPEN4 then return i, j end
    end

    -- 5. Alpha-Beta深度搜索
    local candidates = ai_gen_candidates(20)
    if #candidates == 0 then return -1, -1 end

    local best_row = candidates[1][1]
    local best_col = candidates[1][2]
    local best_value = -100000000
    local alpha = -100000000
    local beta = 100000000

    for _, pos in ipairs(candidates) do
        local i, j = pos[1], pos[2]
        State.board[i][j] = ac
        if check_win_on_board(i, j, ac) then
            State.board[i][j] = EMPTY
            return i, j
        end
        local v = ai_search(pc, 1, alpha, beta, candidates)
        State.board[i][j] = EMPTY
        if v > best_value then
            best_value = v
            best_row = i
            best_col = j
        end
        if v > alpha then alpha = v end
    end

    return best_row, best_col
end

-- ========== 绘制函数 ==========

function _draw(_dt)
    gfx.clear(gfx.COLOR_PEACH)

    draw_board_background()
    draw_board_grid()
    draw_pieces()
    if State.last_move then draw_last_move_marker() end
    draw_game_info()

    if State.phase ~= PHASE_MENU and State.phase ~= PHASE_PLAYING then
        draw_game_result()
    end

    draw_hover_preview()
end

-- ========== UI绘制 ==========

function draw_radio_button(cx, cy, selected)
    local r = 8
    gfx.circ(cx, cy, r, gfx.COLOR_WHITE)
    if selected then
        gfx.circ_fill(cx, cy, r - 3, gfx.COLOR_YELLOW)
    end
end

function draw_button(x, y, w, h, text, color)
    gfx.rect_fill(x, y, w, h, color)
    gfx.rect(x, y, w, h, gfx.COLOR_WHITE)
    local tw = usagi.measure_text(text)
    gfx.text(text, x + (w - tw) / 2, y + (h - 12) / 2, gfx.COLOR_WHITE)
end

-- ========== 游戏绘制 ==========

function draw_board_background()
    gfx.rect_fill(BOARD_MARGIN - 12, BOARD_MARGIN - 12,
        BOARD_SIZE * CELL_SIZE + 24, BOARD_SIZE * CELL_SIZE + 24,
        gfx.COLOR_BROWN)
end

function draw_board_grid()
    for i = 0, BOARD_SIZE - 1 do
        local y = BOARD_MARGIN + i * CELL_SIZE
        gfx.line(BOARD_MARGIN, y, BOARD_MARGIN + (BOARD_SIZE - 1) * CELL_SIZE, y, gfx.COLOR_BLACK)
    end
    for i = 0, BOARD_SIZE - 1 do
        local x = BOARD_MARGIN + i * CELL_SIZE
        gfx.line(x, BOARD_MARGIN, x, BOARD_MARGIN + (BOARD_SIZE - 1) * CELL_SIZE, gfx.COLOR_BLACK)
    end
    local star_points = {{3, 3}, {3, 11}, {11, 3}, {11, 11}, {7, 7}}
    for _, point in ipairs(star_points) do
        local x = BOARD_MARGIN + point[1] * CELL_SIZE
        local y = BOARD_MARGIN + point[2] * CELL_SIZE
        gfx.circ_fill(x, y, 3, gfx.COLOR_BLACK)
    end
end

function draw_pieces()
    for row = 0, BOARD_SIZE - 1 do
        for col = 0, BOARD_SIZE - 1 do
            if State.board[row][col] ~= EMPTY then
                local x = BOARD_MARGIN + col * CELL_SIZE
                local y = BOARD_MARGIN + row * CELL_SIZE
                local radius = CELL_SIZE * 0.42

                if State.board[row][col] == BLACK then
                    gfx.circ_fill(x, y, radius, gfx.COLOR_BLACK)
                else
                    gfx.circ_fill(x, y, radius, gfx.COLOR_WHITE)
                    gfx.circ(x, y, radius, gfx.COLOR_BLACK)
                end
            end
        end
    end
end

function draw_last_move_marker()
    local x = BOARD_MARGIN + State.last_move.col * CELL_SIZE
    local y = BOARD_MARGIN + State.last_move.row * CELL_SIZE
    gfx.circ_fill(x, y, 3, gfx.COLOR_RED)
end

function draw_game_info()
    local panel_x = 402
    local panel_y = 18
    local panel_w = 148
    local panel_h = 382
    gfx.rect_fill(panel_x, panel_y, panel_w, panel_h, gfx.COLOR_LIGHT_GRAY)
    gfx.rect(panel_x, panel_y, panel_w, panel_h, gfx.COLOR_DARK_GRAY)

    -- 标题
    gfx.text(T("title"), panel_x + 10, panel_y + 10, gfx.COLOR_BLACK)

    if State.phase == PHASE_MENU then
        -- 先后手选择
        gfx.text(T("turn_order"), panel_x + 5, panel_y + 35, gfx.COLOR_DARK_GRAY)

        local r1_selected = (State.first_player == 1)
        draw_radio_button(panel_x + 15, panel_y + 60, r1_selected)
        gfx.text(T("player_first"), panel_x + 28, panel_y + 55, r1_selected and gfx.COLOR_DARK_GREEN or gfx.COLOR_BLACK)

        local r2_selected = (State.first_player == 2)
        draw_radio_button(panel_x + 15, panel_y + 82, r2_selected)
        gfx.text(T("ai_first"), panel_x + 28, panel_y + 77, r2_selected and gfx.COLOR_DARK_GREEN or gfx.COLOR_BLACK)

        -- 开始游戏按钮
        draw_button(panel_x + 10, panel_y + 110, 128, 36, T("start"), gfx.COLOR_DARK_GREEN)

        -- 重新开始按钮
        draw_button(panel_x + 10, panel_y + 150, 128, 32, T("restart"), gfx.COLOR_DARK_GRAY)

        -- 切换语言按钮
        draw_button(panel_x + 10, panel_y + 186, 128, 28, T("lang_btn"), gfx.COLOR_DARK_GRAY)

        -- 规则说明
        gfx.text(T("rules"), panel_x + 5, panel_y + 230, gfx.COLOR_DARK_GRAY)
        gfx.text(T("rule_five"), panel_x + 5, panel_y + 250, gfx.COLOR_BLACK)
        gfx.text(T("rule_black"), panel_x + 5, panel_y + 270, gfx.COLOR_BLACK)
    else
        -- 先后手信息
        if State.first_player == 1 then
            gfx.text(T("you_black"), panel_x + 5, panel_y + 32, gfx.COLOR_DARK_GRAY)
        else
            gfx.text(T("you_white"), panel_x + 5, panel_y + 32, gfx.COLOR_DARK_GRAY)
        end

        -- 当前状态
        if State.ai_thinking then
            gfx.text(T("ai_thinking"), panel_x + 5, panel_y + 57, gfx.COLOR_RED)
        elseif State.phase == PHASE_PLAYING then
            local is_player_turn = (State.moves % 2 == 0 and State.first_player == 1) or
                                   (State.moves % 2 == 1 and State.first_player == 2)
            if is_player_turn then
                gfx.text(T("your_turn"), panel_x + 5, panel_y + 57, gfx.COLOR_DARK_GREEN)
            else
                gfx.text(T("ai_turn"), panel_x + 5, panel_y + 57, gfx.COLOR_RED)
            end
        elseif State.phase == PHASE_PLAYER_WIN then
            gfx.text(T("you_win"), panel_x + 5, panel_y + 57, gfx.COLOR_YELLOW)
        elseif State.phase == PHASE_AI_WIN then
            gfx.text(T("ai_win"), panel_x + 5, panel_y + 57, gfx.COLOR_RED)
        elseif State.phase == PHASE_DRAW then
            gfx.text(T("draw"), panel_x + 5, panel_y + 57, gfx.COLOR_WHITE)
        end

        -- 步数
        gfx.text(T("moves") .. State.moves, panel_x + 5, panel_y + 85, gfx.COLOR_BLACK)

        -- 时间
        local minutes = math.floor(State.elapsed_time / 60)
        local seconds = math.floor(State.elapsed_time % 60)
        gfx.text(T("time") .. string.format("%02d:%02d", minutes, seconds), panel_x + 5, panel_y + 105, gfx.COLOR_BLACK)

        -- 重新开始按钮
        draw_button(panel_x + 10, panel_y + 132, 128, 32, T("restart"), gfx.COLOR_DARK_GRAY)

        -- 切换语言按钮
        draw_button(panel_x + 10, panel_y + 168, 128, 28, T("lang_btn"), gfx.COLOR_DARK_GRAY)

        -- 操作提示
        gfx.text(T("controls"), panel_x + 5, panel_y + 210, gfx.COLOR_DARK_GRAY)
        gfx.text(T("mouse_place"), panel_x + 5, panel_y + 230, gfx.COLOR_BLACK)

        -- 规则说明
        gfx.text(T("rules"), panel_x + 5, panel_y + 260, gfx.COLOR_DARK_GRAY)
        gfx.text(T("rule_five"), panel_x + 5, panel_y + 280, gfx.COLOR_BLACK)
    end
end

function draw_game_result()
    gfx.rect_fill(60, 80, 300, 100, gfx.COLOR_DARK_GRAY)

    local result_text = ""
    local result_color = gfx.COLOR_WHITE
    if State.phase == PHASE_PLAYER_WIN then
        result_text = T("you_win")
        result_color = gfx.COLOR_YELLOW
    elseif State.phase == PHASE_AI_WIN then
        result_text = T("ai_win")
        result_color = gfx.COLOR_RED
    elseif State.phase == PHASE_DRAW then
        result_text = T("draw")
        result_color = gfx.COLOR_WHITE
    end

    local w = usagi.measure_text(result_text)
    gfx.text(result_text, 210 - w / 2, 95, result_color)
    gfx.text(T("click_restart"), 145, 120, gfx.COLOR_WHITE)
end

function draw_hover_preview()
    if State.phase ~= PHASE_PLAYING or State.ai_thinking then return end

    local mx, my = input.mouse()
    local col = math.floor((mx - BOARD_MARGIN) / CELL_SIZE + 0.5)
    local row = math.floor((my - BOARD_MARGIN) / CELL_SIZE + 0.5)

    if col < 0 or col >= BOARD_SIZE or row < 0 or row >= BOARD_SIZE then return end
    if State.board[row][col] ~= EMPTY then return end

    local x = BOARD_MARGIN + col * CELL_SIZE
    local y = BOARD_MARGIN + row * CELL_SIZE
    local radius = CELL_SIZE * 0.35

    if State.player_color == BLACK then
        gfx.circ_fill(x, y, radius, gfx.COLOR_BLACK)
    else
        gfx.circ_fill(x, y, radius, gfx.COLOR_WHITE)
        gfx.circ(x, y, radius, gfx.COLOR_BLACK)
    end
end