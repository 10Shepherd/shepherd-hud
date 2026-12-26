-- new-postals.json, old-postals.json or ocrp-postals.json
local postalMap = 'new-postals.json'

fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'shepherd-hud'
author '10Shepherd'
description 'Standalone location and vehicle HUD with built-in postals'
version '2.3.0'
repository 'https://github.com/10Shepherd/shepherd-hud'

dependency 'ox_lib' -- notifications

ui_page 'html/index.html'

shared_scripts {
    'config.lua',
    'shared/notify.lua',
    'shared/postal.lua',
}

client_scripts {
    'client/postal.lua',
    'client/main.lua',
}

server_scripts {
    'server/stafflog.lua',
    'server/main.lua',
    'server/postal.lua',
}

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/fonts/*.ttf',
    'postals/' .. postalMap,
}

postal_map(postalMap)
