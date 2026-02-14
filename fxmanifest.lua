fx_version 'cerulean'
game 'gta5'

author 'Chop Shop'
description 'Chop Shop Contract System'
version '1.0.0'

ui_page 'web/dist/index.html'

shared_scripts {
  'config.lua',
}

client_scripts {
  'client.lua',
}

server_scripts {
  'server.lua',
}

files {
  'web/dist/index.html',
  'web/dist/index.js',
  'web/dist/index.css',
}

dependencies {
  'qb-core',
}

lua54 'yes'
