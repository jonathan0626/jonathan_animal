---------------------------------------
-- server.lua
---------------------------------------

-- =========================================================================
-- Discord Webhook 設定
-- =========================================================================
local DiscordWebhookURL = "https://discord.com/api/webhooks/1349815494185582702/d-aXjjQfHG2xhB94YcFCztg7GdVbFi3Kou10iJ9CYttWPCD22wrloZShSWnWW--kuluJ" 

-- 這是用來發送訊息到 Discord 的小函式
local function sendToDiscord(title, description, color)
    -- color 為整數顏色 (十進位), 例如 3066993 = 藍色, 15158332 = 紅色 等
    local embed = {
        {
            ["title"] = title,
            ["description"] = description,
            ["color"] = color,       
            ["footer"] = {
                ["text"] = "Ped Capture Logs" 
            }
        }
    }
    PerformHttpRequest(
        DiscordWebhookURL,
        function(err, text, headers) end, 
        'POST', 
        json.encode({ embeds = embed }), 
        { ['Content-Type'] = 'application/json' }
    )
end

-- =========================================================================
-- 1) 資源啟動時，廣播給所有玩家清理舊的 PED
-- =========================================================================
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then
        return
    end
    Wait(1000)
    -- 通知所有 client 清理可能殘留的 ped
    TriggerClientEvent("esx_pedcapture:cleanupPeds", -1)
end)

-- =========================================================================
-- 2) 判斷玩家是否持有足夠的捕捉道具 (Callback 給 client)
-- =========================================================================
ESX.RegisterServerCallback("esx_pedcapture:hasRequiredItem", function(source, cb)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then
        cb(false)
        return
    end

    -- 檢查玩家道具數量
    local itemCount = xPlayer.getInventoryItem(Config.RequiredItem).count
    cb(itemCount >= Config.RequiredItemCount)
end)

-- =========================================================================
-- 3) 捕捉邏輯 (含 Discord Log)
-- =========================================================================
RegisterNetEvent("esx_pedcapture:tryCapture", function(pedModel, netId)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then 
        return 
    end

    -- 再次檢查玩家是否有足夠道具（避免 client 惡意呼叫）
    local itemCount = xPlayer.getInventoryItem(Config.RequiredItem).count
    if itemCount < Config.RequiredItemCount then
        TriggerClientEvent("esx_pedcapture:clientCaptureResult", src, false, Config.Text.notEnoughItem, netId)

        -- ★ Discord Log：捕捉失敗 (道具不足)
        local desc = ("玩家 **%s** (ID: %d) 嘗試捕捉，但道具不足\n需要[%s x %d]，實際持有 %d"):format(
            xPlayer.getName(), 
            src, 
            Config.RequiredItem, 
            Config.RequiredItemCount, 
            itemCount
        )
        sendToDiscord("捕捉失敗 - 道具不足", desc, 15158332) -- 紅色
        return
    end

    -- 扣除玩家指定數量的道具
    xPlayer.removeInventoryItem(Config.RequiredItem, Config.RequiredItemCount)

    -- 找出對應的 pedData
    local pedData
    for _, data in ipairs(Config.CatchablePeds) do
        if GetHashKey(data.model) == pedModel then
            pedData = data
            break
        end
    end

    -- 如果在 Config.CatchablePeds 裡找不到此 Ped 的設定，直接判定失敗
    if not pedData then
        TriggerClientEvent("esx_pedcapture:clientCaptureResult", src, false, Config.Text.captureFail, netId)

        -- ★ Discord Log：捕捉失敗 (找不到 pedData)
        local desc = ("玩家 **%s** (ID: %d) 嘗試捕捉未知的 PED (Hash: %s)\n找不到對應的 Config 設定。"):format(
            xPlayer.getName(), 
            src, 
            pedModel
        )
        sendToDiscord("捕捉失敗 - 未知PED", desc, 15158332) 
        return
    end

    -- 計算捕捉機率
    local rnd = math.random(0, 100)
    if rnd <= pedData.catchChance then
        -- [成功] -> 給予獎勵 (若有設定)
        local rewardLines = {} -- 用於記錄玩家最終獲得的物品清單

        for _, reward in ipairs(pedData.rewards) do
            local chanceRoll = math.random(0, 100)
            if chanceRoll <= reward.chance then
                local amount = math.random(reward.min, reward.max)
                if reward.item == "money" then
                    -- 若是給現金
                    xPlayer.addMoney(amount)
                    table.insert(rewardLines, ("💰 %s x %d"):format(reward.label or "Money", amount))
                else
                    -- 若是給一般物品
                    xPlayer.addInventoryItem(reward.item, amount)
                    table.insert(rewardLines, ("%s x %d"):format(reward.label or reward.item, amount))
                end
            end
        end

        -- 通知 client 成功 (捕捉流程上的成功)
        TriggerClientEvent("esx_pedcapture:clientCaptureResult", src, true, Config.Text.captureSuccess, netId)

        -- 同時在這裡向玩家顯示通知：拿到哪些物品
        if #rewardLines > 0 then
            -- 如果有獲得物品
            TriggerClientEvent("esx:showNotification", src,
                "恭喜，你獲得了： " .. table.concat(rewardLines, " ")
            )
        else
            -- 如果沒有獲得任何物品
            TriggerClientEvent("esx:showNotification", src, "你沒有拿到任何物品")
        end

        -- ★ Discord Log：捕捉成功
        local desc = ("玩家 **%s** (ID: %d) 成功捕捉了: **%s**\n"):format(
            xPlayer.getName(), 
            src, 
            (pedData.label or pedData.model)
        )
        if #rewardLines > 0 then
            desc = desc .. "獲得物品:\n - " .. table.concat(rewardLines, "\n - ")
        else
            desc = desc .. "但此次未獲得任何額外物品。"
        end
        sendToDiscord("捕捉成功", desc, 3066993) -- 綠/藍色

    else
        -- [失敗] => 不發獎勵
        TriggerClientEvent("esx_pedcapture:clientCaptureResult", src, false, Config.Text.captureFail, netId)

        -- ★ Discord Log：捕捉失敗 (純機率未中)
        local desc = ("玩家 **%s** (ID: %d) 嘗試捕捉 **%s** ，但未成功\n(隨機值 %d / 機率 %d%%)"):format(
            xPlayer.getName(), 
            src, 
            (pedData.label or pedData.model), 
            rnd, 
            pedData.catchChance
        )
        sendToDiscord("捕捉失敗", desc, 15158332) -- 紅色
    end
end)
