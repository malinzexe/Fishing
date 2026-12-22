-- เกมตกปลา: โหลดรูปและข้อความจาก GitHub
display.setStatusBar(display.HiddenStatusBar)
math.randomseed(os.time())

local BASE = "https://raw.githubusercontent.com/malinzexe/tarot/main/fish/"
local TMP = system.TemporaryDirectory
local CX = display.contentCenterX

local splash = audio.loadSound("splash.wav")
local bite = audio.loadSound("bite.wav")
local win = audio.loadSound("win.wav")

local screen, score, caught = nil, 0, {}
local showLake, showFish, showBook

local bg = display.newRect(CX, 240, 400, 600)
bg:setFillColor(0.08, 0.3, 0.5)

local function newScreen()
    timer.cancel("game")
    transition.cancel("game")
    display.remove(screen)
    screen = display.newGroup()
    return screen
end

local function label(g, str, x, y, size, width)
    return display.newText({ parent = g, text = str, x = x, y = y, width = width,
        font = native.systemFont, fontSize = size, align = "center" })
end

local function button(g, str, y, action)
    local b = display.newRoundedRect(g, CX, y, 200, 40, 10)
    b:setFillColor(0.95, 0.55, 0.15)
    local t = label(g, str, CX, y, 17)
    b:addEventListener("tap", function()
        timer.performWithDelay(10, action)
        return true
    end)
    return t
end

-- ดาวน์โหลดไฟล์ (ถ้ามีแล้วไม่โหลดซ้ำ)
local function fetch(name, done)
    local path = system.pathForFile(name, TMP)
    local f = io.open(path, "rb")
    if f then f:close() return done(true) end
    network.download(BASE .. name, "GET", function(e)
        if e.phase ~= "ended" then return end
        local ok = not e.isError and e.status == 200
        if not ok then os.remove(path) end
        done(ok)
    end, name, TMP)
end

local function addImage(g, n, x, y, w, h)
    fetch(n .. ".png", function(ok)
        if not g.parent then return end
        if ok then display.newImageRect(g, n .. ".png", TMP, w, h).x = x
            g[g.numChildren].y = y
        else label(g, "โหลดรูปไม่ได้", x, y, 12) end
    end)
end

-- ไฟล์ข้อความ: บรรทัด 1 ชื่อ, 2 ข้อมูล, 3 คะแนน
local function loadText(g, n, done)
    fetch(n .. ".txt", function(ok)
        if not g.parent then return end
        if not ok then return done("โหลดข้อความไม่ได้", "ตรวจสอบอินเทอร์เน็ต", 0) end
        local lines = {}
        for line in io.lines(system.pathForFile(n .. ".txt", TMP)) do
            lines[#lines + 1] = line:gsub("\r", "")
        end
        done(lines[1], lines[2], tonumber(lines[3]) or 0)
    end)
end

-- สุ่มปลา: ฉลาม (หมายเลข 10) ออกยาก
local function randomFish()
    if math.random(100) <= 5 then return 10 end
    return math.random(9)
end

-- หน้า 1: บ่อตกปลา
function showLake()
    local g = newScreen()
    local state = "idle"
    label(g, "เกมตกปลา", CX, 35, 28)
    label(g, "คะแนน: " .. score, CX, 70, 18)
    local water = display.newRect(g, CX, 250, 400, 220)
    water:setFillColor(0.15, 0.55, 0.75)
    local line = display.newLine(g, CX, 100, CX, 190)
    line.strokeWidth = 2
    local float = display.newCircle(g, CX, 190, 12)
    float:setFillColor(1, 0.2, 0.2)
    local info = label(g, "กดเหวี่ยงเบ็ดเพื่อเริ่ม", CX, 300, 17, 290)
    local btnText
    btnText = button(g, "เหวี่ยงเบ็ด", 395, function()
        if state == "idle" then
            state = "wait"
            audio.play(splash)
            btnText.text = "ดึงเบ็ด!"
            info.text = "รอปลากินเบ็ด..."
            transition.to(float, { time = 500, y = 230, iterations = 0, tag = "game" })
            timer.performWithDelay(math.random(1500, 4000), function()
                state = "bite"
                audio.play(bite)
                info.text = "ปลากินเบ็ดแล้ว! รีบดึง!"
                float.y = 270
                transition.cancel("game")
                timer.performWithDelay(1500, function()
                    state = "idle"
                    float.y = 190
                    btnText.text = "เหวี่ยงเบ็ด"
                    info.text = "ช้าไป ปลาหนีแล้ว"
                end, 1, "game")
            end, 1, "game")
        elseif state == "wait" then
            timer.cancel("game")
            transition.cancel("game")
            state = "idle"
            float.y = 190
            btnText.text = "เหวี่ยงเบ็ด"
            info.text = "ดึงเร็วไป ลองใหม่"
        else
            showFish(randomFish(), true)
        end
    end)
    button(g, "สมุดสะสมปลา", 445, showBook)
end

-- หน้า 2: ข้อมูลปลา
function showFish(n, isNew)
    local g = newScreen()
    label(g, isNew and "ตกได้แล้ว!" or "ข้อมูลปลา", CX, 40, 24)
    addImage(g, n, CX, 160, 240, 160)
    local name = label(g, "กำลังโหลด...", CX, 270, 24, 300)
    local fact = label(g, "", CX, 330, 16, 280)
    if isNew then
        audio.play(win)
        caught[n] = (caught[n] or 0) + 1
    end
    loadText(g, n, function(t, f, p)
        name.text = t
        fact.text = f .. "\n+" .. p .. " คะแนน"
        if isNew then score = score + p isNew = false end
    end)
    button(g, "ตกปลาต่อ", 395, showLake)
    button(g, "สมุดสะสมปลา", 445, showBook)
end

-- หน้า 3: สมุดสะสม
function showBook()
    local g = newScreen()
    local total = 0
    for _ in pairs(caught) do total = total + 1 end
    label(g, "สมุดสะสม " .. total .. "/10", CX, 25, 22)
    for i = 1, 10 do
        local x = 85 + ((i - 1) % 2) * 150
        local y = 78 + math.floor((i - 1) / 2) * 76
        local cell = display.newGroup()
        g:insert(cell)
        local box = display.newRect(cell, x, y, 105, 70)
        box:setFillColor(0.78, 0.92, 0.98)
        if caught[i] then
            addImage(cell, i, x, y, 105, 70)
            cell:addEventListener("tap", function()
                timer.performWithDelay(10, function() showFish(i) end)
                return true
            end)
        else
            local q = label(cell, "?", x, y, 30)
            q:setFillColor(0.3)
        end
    end
    button(g, "กลับไปตกปลา", 450, showLake)
end

showLake()
