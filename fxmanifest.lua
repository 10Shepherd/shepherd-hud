fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'shepherd-hud'
description 'Standalone location and vehicle HUD with built-in postals'
version '2.1.0'

ui_page 'html/index.html'

shared_scripts {
    'config.lua',
    'shared/postal.lua'
}

client_scripts {
    'client/postal.lua',
    'client/main.lua'
}

server_scripts {
    'server/main.lua',
    'server/postal.lua'
}

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/fonts/*.ttf',
    'postals/*.json'
}
