Vyron-core/
├── config.lua                  # Configuración general (spawns, dinero inicial, intervalos de guardado)
├── fxmanifest.lua              # Manifiesto del recurso (carga @Vyron_lib/init.lua, oxmysql, etc.)
├── vyron.sql                   # Tablas base de datos (players, permissions, bans, etc.)
├── README.md                   # Documentación e instrucciones de instalación del core
├── client/
│   ├── drawtext.lua            # Wrapper de TextUI / DrawText conectado a Vyron_lib
│   ├── events.lua              # Eventos de red entrantes (OnPlayerLoaded, JobUpdate, MoneyChange)
│   ├── functions.lua           # Inicialización cliente de VyronCore y helpers (GetPlayerData, HasItem)
│   └── loops.lua               # Bucles ligeros (paychecks, actualización de estado/posición)
├── html/
│   ├── index.html              # Interfaz NUI base (branding o HUD mínimo si no se delega a Vyron_lib)
│   ├── css/                    # Hojas de estilo (variables --vyron-* / Vice Sunset)
│   └── js/                     # Lógica JS y listeners de mensajes NUI (window.addEventListener)
├── locale/
│   ├── es.lua                  # Diccionario de textos en Español
│   └── en.lua                  # Diccionario de textos en Inglés
├── server/
│   ├── commands.lua            # Comandos administrativos (/setjob, /givemoney, /car, /dv)
│   ├── debug.lua               # Consola de depuración y logs conectados al logger de Vyron_lib
│   ├── events.lua              # Eventos de red del servidor (conexión, guardado, sincronización)
│   ├── exports.lua             # Exportaciones públicas (GetCoreObject, GetPlayer, etc.)
│   ├── functions.lua           # Helpers de servidor (CreatePlayer, GetIdentifier, SQL queries)
│   └── player.lua              # Clase/Constructor del objeto Player y sus métodos (AddMoney, SetJob)
└── shared/
    ├── functions.lua           # Utilidades compartidas (Math, String, Table helpers)
    ├── gangs.lua               # Definición de bandas y jerarquías (VyronShared.Gangs)
    ├── items.lua               # Registro maestro de ítems del servidor (VyronShared.Items)
    ├── jobs.lua                # Definición de trabajos y rangos (VyronShared.Jobs)
    ├── locales.lua             # Sistema de carga y traducción de idiomas (Lang:t)
    ├── locations.lua           # Coordenadas predefinidas (hospitales, comisarías, spawns)
    ├── main.lua                # Inicialización de VyronShared y constantes globales
    ├── vehicles.lua            # Catálogo de vehículos (modelo, marca, precio, hash)
    └── weapons.lua             # Catálogo de armas, munición y tipos (VyronShared.Weapons)
