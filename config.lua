Config = {}

-- 玩家必須持有的「捕捉道具」及消耗數量
Config.RequiredItem = "rein"       -- 例如：麵包
Config.RequiredItemCount = 1

-- 需要連按的次數，才算成功「嘗試捕捉」一次
Config.RequiredPresses = 3

-- 連按之間的最大間隔（毫秒），超過則重新計算 / 失敗
Config.PressTimeout = 2000

-- PED 生成與行為設定
Config.CatchablePeds = {
    {
        model = "kirby",
        label = "星之卡比",
        catchChance = 3, -- 捕捉成功機率（％）
        rewards = {
            { item = "kirby_item",  label = "星之卡比召喚球", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "坐騎鑰匙碎片", chance = 95, min = 1,  max = 3 },
        }
    },
    {
        model = "BrnBear",
        label = "棕熊",
        catchChance = 15, -- 捕捉成功機率（％）
        rewards = {
            { item = "bear_item",  label = "棕熊召喚球", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "坐騎鑰匙碎片", chance = 95, min = 1,  max = 5 },
        }
    },
    {
        model = "horse",
        label = "馬匹",
        catchChance = 40, -- 捕捉成功機率（％）
        rewards = {
            { item = "horse_item",  label = "馬匹召喚球", chance = 7, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "坐騎鑰匙碎片", chance = 93, min = 1,  max = 3 },
        }
    },
    {
        model = "younghorse",
        label = "年輕馬匹",
        catchChance = 15, -- 捕捉成功機率（％）
        rewards = {
            { item = "younghorse_item",  label = "年輕馬匹召喚球", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "坐騎鑰匙碎片", chance = 95, min = 1,  max = 3 },
        }
    },
    {
        model = "rangehorse",
        label = "賽馬",
        catchChance = 10, -- 捕捉成功機率（％）
        rewards = {
            { item = "rangehorse_item",  label = "賽馬召喚球", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "坐騎鑰匙碎片", chance = 95, min = 1,  max = 3 },
        }
    },
    {
        model = "giuly_skelhorse",
        label = "殭屍戰馬",
        catchChance = 1, -- 捕捉成功機率（％）
        rewards = {
            { item = "zombiehorse_item",  label = "殭屍戰馬召喚球", chance = 1, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "坐騎鑰匙碎片", chance = 99, min = 1,  max = 15 },
        }
    },
    -- 可以再增加更多可捕捉的 PED ...
}

-- 生成區域
Config.SpawnZones = {
    {
        coords         = vector3(4843.9165039062, -4597.9521484375, 17.173532485962), -- 區域中心點
        radius         = 20.0,   -- 半徑
        spawnInterval  = 120,     -- 幾秒檢查一次
        maxPeds        = 3,      -- 區域內同時最多多少隨機 PED
        possiblePeds   = {
            { model = "kirby", chance = 100 },
        }
    },
    {
        coords         = vector3(-782.86761474609, 1911.1505126953, 168.23004150391), -- 區域中心點
        radius         = 20.0,   -- 半徑
        spawnInterval  = 120,     -- 幾秒檢查一次
        maxPeds        = 2,      -- 區域內同時最多多少隨機 PED
        possiblePeds   = {
            { model = "BrnBear", chance = 100 },
        }
    },
    {
        coords         = vector3(2083.3684082031, 5089.5307617188, 44.148868560791), -- 區域中心點
        radius         = 20.0,   -- 半徑
        spawnInterval  = 120,     -- 幾秒檢查一次
        maxPeds        = 5,      -- 區域內同時最多多少隨機 PED
        possiblePeds   = {
            { model = "horse", chance = 50 },
            { model = "younghorse", chance = 25 },
            { model = "rangehorse", chance = 20 },
            { model = "giuly_skelhorse", chance = 5 },
        }
    },
    -- 可自行增加更多區域...
}

-- PED 生成時的設定
Config.PedWeapon       = "WEAPON_UNARMED"   -- 生成時是否給 PED 武器
Config.PedHostile      = false             -- PED 是否對玩家敵對
Config.FreezeSpawnedPeds = false           -- 生成後是否凍結（不會動）
Config.PedInvincible   = true              -- PED 是否無敵（true = 無敵）

-- 捕捉時所使用的動畫
Config.CaptureAnim = {
    dict     = "mini@repair",
    anim     = "fixing_a_player",
    duration = 5000 -- 動畫持續時間（毫秒）
}

-- 文字提示與互動距離
Config.Text = {
    floatingHelpHasItem = "按 ~y~[E]~w~ 來捕捉", -- 有道具時 PED 上方顯示
    floatingHelpNoItem  = "缺少捕捉工具",       -- 沒道具時 PED 上方顯示

    notEnoughItem   = "你沒有足夠的捕捉道具！",
    captureSuccess  = "捕捉成功！",
    captureFail     = "捕捉失敗！",
    capturing       = "正在嘗試捕捉...",
    capturingProg   = "繼續按 [E] 來捕捉...",
}

-- 多少距離內顯示 3D 文字 / 按 E 互動
Config.DrawDistance     = 10.0
Config.InteractDistance = 2.5
