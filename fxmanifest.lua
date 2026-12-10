fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'
game 'gta5'
lua54 'yes'

name 'Vyron-core'
author 'VYRON STORE'
description 'Núcleo base de Roleplay modular y de alto rendimiento para el ecosistema Vyron'
version '1.0.0'
vyron_script 'yes'

dependencies {
    '/server:7290',
    '/onesync',
    'Vyron_lib',
    'Vyron_sql'
}

shared_scripts {
    '@Vyron_lib/init.lua',
    'config.lua',
    'shared/locale.lua',
    'locale/en.lua',
    'locale/*.lua',
    'shared/main.lua',
    'shared/functions.lua',
    'shared/jobs.lua',
    'shared/gangs.lua',
    'shared/items.lua',
    'shared/vehicles.lua',
    'shared/weapons.lua',
    'shared/locations.lua'
}

server_scripts {
    'server/functions.lua',
    'server/player.lua',
    'server/events.lua',
    'server/exports.lua',
    'server/commands.lua',
    'server/debug.lua'
}

client_scripts {
    'client/functions.lua',
    'client/loops.lua',
    'client/events.lua',
    'client/drawtext.lua'
}

escrow_ignore {
    'config.lua',
    'locale/*.lua',
    'shared/jobs.lua',
    'shared/gangs.lua',
    'shared/items.lua',
    'shared/vehicles.lua',
    'shared/weapons.lua',
    'shared/locations.lua'
}
