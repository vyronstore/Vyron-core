--[[
    Vyron Core (Vyron-core) - Traducciones en Español
    Copyright (c) 2026 VYRON STORE
]]

local Translations = {
    error = {
        not_online                  = 'El jugador no está conectado',
        wrong_format                = 'Formato incorrecto',
        missing_args                = 'No se han introducido todos los argumentos (x, y, z)',
        missing_args2               = '¡Debes rellenar todos los argumentos!',
        no_access                   = 'No tienes acceso a este comando',
        company_too_poor            = 'La cuenta de tu empresa no tiene fondos suficientes',
        item_not_exist              = 'El objeto no existe',
        too_heavy                   = 'Tu inventario está demasiado lleno',
        location_not_exist          = 'La ubicación no existe',
        duplicate_license           = 'Se ha detectado una licencia de Rockstar duplicada',
        no_valid_license            = 'No se ha encontrado una licencia de Rockstar válida',
        not_whitelisted             = 'No estás en la whitelist de este servidor',
        server_already_open         = 'El servidor ya está abierto',
        server_already_closed       = 'El servidor ya está cerrado',
        no_permission               = 'No tienes permisos para realizar esta acción',
        no_waypoint                 = 'No has marcado ningún punto en el mapa',
        tp_error                    = 'Error al teletransportarse',
        connecting_database_error   = 'Error de base de datos al conectar con el servidor (Vyron_sql)',
        connecting_database_timeout = 'Se agotó el tiempo de espera con la base de datos',
        ban_table_not_found         = 'No se encontró la tabla "bans" en la base de datos',
        exploit_detected            = 'Se ha detectado una acción no autorizada'
    },
    success = {
        server_opened        = 'El servidor ha sido abierto al público',
        server_closed        = 'El servidor ha sido cerrado por mantenimiento',
        teleported_waypoint  = 'Teletransportado al punto marcado en el mapa'
    },
    info = {
        received_paycheck       = 'Has recibido tu salario de $%{value}',
        job_info                = 'Trabajo: %{value} | Rango: %{value2} | Servicio: %{value3}',
        gang_info               = 'Organización: %{value} | Rango: %{value2}',
        on_duty                 = '¡Has entrado de servicio!',
        off_duty                = '¡Has salido de servicio!',
        checking_ban            = 'Hola %s. Comprobando historial de sanciones...',
        join_server             = '¡Bienvenido/a %s a Vyron Core!',
        checking_whitelisted    = 'Hola %s. Verificando acceso en whitelist...',
        exploit_banned          = 'Has sido baneado permanentemente por uso de exploits/cheats. Más info en Discord: %{discord}',
        exploit_dropped         = 'Has sido expulsado por comportamiento no permitido'
    },
    command = {
        tp = {
            help = 'Teletransportarse a un jugador, zona o coordenadas (Solo Admin)',
            params = {
                x = { name = 'id/zona/x', help = 'ID de jugador, nombre de zona o coordenada X' },
                y = { name = 'y', help = 'Coordenada Y' },
                z = { name = 'z', help = 'Coordenada Z' }
            }
        },
        tpm = { help = 'Teletransportarse al punto marcado en el mapa (Solo Admin)' },
        togglepvp = { help = 'Activar o desactivar el PVP en el servidor (Solo Admin)' },
        addpermission = {
            help = 'Asignar permiso a un jugador (Solo God)',
            params = {
                id = { name = 'id', help = 'ID del jugador' },
                permission = { name = 'permiso', help = 'Nivel de permiso (god, admin, mod)' }
            }
        },
        removepermission = {
            help = 'Retirar permiso a un jugador (Solo God)',
            params = {
                id = { name = 'id', help = 'ID del jugador' },
                permission = { name = 'permiso', help = 'Nivel de permiso' }
            }
        },
        openserver = { help = 'Abrir el servidor para todos los jugadores (Solo Admin)' },
        closeserver = {
            help = 'Cerrar el servidor para jugadores sin permisos (Solo Admin)',
            params = {
                reason = { name = 'motivo', help = 'Motivo del cierre (opcional)' }
            }
        },
        car = {
            help = 'Generar un vehículo (Solo Admin)',
            params = {
                model = { name = 'modelo', help = 'Nombre del modelo del vehículo' }
            }
        },
        dv = { help = 'Eliminar vehículo cercano o en un radio en metros (Solo Admin)' },
        dvall = { help = 'Eliminar todos los vehículos del mapa (Solo Admin)' },
        dvp = { help = 'Eliminar todos los NPCs del mapa (Solo Admin)' },
        dvo = { help = 'Eliminar todos los objetos generados (Solo Admin)' },
        givemoney = {
            help = 'Entregar dinero a un jugador (Solo Admin)',
            params = {
                id = { name = 'id', help = 'ID del jugador' },
                moneytype = { name = 'tipo', help = 'Tipo de cuenta (cash, bank, crypto)' },
                amount = { name = 'cantidad', help = 'Cantidad a entregar' }
            }
        },
        setmoney = {
            help = 'Establecer el saldo exacto de un jugador (Solo Admin)',
            params = {
                id = { name = 'id', help = 'ID del jugador' },
                moneytype = { name = 'tipo', help = 'Tipo de cuenta (cash, bank, crypto)' },
                amount = { name = 'cantidad', help = 'Cantidad exacta' }
            }
        },
        job = { help = 'Consultar tu trabajo y rango actual' },
        setjob = {
            help = 'Asignar trabajo a un jugador (Solo Admin)',
            params = {
                id = { name = 'id', help = 'ID del jugador' },
                job = { name = 'trabajo', help = 'Código del trabajo' },
                grade = { name = 'rango', help = 'Nivel de rango' }
            }
        },
        gang = { help = 'Consultar tu banda u organización actual' },
        setgang = {
            help = 'Asignar banda u organización a un jugador (Solo Admin)',
            params = {
                id = { name = 'id', help = 'ID del jugador' },
                gang = { name = 'banda', help = 'Código de la banda' },
                grade = { name = 'rango', help = 'Nivel de rango' }
            }
        },
        ooc = { help = 'Enviar mensaje fuera de personaje (OOC)' },
        me = {
            help = 'Mostrar acción de tu personaje en 3D',
            params = {
                message = { name = 'acción', help = 'Acción que realiza tu personaje' }
            }
        }
    }
}

if (VyronConfig and VyronConfig.Locale == 'es') or GetConvar('vyron_locale', 'es') == 'es' then
    Lang = VyronLocale:new({
        phrases = Translations,
        warnOnMissing = true,
        fallbackLang = Lang,
        locale = 'es'
    })
end
