fx_version 'cerulean'
game 'gta5'

author 'jonathan'
description 'Wildlife encounters and timed capture for ESX and OneSync'

dependencies { 'es_extended', '/onesync' }
shared_scripts { '@es_extended/imports.lua', 'config.lua' }
server_scripts { 'server/rules.lua', 'server/main.lua' }
client_script 'client/main.lua'

ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/app.js' }
