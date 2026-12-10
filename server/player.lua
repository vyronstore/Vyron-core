--[[
    Vyron Core (Vyron-core) - Gestión de Jugadores, Cuentas y Persistencia SQL
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Player = {}

-- ============================================================================
-- GENERADORES DE IDENTIDAD Y DATOS POR DEFECTO
-- ============================================================================

local function CreateUniqueCitizenId()
    local uniqueFound = false
    local citizenid = nil
    while not uniqueFound do
        citizenid = VyronCore.Shared.GenerateCitizenId()
        local result = VyronSQL.scalar('SELECT COUNT(*) FROM players WHERE citizenid = ?', { citizenid })
        if not result or tonumber(result) == 0 then
            uniqueFound = true
        end
    end
    return citizenid
end

local function CreateFingerId()
    local uniqueFound = false
    local fingerId = nil
    while not uniqueFound do
        fingerId = ('%s%s%s%s'):format(
            VyronCore.Shared.RandomStr(2):upper(),
            VyronCore.Shared.RandomInt(3),
            VyronCore.Shared.RandomStr(1):upper(),
            VyronCore.Shared.RandomInt(4)
        )
        local query = '%' .. fingerId .. '%'
        local result = VyronSQL.scalar('SELECT COUNT(*) FROM players WHERE metadata LIKE ?', { query })
        if not result or tonumber(result) == 0 then
            uniqueFound = true
        end
    end
    return fingerId
end

local function CreateWalletId()
    local uniqueFound = false
    local wallet = nil
    while not uniqueFound do
        wallet = ('VYR-%s'):format(VyronCore.Shared.RandomInt(8))
        local query = '%' .. wallet .. '%'
        local result = VyronSQL.scalar('SELECT COUNT(*) FROM players WHERE metadata LIKE ?', { query })
        if not result or tonumber(result) == 0 then
            uniqueFound = true
        end
    end
    return wallet
end

local function CreateSerialNumber()
    local uniqueFound = false
    local serial = nil
    while not uniqueFound do
        serial = math.random(11111111, 99999999)
        local query = '%' .. tostring(serial) .. '%'
        local result = VyronSQL.scalar('SELECT COUNT(*) FROM players WHERE metadata LIKE ?', { query })
        if not result or tonumber(result) == 0 then
            uniqueFound = true
        end
    end
    return serial
end

-- ============================================================================
-- CARGA Y CREACIÓN DE PERSONAJE
-- ============================================================================

---Inicia sesión o crea un personaje en memoria y base de datos
---@param source number
---@param citizenid? string
---@param newData? table
---@return boolean
function VyronCore.Player.Login(source, citizenid, newData)
    if not source or source == '' then return false end

    if citizenid then
        local license = VyronCore.Functions.GetIdentifier(source, 'license')
        local playerData = VyronSQL.single('SELECT * FROM players WHERE citizenid = ?', { citizenid })
        if playerData and (license == playerData.license or GetConvarInt('sv_fxdkMode', 0) == 1) then
            playerData.money = json.decode(playerData.money) or {}
            playerData.job = json.decode(playerData.job) or {}
            playerData.position = json.decode(playerData.position) or {}
            playerData.metadata = json.decode(playerData.metadata) or {}
            playerData.charinfo = json.decode(playerData.charinfo) or {}
            playerData.gang = playerData.gang and json.decode(playerData.gang) or {}
            playerData.items = playerData.inventory and json.decode(playerData.inventory) or {}

            VyronCore.Player.CheckPlayerData(source, playerData)
        else
            DropPlayer(source, _lang('error.exploit_detected') or 'Error de validación de licencia.')
            return false
        end
    else
        VyronCore.Player.CheckPlayerData(source, newData)
    end

    return true
end

---Obtiene una instancia offline de un jugador desde SQL (para consultas administrativas)
---@param citizenid string
---@return table?
function VyronCore.Player.GetOfflinePlayer(citizenid)
    if not citizenid then return nil end
    local playerData = VyronSQL.single('SELECT * FROM players WHERE citizenid = ?', { citizenid })
    if not playerData then return nil end

    playerData.money = json.decode(playerData.money) or {}
    playerData.job = json.decode(playerData.job) or {}
    playerData.position = json.decode(playerData.position) or {}
    playerData.metadata = json.decode(playerData.metadata) or {}
    playerData.charinfo = json.decode(playerData.charinfo) or {}
    playerData.gang = playerData.gang and json.decode(playerData.gang) or {}
    playerData.items = playerData.inventory and json.decode(playerData.inventory) or {}

    return VyronCore.Player.CheckPlayerData(nil, playerData)
end

---Busca un jugador conectado por su licencia
---@param license string
---@return table?
function VyronCore.Player.GetPlayerByLicense(license)
    if not license then return nil end
    for _, Player in pairs(VyronCore.Players) do
        if Player.PlayerData.license == license then
            return Player
        end
    end
    return nil
end

---Rellena campos faltantes y construye el objeto Player completo
---@param source? number
---@param PlayerData? table
---@return table
function VyronCore.Player.CheckPlayerData(source, PlayerData)
    PlayerData = PlayerData or {}
    local Offline = source == nil

    if source then
        PlayerData.source = source
        PlayerData.license = PlayerData.license or VyronCore.Functions.GetIdentifier(source, 'license')
        PlayerData.name = GetPlayerName(source)
    end

    PlayerData.citizenid = PlayerData.citizenid or CreateUniqueCitizenId()
    PlayerData.cid = PlayerData.cid or 1

    -- Cuentas de dinero
    PlayerData.money = PlayerData.money or {}
    for moneytype, startamount in pairs(VyronConfig.Money.moneyTypes) do
        PlayerData.money[moneytype] = PlayerData.money[moneytype] or startamount
    end

    -- Información del personaje
    PlayerData.charinfo = PlayerData.charinfo or {}
    PlayerData.charinfo.firstname = PlayerData.charinfo.firstname or 'Ciudadano'
    PlayerData.charinfo.lastname = PlayerData.charinfo.lastname or 'Vyron'
    PlayerData.charinfo.birthdate = PlayerData.charinfo.birthdate or '1995-01-01'
    PlayerData.charinfo.gender = PlayerData.charinfo.gender or 0
    PlayerData.charinfo.backstory = PlayerData.charinfo.backstory or 'Sin historia registrada'
    PlayerData.charinfo.nationality = PlayerData.charinfo.nationality or 'España'
    PlayerData.charinfo.phone = PlayerData.charinfo.phone or ('6' .. VyronCore.Shared.RandomInt(8))
    PlayerData.charinfo.account = PlayerData.charinfo.account or ('ES' .. VyronCore.Shared.RandomInt(2) .. 'VYR' .. VyronCore.Shared.RandomInt(10))

    -- Trabajo y rango
    PlayerData.job = PlayerData.job or {}
    local defaultJob = VyronConfig.Player.defaultJob
    PlayerData.job.name = PlayerData.job.name or defaultJob.name
    PlayerData.job.label = PlayerData.job.label or defaultJob.label
    PlayerData.job.payment = PlayerData.job.payment or defaultJob.payment
    PlayerData.job.type = PlayerData.job.type or 'none'

    if VyronCore.Shared.ForceJobDefaultDutyAtLogin or PlayerData.job.onduty == nil then
        local sharedJob = VyronCore.Shared.Jobs[PlayerData.job.name]
        PlayerData.job.onduty = sharedJob and sharedJob.defaultDuty or defaultJob.onduty
    end

    PlayerData.job.isboss = PlayerData.job.isboss or false
    PlayerData.job.grade = PlayerData.job.grade or {}
    PlayerData.job.grade.name = PlayerData.job.grade.name or defaultJob.grade.name
    PlayerData.job.grade.level = PlayerData.job.grade.level or defaultJob.grade.level

    -- Banda / Organización
    PlayerData.gang = PlayerData.gang or {}
    local defaultGang = VyronConfig.Player.defaultGang
    PlayerData.gang.name = PlayerData.gang.name or defaultGang.name
    PlayerData.gang.label = PlayerData.gang.label or defaultGang.label
    PlayerData.gang.isboss = PlayerData.gang.isboss or false
    PlayerData.gang.grade = PlayerData.gang.grade or {}
    PlayerData.gang.grade.name = PlayerData.gang.grade.name or defaultGang.grade.name
    PlayerData.gang.grade.level = PlayerData.gang.grade.level or defaultGang.grade.level

    -- Metadata y estados de supervivencia
    PlayerData.metadata = PlayerData.metadata or {}
    for metaKey, defaultVal in pairs(VyronConfig.Player.defaultMetadata) do
        if PlayerData.metadata[metaKey] == nil then
            if type(defaultVal) == 'table' then
                PlayerData.metadata[metaKey] = json.decode(json.encode(defaultVal))
            else
                PlayerData.metadata[metaKey] = defaultVal
            end
        end
    end

    if PlayerData.metadata.fingerprint == '' then PlayerData.metadata.fingerprint = CreateFingerId() end
    if PlayerData.metadata.walletid == '' then PlayerData.metadata.walletid = CreateWalletId() end
    if not PlayerData.metadata.phonedata then
        PlayerData.metadata.phonedata = {
            SerialNumber = CreateSerialNumber(),
            InstalledApps = {}
        }
    end

    -- Posición e Inventario
    local spawn = VyronConfig.Characters.defaultSpawn
    PlayerData.position = PlayerData.position or { x = spawn.x, y = spawn.y, z = spawn.z, w = spawn.w }
    PlayerData.items = PlayerData.items or {}
    PlayerData.optin = PlayerData.optin or true

    return VyronCore.Player.CreatePlayer(PlayerData, Offline)
end

-- ============================================================================
-- INSTANCIA DEL JUGADOR Y MÉTODOS (player.Functions.*)
-- ============================================================================

---Construye el objeto Player con sus métodos de negocio
---@param PlayerData table
---@param Offline boolean
---@return table
function VyronCore.Player.CreatePlayer(PlayerData, Offline)
    local self = {}
    self.Functions = {}
    self.PlayerData = PlayerData
    self.Offline = Offline

       ---Sincroniza PlayerData con el cliente y eventos internos
    function self.Functions.UpdatePlayerData()
        if self.Offline then return end
        TriggerEvent('VyronCore:Server:PlayerLoaded', self)
        TriggerClientEvent('VyronCore:Player:SetPlayerData', self.PlayerData.source, self.PlayerData)
    end

    ---Alias de compatibilidad para sincronización parcial o total con el cliente
    function self.Functions.UpdateClient(key, val)
        if self.Offline then return end
        if key and val ~= nil then
            self.PlayerData[key] = val
        end
        TriggerClientEvent('VyronCore:Player:SetPlayerData', self.PlayerData.source, self.PlayerData)
    end


    ---Establece o cambia el trabajo y grado del jugador
    ---@param job string
    ---@param grade number|string
    ---@return boolean
    function self.Functions.SetJob(job, grade)
        job = tostring(job):lower()
        grade = tostring(grade or 0)
        local jobInfo = VyronCore.Shared.Jobs[job]
        if not jobInfo then return false end

        local gradeInfo = jobInfo.grades[grade]
        if not gradeInfo then return false end

        self.PlayerData.job.name = job
        self.PlayerData.job.label = jobInfo.label
        self.PlayerData.job.onduty = jobInfo.defaultDuty
        self.PlayerData.job.type = jobInfo.type or 'none'
        self.PlayerData.job.grade = {
            name = gradeInfo.name,
            level = tonumber(grade) or 0
        }
        self.PlayerData.job.payment = gradeInfo.payment or 30
        self.PlayerData.job.isboss = gradeInfo.isboss or false

        if not self.Offline then
            self.Functions.UpdatePlayerData()
            TriggerEvent('VyronCore:Server:OnJobUpdate', self.PlayerData.source, self.PlayerData.job)
            TriggerClientEvent('VyronCore:Client:OnJobUpdate', self.PlayerData.source, self.PlayerData.job)
        end

        return true
    end

    ---Establece o cambia la banda y rango del jugador
    ---@param gang string
    ---@param grade number|string
    ---@return boolean
    function self.Functions.SetGang(gang, grade)
        gang = tostring(gang):lower()
        grade = tostring(grade or 0)
        local gangInfo = VyronCore.Shared.Gangs[gang]
        if not gangInfo then return false end

        local gradeInfo = gangInfo.grades[grade]
        if not gradeInfo then return false end

        self.PlayerData.gang.name = gang
        self.PlayerData.gang.label = gangInfo.label
        self.PlayerData.gang.grade = {
            name = gradeInfo.name,
            level = tonumber(grade) or 0
        }
        self.PlayerData.gang.isboss = gradeInfo.isboss or false

        if not self.Offline then
            self.Functions.UpdatePlayerData()
            TriggerEvent('VyronCore:Server:OnGangUpdate', self.PlayerData.source, self.PlayerData.gang)
            TriggerClientEvent('VyronCore:Client:OnGangUpdate', self.PlayerData.source, self.PlayerData.gang)
        end

        return true
    end

    ---Cambia el estado de servicio (onduty)
    ---@param onDuty boolean
    function self.Functions.SetJobDuty(onDuty)
        self.PlayerData.job.onduty = onDuty == true
        if not self.Offline then
            TriggerEvent('VyronCore:Server:OnJobUpdate', self.PlayerData.source, self.PlayerData.job)
            TriggerClientEvent('VyronCore:Client:OnJobUpdate', self.PlayerData.source, self.PlayerData.job)
        end
    end

    ---Modifica una propiedad raíz de PlayerData
    function self.Functions.SetPlayerData(key, val)
        if not key or type(key) ~= 'string' then return end
        self.PlayerData[key] = val
        self.Functions.UpdatePlayerData()
    end

    ---Modifica un valor dentro de metadata
    function self.Functions.SetMetaData(meta, val)
        if not meta or type(meta) ~= 'string' then return end
        if meta == 'hunger' or meta == 'thirst' then
            val = math.max(0, math.min(100, tonumber(val) or 0))
        end
        self.PlayerData.metadata[meta] = val
        self.Functions.UpdatePlayerData()
    end

    ---Obtiene un valor de metadata
    function self.Functions.GetMetaData(meta)
        if not meta or type(meta) ~= 'string' then return nil end
        return self.PlayerData.metadata[meta]
    end

    ---Añade reputación a un trabajo
    function self.Functions.AddJobReputation(amount)
        amount = tonumber(amount) or 0
        if amount == 0 then return end
        local jobName = self.PlayerData.job.name
        self.PlayerData.metadata.jobrep[jobName] = (self.PlayerData.metadata.jobrep[jobName] or 0) + amount
        self.Functions.UpdatePlayerData()
    end

    ---Añade dinero a una cuenta ('cash', 'bank', 'crypto')
    ---@param moneytype string
    ---@param amount number
    ---@param reason? string
    ---@return boolean
    function self.Functions.AddMoney(moneytype, amount, reason)
        reason = reason or 'unknown'
        moneytype = tostring(moneytype):lower()
        amount = tonumber(amount)
        if not amount or amount <= 0 then return false end
        if self.PlayerData.money[moneytype] == nil then return false end

        self.PlayerData.money[moneytype] = self.PlayerData.money[moneytype] + amount

        if not self.Offline then
            self.Functions.UpdatePlayerData()
            TriggerEvent('VyronCore:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'add', reason)
            TriggerClientEvent('VyronCore:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'add', reason)
        end

        return true
    end

    ---Retira dinero de una cuenta respetando límites negativos
    ---@param moneytype string
    ---@param amount number
    ---@param reason? string
    ---@return boolean
    function self.Functions.RemoveMoney(moneytype, amount, reason)
        reason = reason or 'unknown'
        moneytype = tostring(moneytype):lower()
        amount = tonumber(amount)
        if not amount or amount <= 0 then return false end
        if self.PlayerData.money[moneytype] == nil then return false end

        local allowMinus = true
        for _, blockedType in pairs(VyronConfig.Money.dontAllowMinus or {}) do
            if blockedType == moneytype then
                allowMinus = false
                break
            end
        end

        if not allowMinus and (self.PlayerData.money[moneytype] - amount) < 0 then
            return false
        end

        self.PlayerData.money[moneytype] = self.PlayerData.money[moneytype] - amount

        if not self.Offline then
            self.Functions.UpdatePlayerData()
            TriggerEvent('VyronCore:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'remove', reason)
            TriggerClientEvent('VyronCore:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'remove', reason)
        end

        return true
    end

    ---Establece el saldo exacto de una cuenta
    ---@param moneytype string
    ---@param amount number
    ---@param reason? string
    ---@return boolean
    function self.Functions.SetMoney(moneytype, amount, reason)
        reason = reason or 'unknown'
        moneytype = tostring(moneytype):lower()
        amount = tonumber(amount)
        if not amount or amount < 0 then return false end
        if self.PlayerData.money[moneytype] == nil then return false end

        self.PlayerData.money[moneytype] = amount

        if not self.Offline then
            self.Functions.UpdatePlayerData()
            TriggerEvent('VyronCore:Server:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'set', reason)
            TriggerClientEvent('VyronCore:Client:OnMoneyChange', self.PlayerData.source, moneytype, amount, 'set', reason)
        end

        return true
    end

    ---Obtiene el saldo de una cuenta
    ---@param moneytype string
    ---@return number|false
    function self.Functions.GetMoney(moneytype)
        if not moneytype then return false end
        moneytype = tostring(moneytype):lower()
        return self.PlayerData.money[moneytype] or false
    end

    -- ========================================================================
    -- INVENTARIO INTEGRADO (Compatibilidad nativa + Vyron_Inventory)
    -- ========================================================================

    function self.Functions.AddItem(item, amount, slot, info)
        if GetResourceState('Vyron_Inventory') == 'started' then
            return exports['Vyron_Inventory']:AddItem(self.PlayerData.source, item, amount, slot, info)
        end

        local itemInfo = VyronCore.Shared.GetItem(item)
        if not itemInfo then return false end
        amount = tonumber(amount) or 1
        if amount <= 0 then return false end

        item = item:lower()
        for k, v in pairs(self.PlayerData.items) do
            if v.name == item and not itemInfo.unique then
                self.PlayerData.items[k].amount = (v.amount or 0) + amount
                self.Functions.UpdatePlayerData()
                return true
            end
        end

        local targetSlot = slot or (#self.PlayerData.items + 1)
        self.PlayerData.items[targetSlot] = {
            name = itemInfo.name,
            amount = amount,
            info = info or {},
            label = itemInfo.label,
            description = itemInfo.description or '',
            weight = itemInfo.weight or 0,
            type = itemInfo.type or 'item',
            unique = itemInfo.unique or false,
            useable = itemInfo.useable or false,
            image = itemInfo.image or 'placeholder.png',
            slot = targetSlot
        }
        self.Functions.UpdatePlayerData()
        return true
    end

    function self.Functions.RemoveItem(item, amount, slot)
        if GetResourceState('Vyron_Inventory') == 'started' then
            return exports['Vyron_Inventory']:RemoveItem(self.PlayerData.source, item, amount, slot)
        end

        amount = tonumber(amount) or 1
        item = item:lower()

        if slot and self.PlayerData.items[slot] and self.PlayerData.items[slot].name == item then
            if self.PlayerData.items[slot].amount > amount then
                self.PlayerData.items[slot].amount -= amount
            elseif self.PlayerData.items[slot].amount == amount then
                self.PlayerData.items[slot] = nil
            else
                return false
            end
            self.Functions.UpdatePlayerData()
            return true
        end

        for k, v in pairs(self.PlayerData.items) do
            if v.name == item then
                if v.amount > amount then
                    self.PlayerData.items[k].amount -= amount
                    self.Functions.UpdatePlayerData()
                    return true
                elseif v.amount == amount then
                    self.PlayerData.items[k] = nil
                    self.Functions.UpdatePlayerData()
                    return true
                end
            end
        end

        return false
    end

    function self.Functions.GetItemByName(item)
        if GetResourceState('Vyron_Inventory') == 'started' then
            return exports['Vyron_Inventory']:GetItemByName(self.PlayerData.source, item)
        end
        item = tostring(item):lower()
        for _, v in pairs(self.PlayerData.items) do
            if v.name == item then
                return v
            end
        end
        return nil
    end

    function self.Functions.HasItem(items, amount)
        amount = tonumber(amount) or 1
        if type(items) == 'string' then
            local found = self.Functions.GetItemByName(items)
            return found ~= nil and (found.amount or 0) >= amount
        elseif type(items) == 'table' then
            for _, itemName in pairs(items) do
                local found = self.Functions.GetItemByName(itemName)
                if not found or (found.amount or 0) < amount then
                    return false
                end
            end
            return true
        end
        return false
    end

    function self.Functions.ClearInventory()
        if GetResourceState('Vyron_Inventory') == 'started' then
            exports['Vyron_Inventory']:ClearInventory(self.PlayerData.source)
        end
        self.PlayerData.items = {}
        self.Functions.UpdatePlayerData()
    end

    ---Guarda los datos actuales del jugador en la base de datos mediante Vyron_sql
    function self.Functions.Save()
        if self.Offline then
            VyronCore.Player.SaveOffline(self.PlayerData)
        else
            VyronCore.Player.Save(self.PlayerData.source)
        end
    end

    ---Desconecta al jugador limpiando memoria y guardando progreso
    function self.Functions.Logout()
        if self.Offline then return end
        VyronCore.Player.Logout(self.PlayerData.source)
    end

    if self.Offline then
        return self
    else
        VyronCore.Players[self.PlayerData.source] = self
        VyronCore.PlayersByCitizenId[self.PlayerData.citizenid] = self
        VyronCore.Player.Save(self.PlayerData.source)
        self.Functions.UpdatePlayerData()
        return self
    end
end

-- ============================================================================
-- PERSISTENCIA EN BASE DE DATOS (VYRON_SQL) Y LOGOUT
-- ============================================================================

---Guarda un jugador conectado en MySQL/MariaDB
---@param source number
function VyronCore.Player.Save(source)
    local ped = GetPlayerPed(source)
    local pcoords = DoesEntityExist(ped) and GetEntityCoords(ped) or nil
    local heading = DoesEntityExist(ped) and GetEntityHeading(ped) or 0.0
    local PlayerData = VyronCore.Players[source] and VyronCore.Players[source].PlayerData

    if not PlayerData then
        if VyronConfig.Server and VyronConfig.Server.debug then
            print('^1[Vyron-core:Save] PlayerData vacío para source: ' .. tostring(source) .. '^0')
        end
        return
    end

    PlayerData.metadata = PlayerData.metadata or {}
    if PlayerData.metadata.health == nil then
        PlayerData.metadata.health = 200
    end
    if PlayerData.metadata.armor == nil then
        PlayerData.metadata.armor = 0
    end

    local pos = pcoords and { x = pcoords.x, y = pcoords.y, z = pcoords.z, w = heading } or PlayerData.position



    VyronSQL.insert([[
        INSERT INTO players (citizenid, cid, license, name, money, charinfo, job, gang, position, metadata, inventory)
        VALUES (:citizenid, :cid, :license, :name, :money, :charinfo, :job, :gang, :position, :metadata, :inventory)
        ON DUPLICATE KEY UPDATE
            cid = :cid,
            name = :name,
            money = :money,
            charinfo = :charinfo,
            job = :job,
            gang = :gang,
            position = :position,
            metadata = :metadata,
            inventory = :inventory
    ]], {
        citizenid = PlayerData.citizenid,
        cid = tonumber(PlayerData.cid) or 1,
        license = PlayerData.license,
        name = PlayerData.name,
        money = json.encode(PlayerData.money),
        charinfo = json.encode(PlayerData.charinfo),
        job = json.encode(PlayerData.job),
        gang = json.encode(PlayerData.gang),
        position = json.encode(pos),
        metadata = json.encode(PlayerData.metadata),
        inventory = json.encode(PlayerData.items or {})
    })

    if VyronConfig.Server and VyronConfig.Server.debug then

        print(('^2[Vyron-core:Save]^0 Jugador guardado: %s (%s)'):format(PlayerData.name, PlayerData.citizenid))
    end
end

---Guarda una instancia offline modificada en MySQL/MariaDB
---@param PlayerData table
function VyronCore.Player.SaveOffline(PlayerData)
    if not PlayerData or not PlayerData.citizenid then return end

    VyronSQL.insert([[
        INSERT INTO players (citizenid, cid, license, name, money, charinfo, job, gang, position, metadata, inventory)
        VALUES (:citizenid, :cid, :license, :name, :money, :charinfo, :job, :gang, :position, :metadata, :inventory)
        ON DUPLICATE KEY UPDATE
            cid = :cid,
            name = :name,
            money = :money,
            charinfo = :charinfo,
            job = :job,
            gang = :gang,
            position = :position,
            metadata = :metadata,
            inventory = :inventory
    ]], {
        citizenid = PlayerData.citizenid,
        cid = tonumber(PlayerData.cid) or 1,
        license = PlayerData.license,
        name = PlayerData.name,
        money = json.encode(PlayerData.money),
        charinfo = json.encode(PlayerData.charinfo),
        job = json.encode(PlayerData.job),
        gang = json.encode(PlayerData.gang),
        position = json.encode(PlayerData.position),
        metadata = json.encode(PlayerData.metadata),
        inventory = json.encode(PlayerData.items or {})
    })
end

---Cierra la sesión del personaje actual, guarda sus datos y libera memoria
---@param source number
function VyronCore.Player.Logout(source)
    local Player = VyronCore.Players[source]
    if not Player then return end

    TriggerClientEvent('VyronCore:Client:OnPlayerUnload', source)
    TriggerEvent('VyronCore:Server:OnPlayerUnload', source)

    Player.Functions.Save()
    Wait(150)

    VyronCore.PlayersByCitizenId[Player.PlayerData.citizenid] = nil
    VyronCore.Players[source] = nil
end

---Elimina un personaje de la base de datos verificando su licencia
---@param source number
---@param citizenid string
---@return boolean
function VyronCore.Player.DeleteCharacter(source, citizenid)
    local license = VyronCore.Functions.GetIdentifier(source, 'license')
    local result = VyronSQL.scalar('SELECT license FROM players WHERE citizenid = ?', { citizenid })
    if result and license == result then
        local deleted = VyronSQL.update('DELETE FROM players WHERE citizenid = ?', { citizenid })
        if deleted and deleted > 0 then
            TriggerEvent('VyronCore:Server:CreateLog', 'joinleave', 'Personaje Eliminado', 'red', ('**%s** eliminó el personaje **%s**'):format(GetPlayerName(source), citizenid))
            return true
        end
    else
        DropPlayer(source, _lang('error.exploit_detected') or 'Intento de eliminación no autorizado.')
    end
    return false
end

---Entrega los ítems iniciales configurados en VyronConfig.StarterItems / VyronCore.Shared.StarterItems
---@param source number
function VyronCore.Player.GiveStarterItems(source)
    local Player = VyronCore.Functions.GetPlayer(source)
    if not Player then return end

    local starterList = (VyronConfig and VyronConfig.StarterItems)
        or (VyronCore.Shared and VyronCore.Shared.StarterItems)
        or {}

    for k, v in pairs(starterList) do
        local itemName = type(v) == 'table' and (v.item or v.name) or (type(k) == 'string' and k or nil)
        local amount = type(v) == 'table' and (tonumber(v.amount) or 1) or (tonumber(v) or 1)

        if itemName then
            itemName = tostring(itemName):lower()
            local info = {}
            if itemName == 'id_card' then
                info = {
                    citizenid = Player.PlayerData.citizenid,
                    firstname = Player.PlayerData.charinfo.firstname,
                    lastname = Player.PlayerData.charinfo.lastname,
                    birthdate = Player.PlayerData.charinfo.birthdate,
                    gender = Player.PlayerData.charinfo.gender,
                    nationality = Player.PlayerData.charinfo.nationality
                }
            elseif itemName == 'driver_license' then
                info = {
                    firstname = Player.PlayerData.charinfo.firstname,
                    lastname = Player.PlayerData.charinfo.lastname,
                    birthdate = Player.PlayerData.charinfo.birthdate,
                    type = 'Clase B (Turismos)'
                }
            end
            Player.Functions.AddItem(itemName, amount, nil, info)
        end
    end
end


-- ============================================================================
-- BUCLE DE AUTOGUARDADO Y ARRANQUE DE SALARIOS
-- ============================================================================

CreateThread(function()
    local interval = (VyronConfig.Characters and VyronConfig.Characters.saveInterval) or 5
    while true do
        Wait(interval * 60 * 1000)
        for src, _ in pairs(VyronCore.Players) do
            VyronCore.Player.Save(src)
            Wait(100)
        end
    end
end)

CreateThread(function()
    local interval = (VyronConfig.Money and VyronConfig.Money.paycheckInterval) or 30
    SetTimeout(interval * 60 * 1000, function()
        if PaycheckInterval then
            PaycheckInterval()
        end
    end)
end)
