fx_version 'cerulean'
game 'gta5'

author 'jonathan'

-- 指定 NUI 入口頁面
ui_page 'html/index.html'

-- 需要被加載的檔案
files {
    'html/index.html',
    'html/style.css',
    'html/app.js'
}

shared_scripts {
    '@es_extended/locale.lua',
    '@es_extended/imports.lua',
    'config.lua',
    'locales/*.lua'
}

server_script 'server/main.lua'
client_script 'client/main.lua'
