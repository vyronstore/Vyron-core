VyronConfig = VyronConfig or {}

-- Idioma y Depuración
VyronConfig.Locale = 'es' -- 'es' o 'en'
VyronConfig.Debug = false -- Activa logs detallados en consola

-- Configuración del Servidor
VyronConfig.Server = {
    name = 'Vyron Roleplay',
    maxPlayers = GetConvarInt('sv_maxclients', 48),
    closed = false,
    closedReason = 'El servidor se encuentra en mantenimiento.',
    whitelist = false,
    discord = 'https://discord.gg',
    checkDuplicateLicense = true,
    pvp = true, -- Permitir PvP entre jugadores. Es decir, que puedan atacarse entre ellos. Si se desactiva, no podrán atacarse entre jugadores.
    debug = false 
}

-- Configuración de Personajes
VyronConfig.Characters = {
    maxCharacters = 3,
    defaultSpawn = vector4(-1037.74, -2738.04, 20.16, 329.39), -- Aeropuerto LS
    saveInterval = 5, -- Intervalo de autoguardado en minutos
    identifierType = 'license' -- 'license', 'license2', 'discord', 'fivem'
}

-- Ítems iniciales al crear un personaje nuevo
VyronConfig.StarterItems = {
    { item = 'id_card', amount = 1 },
    { item = 'driver_license', amount = 1 },
    { item = 'phone', amount = 1 },
    { item = 'water_bottle', amount = 2 },
    { item = 'burger', amount = 2 }
}


-- Economía y Cuentas Iniciales
VyronConfig.Money = {
    currencySymbol = '$',
    moneyTypes = {
        cash = 500,   -- Dinero en mano inicial
        bank = 5000,  -- Dinero en banco inicial
        crypto = 0    -- Cripto / divisa secundaria
    },
    dontAllowMinus = { 'cash', 'crypto', 'bank' }, -- Cuentas que no pueden quedar en negativo
    paycheckInterval = 30, -- Pago de salario cada X minutos
    paycheckSociety = false
}

-- Configuración del Jugador y Supervivencia
VyronConfig.Player = {
    maxWeight = 120000, -- Peso máximo del inventario en gramos (120 kg)
    maxSlots = 40,      -- Slots totales del inventario
    hungerRate = 4.2,   -- Velocidad de bajada de hambre por ciclo
    thirstRate = 3.8,   -- Velocidad de bajada de sed por ciclo
    statusInterval = 5000, -- Frecuencia de actualización de estado (ms)
    defaultJob = {
        name = 'unemployed',
        label = 'Desempleado',
        payment = 50,
        onduty = true,
        isboss = false,
        grade = {
            name = 'Civil',
            level = 0
        }
    },
    defaultGang = {
        name = 'none',
        label = 'Ninguna',
        isboss = false,
        grade = {
            name = 'Ninguno',
            level = 0
        }
    },
    defaultMetadata = {
        hunger = 100,
        thirst = 100,
        stress = 0,
        armor = 0,
        isdead = false,
        inlaststand = false,
        ishandcuffed = false,
        tracker = false,
        injail = 0,
        jailitems = {},
        status = {},
        phone = {},
        fitbit = {},
        commandbinds = {},
        bloodtype = 'O+',
        dealerrep = 0,
        craftingrep = 0,
        attachmentcraftingrep = 0,
        currentapartment = nil,
        jobrep = {
            tow = 0,
            trucker = 0,
            taxi = 0,
            hotdog = 0
        },
        callsign = 'NO CALLSIGN',
        fingerprint = '',
        walletid = '',
        criminalrecord = {
            hasRecord = false,
            date = nil
        },
        licences = {
            driver = true,
            business = false,
            weapon = false
        },
        inside = {
            house = nil,
            apartment = {
                apartmentType = nil,
                apartmentId = nil
            }
        }
    }
}

-- Grupos de Permisos (ACE / Core)
VyronConfig.Permissions = {
    'god',
    'admin',
    'mod'
}

-- Notificaciones por defecto
VyronConfig.Notify = {
    position = 'top-right',
    duration = 5000
}
