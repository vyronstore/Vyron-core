--[[
    Vyron Core (Vyron-core) - English Translations
    Copyright (c) 2026 VYRON STORE
]]

local Translations = {
    error = {
        not_online                  = 'Player is not online',
        wrong_format                = 'Incorrect format',
        missing_args                = 'Not every argument has been entered (x, y, z)',
        missing_args2               = 'All arguments must be filled out!',
        no_access                   = 'No access to this command',
        company_too_poor            = 'Your employer is broke',
        item_not_exist              = 'Item does not exist',
        too_heavy                   = 'Inventory is too full',
        location_not_exist          = 'Location does not exist',
        duplicate_license           = 'Duplicate Rockstar License found',
        no_valid_license            = 'No valid Rockstar License found',
        not_whitelisted             = 'You are not whitelisted for this server',
        server_already_open         = 'The server is already open',
        server_already_closed       = 'The server is already closed',
        no_permission               = 'You do not have permissions for this',
        no_waypoint                 = 'No waypoint set on the map',
        tp_error                    = 'Error while teleporting',
        connecting_database_error   = 'A database error occurred while connecting to the server (Vyron_sql)',
        connecting_database_timeout = 'Connection to database timed out',
        ban_table_not_found         = 'Database table "bans" was not found',
        exploit_detected            = 'Unauthorized action or exploit detected'
    },
    success = {
        server_opened        = 'The server has been opened',
        server_closed        = 'The server has been closed',
        teleported_waypoint  = 'Teleported to waypoint'
    },
    info = {
        received_paycheck       = 'You received your paycheck of $%{value}',
        job_info                = 'Job: %{value} | Grade: %{value2} | Duty: %{value3}',
        gang_info               = 'Gang: %{value} | Grade: %{value2}',
        on_duty                 = 'You are now on duty!',
        off_duty                = 'You are now off duty!',
        checking_ban            = 'Hello %s. We are checking if you are banned...',
        join_server             = 'Welcome %s to {Server Name}!',
        checking_whitelisted    = 'Hello %s. We are checking your whitelist status...',
        exploit_banned          = 'You have been banned for cheating/exploiting. Check our Discord for more info: %{discord}',
        exploit_dropped         = 'You have been kicked for exploitation'
    },
    command = {
        tp = {
            help = 'Teleport to player, location or coordinates (Admin Only)',
            params = {
                x = { name = 'id/zone/x', help = 'Player ID, location name or X coordinate' },
                y = { name = 'y', help = 'Y coordinate' },
                z = { name = 'z', help = 'Z coordinate' }
            }
        },
        tpm = { help = 'Teleport to map waypoint (Admin Only)' },
        togglepvp = { help = 'Toggle PVP on the server (Admin Only)' },
        addpermission = {
            help = 'Give permission to a player (God Only)',
            params = {
                id = { name = 'id', help = 'Player ID' },
                permission = { name = 'permission', help = 'Permission level (god, admin, mod)' }
            }
        },
        removepermission = {
            help = 'Remove permission from a player (God Only)',
            params = {
                id = { name = 'id', help = 'Player ID' },
                permission = { name = 'permission', help = 'Permission level' }
            }
        },
        openserver = { help = 'Open the server for everyone (Admin Only)' },
        closeserver = {
            help = 'Close the server for people without permissions (Admin Only)',
            params = {
                reason = { name = 'reason', help = 'Reason for closing (optional)' }
            }
        },
        car = {
            help = 'Spawn a vehicle (Admin Only)',
            params = {
                model = { name = 'model', help = 'Model name of the vehicle' }
            }
        },
        dv = { help = 'Delete nearby vehicle or within radius (Admin Only)' },
        dvall = { help = 'Delete all vehicles on the map (Admin Only)' },
        dvp = { help = 'Delete all NPC peds (Admin Only)' },
        dvo = { help = 'Delete all spawned objects (Admin Only)' },
        givemoney = {
            help = 'Give a player money (Admin Only)',
            params = {
                id = { name = 'id', help = 'Player ID' },
                moneytype = { name = 'moneytype', help = 'Type of money (cash, bank, crypto)' },
                amount = { name = 'amount', help = 'Amount of money' }
            }
        },
        setmoney = {
            help = 'Set a player money amount (Admin Only)',
            params = {
                id = { name = 'id', help = 'Player ID' },
                moneytype = { name = 'moneytype', help = 'Type of money (cash, bank, crypto)' },
                amount = { name = 'amount', help = 'Amount of money' }
            }
        },
        job = { help = 'Check your current job' },
        setjob = {
            help = 'Set a player job (Admin Only)',
            params = {
                id = { name = 'id', help = 'Player ID' },
                job = { name = 'job', help = 'Job name' },
                grade = { name = 'grade', help = 'Job grade level' }
            }
        },
        gang = { help = 'Check your current gang' },
        setgang = {
            help = 'Set a player gang (Admin Only)',
            params = {
                id = { name = 'id', help = 'Player ID' },
                gang = { name = 'gang', help = 'Gang name' },
                grade = { name = 'grade', help = 'Gang grade level' }
            }
        },
        ooc = { help = 'Out Of Character chat message' },
        me = {
            help = 'Show local character action',
            params = {
                message = { name = 'message', help = 'Action to display' }
            }
        }
    }
}

Lang = Lang or VyronLocale:new({
    phrases = Translations,
    warnOnMissing = true,
    locale = 'en'
})
