--[[
    Vyron Core (Vyron-core) - Definición Maestra de Bandas y Organizaciones
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Shared = VyronCore.Shared or {}

VyronCore.Shared.Gangs = {
    none = {
        label = 'Sin Banda',
        grades = {
            ['0'] = { name = 'Sin afiliación' }
        }
    },
    lostmc = {
        label = 'The Lost MC',
        grades = {
            ['0'] = { name = 'Prospecto' },
            ['1'] = { name = 'Miembro' },
            ['2'] = { name = 'Sargento de Armas' },
            ['3'] = { name = 'Presidente', isboss = true }
        }
    },
    ballas = {
        label = 'Ballas',
        grades = {
            ['0'] = { name = 'Novato' },
            ['1'] = { name = 'Soldado' },
            ['2'] = { name = 'Teniente' },
            ['3'] = { name = 'Líder', isboss = true }
        }
    },
    vagos = {
        label = 'Los Santos Vagos',
        grades = {
            ['0'] = { name = 'Novato' },
            ['1'] = { name = 'Sicario' },
            ['2'] = { name = 'Mano Derecha' },
            ['3'] = { name = 'Patrón', isboss = true }
        }
    },
    cartel = {
        label = 'Cártel',
        grades = {
            ['0'] = { name = 'Recluta' },
            ['1'] = { name = 'Ejecutor' },
            ['2'] = { name = 'Lugarteniente' },
            ['3'] = { name = 'Jefe', isboss = true }
        }
    },
    families = {
        label = 'The Families',
        grades = {
            ['0'] = { name = 'Novato' },
            ['1'] = { name = 'Miembro' },
            ['2'] = { name = 'Veterano' },
            ['3'] = { name = 'OG', isboss = true }
        }
    },
    triads = {
        label = 'Tríadas',
        grades = {
            ['0'] = { name = 'Iniciado' },
            ['1'] = { name = 'Guardia' },
            ['2'] = { name = 'Consejero' },
            ['3'] = { name = 'Dragón', isboss = true }
        }
    }
}
