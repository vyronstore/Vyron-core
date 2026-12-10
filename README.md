# ⚡ Vyron Core (`Vyron-core`)

![Version](https://shields.io)
![FiveM](https://shields.io)
![Resmon](https://shields.io)
![Brand](https://shields.io)

**Vyron Core** es el núcleo principal del ecosistema comercial de **VYRON STORE** para servidores de FiveM. Diseñado desde cero en **Lua 5.4** con arquitectura modular, tipado EmmyLua completo, rendimiento ultrabajo (**0.00 ms** en reposo) y conexión nativa con **`Vyron_sql`** y **`Vyron_lib`**.

---

## ✨ Características Principales

* **Rendimiento Extremo (`0.00 ms`):** Sin bucles innecesarios; gestión mediante eventos, callbacks asíncronos y estado reactivo del jugador.
* **Arquitectura 100% Modular:** Separación limpia entre `shared`, `server`, `client`, `locale` y `config`.
* **Sistema de Jugador Completo:**
  * Gestión multi-cuenta de dinero (`cash`, `bank`, `crypto`) con eventos de auditoría y sincronización automática.
  * Sistema de trabajos (`jobs`) y bandas (`gangs`) con rangos jerárquicos, sueldos periódicos y estado de servicio (`onduty`).
  * Metadatos extensibles (`hunger`, `thirst`, `stress`, `armor`, `isdead`, `inlaststand`, licencias, etc.).
  * Autoguardado periódico y guardado seguro al desconectar (`playerDropped`).
* **Seguridad y Permisos ACE Propios:**
  * Jerarquía de rangos nativa (`vyron.god` > `vyron.admin` > `vyron.mod`) aislada de permisos genéricos.
  * Validación de entradas en conexión (`playerConnecting`) con filtro de sanciones (`bans`) y modo mantenimiento (`closeserver`).
* **Multi-idioma (`Locales`):** Soporte nativo para **Español (`es`)** e **Inglés (`en`)** extensible sin tocar el núcleo.
* **Ecosistema Unificado:** Integración nativa con **`Vyron_sql`** (motor MariaDB/MySQL de alto rendimiento) y **`Vyron_lib`** (notificaciones, menús, barras de progreso, zonas y utilidades).

---

## 📦 Requisitos y Dependencias

El orden de arranque en `server.cfg` es obligatorio:

1. **[`Vyron_sql`](https://vyronstore.com)** *(Motor de base de datos MariaDB/MySQL)*
2. **[`Vyron_lib`](https://vyronstore.com)** *(Librería de interfaz y utilidades)*
3. **`Vyron-core`** *(Este recurso)*

---

## 🚀 Instalación Rápida

### 1. Base de Datos
Importa o ejecuta el archivo **`vyron-core.sql`** incluido en este paquete desde **HeidiSQL** o **phpMyAdmin**. El script creará automáticamente la base de datos `vyron_core` junto con las tablas `players`, `bans` y `player_vehicles`.

### 2. Configuración del `server.cfg`
Añade la cadena de conexión, los permisos ACE y el orden de carga en tu `server.cfg`:

```cfg
# Conexión a MariaDB / MySQL
set mysql_connection_string "mysql://root@localhost/vyron_core?charset=utf8mb4"

# Jerarquía de permisos ACE de Vyron Core
add_ace vyron.god vyron.god allow
add_ace vyron.admin vyron.admin allow
add_ace vyron.mod vyron.mod allow

add_principal vyron.god vyron.admin
add_principal vyron.admin vyron.mod

# Asignación de rango máximo (sustituye por tu identificador FiveM o licencia)
add_principal identifier.fivem:TU_ID_FIVEM vyron.god

# Permisos para gestión dinámica de rangos (/addpermission y /removepermission)
add_ace resource.Vyron-core command.add_principal allow
add_ace resource.Vyron-core command.remove_principal allow

# Orden de carga del Ecosistema VYRON STORE
ensure Vyron_sql
ensure Vyron_lib
ensure Vyron-core
```

---

## 📁 Estructura del Recurso

```text
Vyron-core/
├── fxmanifest.lua          # Manifiesto oficial (Lua 5.4, dependencias y exports)
├── vyron-core.sql          # Esquema SQL listo para producción
├── config.lua              # Configuración general, economía, spawn, seguridad y PVP
├── locale.lua              # Motor de traducciones (_lang)
├── locales/
│   ├── es.lua              # Idioma Español (por defecto)
│   └── en.lua              # Idioma Inglés
├── shared/
│   ├── main.lua            # Utilidades compartidas (Math, String, Table, Debug)
│   ├── jobs.lua            # Catálogo de trabajos y rangos
│   ├── gangs.lua           # Catálogo de bandas y jerarquías
│   ├── items.lua           # Registro maestro de ítems
│   ├── vehicles.lua        # Catálogo de vehículos y precios
│   ├── weapons.lua         # Catálogo de armas y munición
│   └── locations.lua       # Puntos de interés y teletransporte
├── server/
│   ├── main.lua            # Inicialización del objeto VyronCore y versión
│   ├── functions.lua       # Gestión de jugadores, callbacks, permisos y notificaciones
│   ├── player.lua          # Clase Player (dinero, trabajos, bandas, metadatos, SQL)
│   ├── events.lua          # Conexión, desconexión, pago de sueldos y guardados
│   ├── commands.lua        # Sistema declarativo de comandos administrativos y de rol
│   └── exports.lua         # Exports oficiales de servidor
└── client/
    ├── main.lua            # Estado local del jugador y bucle de estado/PVP
    ├── functions.lua       # Callbacks de cliente, vehículos, dibujo 3D y notificaciones
    ├── events.lua          # Sincronización de datos, teletransporte y comandos cliente
    └── loops.lua           # Autoguardado y actualizaciones periódicas ligeras
```

---

## 🛠️ API & Exports Principales

### Obtener el objeto del Core
```lua
-- En Servidor o Cliente:
local VyronCore = exports['Vyron-core']:GetCoreObject()
```

### Funciones de Servidor más usadas
```lua
-- Obtener jugador por ID de servidor (source) o CitizenID
local Player = VyronCore.Functions.GetPlayer(source)
local PlayerByCid = VyronCore.Functions.GetPlayerByCitizenId('VYR12345')

-- Gestión de dinero
Player.Functions.AddMoney('cash', 500, 'Recompensa')
Player.Functions.RemoveMoney('bank', 1200, 'Factura')
local balance = Player.Functions.GetMoney('bank')

-- Gestión de trabajos y bandas
Player.Functions.SetJob('police', 2)
Player.Functions.SetJobDuty(true)
Player.Functions.SetGang('ballas', 1)

-- Metadatos y notificaciones
Player.Functions.SetMetaData('hunger', 100)
VyronCore.Functions.Notify(source, 'Operación completada', 'success')

-- Callbacks Servidor <-> Cliente
VyronCore.Functions.CreateCallback('mi_script:server:getDatos', function(source, cb, arg1)
    cb({ ok = true })
end)
```

### Funciones de Cliente más usadas
```lua
-- Obtener datos del jugador local
local PlayerData = VyronCore.Functions.GetPlayerData()

-- Notificaciones y barra de progreso (vía Vyron_lib)
VyronCore.Functions.Notify('Bienvenido a la ciudad', 'info', 5000)

-- Invocar Callback al servidor
VyronCore.Functions.TriggerCallback('mi_script:server:getDatos', function(result)
    print(result.ok)
end, 'parametro')
```

---

## ⌨️ Comandos Incluidos

| Comando | Permiso | Descripción |
| :--- | :--- | :--- |
| `/tp [id/zona/x y z]` | `vyron.admin` | Teletransporta a un jugador, zona o coordenadas |
| `/tpm` | `vyron.admin` | Teletransporta al marcador del mapa |
| `/goto [id]` / `/bring [id]` | `vyron.admin` | Ir hacia un jugador o traerlo hacia ti |
| `/car [modelo]` | `vyron.admin` | Genera un vehículo y te sube como conductor |
| `/dv [radio]` / `/dvall` | `vyron.admin` | Elimina vehículos cercanos o de todo el mapa |
| `/givemoney` / `/setmoney` | `vyron.admin` | Añade o establece dinero (`cash`, `bank`, `crypto`) |
| `/setjob` / `/setgang` | `vyron.admin` | Asigna trabajo o banda y rango a un jugador |
| `/announce [mensaje]` | `vyron.admin` | Envía un aviso global a todo el servidor |
| `/closeserver` / `/openserver` | `vyron.admin` | Activa o desactiva el modo mantenimiento |
| `/addpermission` / `/removepermission` | `vyron.god` | Asigna o revoca rangos en tiempo real |
| `/job` / `/duty` / `/gang` | `user` | Consulta tu trabajo/banda o entra/sale de servicio |
| `/me` / `/do` / `/ooc` | `user` | Comandos de rol en entorno 3D y chat local |

---

## 📄 Licencia y Soporte

Copyright © 2026 **VYRON STORE**. Todos los derechos reservados.  
Queda prohibida la redistribución, reventa o publicación no autorizada de este software.
