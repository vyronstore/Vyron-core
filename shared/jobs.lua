--[[
    Vyron Core (Vyron-core) - Definición Maestra de Trabajos y Rangos
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Shared = VyronCore.Shared or {}

-- true: Fuerza el estado defaultDuty al entrar | false: Mantiene el último estado guardado en base de datos
VyronCore.Shared.ForceJobDefaultDutyAtLogin = true

VyronCore.Shared.Jobs = {
    unemployed = {
        label = 'Civil',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Desempleado', payment = 25 }
        }
    },
    delivery = {
        label = 'Vyron Express',
        type = 'logistics',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Repartidor Novato', payment = 50 },
            ['1'] = { name = 'Repartidor Veterano', payment = 75 },
            ['2'] = { name = 'Jefe de Logística', isboss = true, payment = 110 }
        }
    },
    bus = {
        label = 'Autobuses Urbanos',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Conductor', payment = 50 }
        }
    },
    judge = {
        label = 'Juzgado',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Juez', payment = 120 }
        }
    },
    lawyer = {
        label = 'Bufete de Abogados',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Abogado Asociado', payment = 65 }
        }
    },
    reporter = {
        label = 'Weazel News',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Periodista', payment = 55 }
        }
    },
    trucker = {
        label = 'Transportista',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Camionero', payment = 60 }
        }
    },
    tow = {
        label = 'Grúas Municipales',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Operario de Grúa', payment = 55 }
        }
    },
    garbage_collector = {
        label = 'Limpieza Urbana',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Basurero', payment = 50 }
        }
    },
    vineyard = {
        label = 'Viñedos',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Recolector', payment = 50 }
        }
    },
    hotdog = {
        label = 'Puesto de Comida',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Vendedor', payment = 45 }
        }
    },
    hunter = {
        label = 'Cazador',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Novato', payment = 50 }
        }
    },
    builder = {
        label = 'Construcción',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Peón', payment = 50 }
        }
    },
    police = {
        label = 'Policía Nacional',
        type = 'leo',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Recluta', payment = 60 },
            ['1'] = { name = 'Agente', payment = 85 },
            ['2'] = { name = 'Sargento', payment = 110 },
            ['3'] = { name = 'Teniente', payment = 135 },
            ['4'] = { name = 'Comisario', isboss = true, payment = 165 }
        }
    },
    ambulance = {
        label = 'Servicios Médicos',
        type = 'ems',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Técnico en Urgencias', payment = 55 },
            ['1'] = { name = 'Técnico Avanzado', payment = 70 },
            ['2'] = { name = 'Médico', payment = 90 },
            ['3'] = { name = 'Médico Senior', payment = 110 },
            ['4'] = { name = 'Cirujano', payment = 125 },
            ['5'] = { name = 'Jefe de Guardia', payment = 140 },
            ['6'] = { name = 'Subdirector', payment = 155 },
            ['7'] = { name = 'Director General', isboss = true, payment = 175 }
        }
    },
    realestate = {
        label = 'Inmobiliaria',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Agente en Prácticas', payment = 50 },
            ['1'] = { name = 'Agente Residencial', payment = 75 },
            ['2'] = { name = 'Agente Comercial', payment = 100 },
            ['3'] = { name = 'Bróker', payment = 125 },
            ['4'] = { name = 'Director', isboss = true, payment = 150 }
        }
    },
    taxi = {
        label = 'Downtown Cab Co.',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Taxista Novato', payment = 50 },
            ['1'] = { name = 'Conductor', payment = 70 },
            ['2'] = { name = 'Conductor VIP', payment = 90 },
            ['3'] = { name = 'Encargado', payment = 115 },
            ['4'] = { name = 'Gerente', isboss = true, payment = 140 }
        }
    },
    cardealer = {
        label = 'Concesionario',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Aprendiz', payment = 50 },
            ['1'] = { name = 'Comercial', payment = 75 },
            ['2'] = { name = 'Ventas Corporativas', payment = 100 },
            ['3'] = { name = 'Financiero', payment = 125 },
            ['4'] = { name = 'Gerente', isboss = true, payment = 150 }
        }
    },
    mechanic = {
        label = 'LS Customs',
        type = 'mechanic',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Aprendiz', payment = 50 },
            ['1'] = { name = 'Mecánico Novato', payment = 75 },
            ['2'] = { name = 'Mecánico Experimentado', payment = 100 },
            ['3'] = { name = 'Jefe de Taller', payment = 125 },
            ['4'] = { name = 'Gerente', isboss = true, payment = 150 }
        }
    },
    mechanic2 = {
        label = 'LS Customs Norte',
        type = 'mechanic',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Aprendiz', payment = 50 },
            ['1'] = { name = 'Mecánico Novato', payment = 75 },
            ['2'] = { name = 'Mecánico Experimentado', payment = 100 },
            ['3'] = { name = 'Jefe de Taller', payment = 125 },
            ['4'] = { name = 'Gerente', isboss = true, payment = 150 }
        }
    },
    mechanic3 = {
        label = 'LS Customs Puerto',
        type = 'mechanic',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Aprendiz', payment = 50 },
            ['1'] = { name = 'Mecánico Novato', payment = 75 },
            ['2'] = { name = 'Mecánico Experimentado', payment = 100 },
            ['3'] = { name = 'Jefe de Taller', payment = 125 },
            ['4'] = { name = 'Gerente', isboss = true, payment = 150 }
        }
    },
    beeker = {
        label = 'Beeker\'s Garage',
        type = 'mechanic',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Aprendiz', payment = 50 },
            ['1'] = { name = 'Mecánico Novato', payment = 75 },
            ['2'] = { name = 'Mecánico Experimentado', payment = 100 },
            ['3'] = { name = 'Jefe de Taller', payment = 125 },
            ['4'] = { name = 'Gerente', isboss = true, payment = 150 }
        }
    },
    bennys = {
        label = 'Benny\'s Original Motor Works',
        type = 'mechanic',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Aprendiz', payment = 50 },
            ['1'] = { name = 'Mecánico Novato', payment = 75 },
            ['2'] = { name = 'Mecánico Experimentado', payment = 100 },
            ['3'] = { name = 'Jefe de Taller', payment = 125 },
            ['4'] = { name = 'Gerente', isboss = true, payment = 150 }
        }
    }
}
