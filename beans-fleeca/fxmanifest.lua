fx_version 'cerulean'
game 'gta5'

description 'Bank Hacking System using ox_target + modular minigames'
author 'Beans'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua',
}

client_scripts {
    'client/client.lua',
    'client/drill.lua',
    'client/camera.lua',
}

dependencies {
    'oxmysql',
    'ox_target',
    'ox_lib',
}
