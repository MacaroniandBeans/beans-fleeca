
Config = {}

Config.Keycard = 'parta'
Config.Inventory = "ox" 
Config.GlobalCooldownEnabled = true

Config.RequiredPolice = 0

Config.PoliceJobs = {
    ["police"] = true,
    ["sheriff"] = true
}

Config.HackingXP = {
    enabled = true,
    minigame = {
        skill = "hacking",
        amount = 10,
        failAmount = 20
    }
}

Config.HackStrikes = {
    enabled = true,
    maxStrikes = 3,
    lootPenalty = {
        [0] = 0,    -- 0 strikes
        [1] = 15,   -- 1 strike = -15%
        [2] = 30,
        [3] = 50    -- max penalty
    }
}



Config.Banks = {
['hawick'] = {
    powerbox = {
        coords = vector3(320.04, -316.054, 51.115),
        radius = 2.0,
        busy = false,
        minigame = "ps-ui:var"
    },
camera = {
    hacked = false,
    coords = vector4(316.02, -282.437, 55.5, 67.646), -- fallback cam coords (optional)
    rotation = { -15.0, 67.646 }, -- pitch, heading
    securitysystem = vector3(316.212, -282.713, 56.498), -- ✅ actual prop position
    officePanel = vector3(310.47, -278.82, 54.61), -- keep this if you aim elsewhere
    vaultTerminal = vector3(311.188, -284.345, 54.165),
    minigame = "ps-ui:var"
},
    doorids = {
        officedoor = "hawick fleeca office",
        vault = "bank fleeca above pillbox vault",
    },
    vaultdoor = {
        coords = vector3(312.85, -284.49, 54.16),
        heading = {
            closed = 250.0,
            open = 160.0
        }
    },
    bankManager = {
        coords = vector4(309.704, -275.541, 54.164, 220.428),
        radius = 40.0,
        model = `cs_bankman`
    },
    hackpcs = {
        minigame = "ps-ui:var",
        PC1 = vector3(311.017, -279.106, 54.581),
        PC2 = vector3(312.969, -279.821, 54.575),
        PC3 = vector3(314.676, -280.447, 54.581)
    },
    SecurityBox = {
        coords = vector4(312.765, -287.792, 54.165, 341.675),
        pedModel = `s_m_m_security_01`,
        spawnChance = 100,
        radius = 40.0,
        lootTable = {
            { item = "partb", chance = 70 },
            { item = "partc", chance = 30 }
        }
    },
    hackScene = {
        coords = vec3(311.18, -284.34, 54.16),
        heading = 152.499,
    },
    vaultLoot = {
        spots = {
            vector3(313.52453613281, -282.72903442383, 54.710192871094),
            vector3(315.7995300293, -285.02627563477, 54.627051544189),
            vector3(315.17254638672, -288.39056396484, 54.546488952637),
            vector3(312.40435791016, -289.40612792969, 54.507014465332),
            vector3(310.89852905273, -286.71722412109, 54.532855224609),
        },
        lootTable = {
            { item = "goldbar", chance = 50 },
            { item = "inkedbills", chance = 100 },
            { item = "diamond", chance = 20 }
        },
        minigame = "ps-ui:var"
    },
    gateHackScene = {
    coords = vector3(312.83483886719, -284.99145507812, 54.385039520264),
    heading = 156.357
    },
    
},

-- Uncomment and configure additional banks below:
--[[
['legion square'] = {
    powerbox = {
        coords = vector3(319.80960083008, -315.75164794922, 50.831214141846),
        radius = 2.0,
        busy = false,
        minigame = "ps-ui:var"
    },
    camera = {
        hacked = false,
        coords = vector4(316.02, -282.437, 55.5, 67.646),
        rotation = { -15.0, 67.646 },
        securitysystem = vector3(316.212, -282.713, 56.498),
        officePanel = vector3(310.47, -278.82, 54.61),
        vaultTerminal = vector3(311.188, -284.345, 54.165),
        minigame = "ps-ui:var"
    },
    doorids = {
        officedoor = "legion fleeca office",
        vault = "legion fleeca vault",
    },
    vaultdoor = {
        coords = vector3(0.0, 0.0, 0.0), -- TODO: Configure coordinates
        heading = {
            closed = 250.0,
            open = 160.0
        }
    },
    bankManager = {
        coords = vector4(0.0, 0.0, 0.0, 0.0), -- TODO: Configure coordinates
        radius = 40.0,
        model = `cs_bankman`
    },
    hackpcs = {
        minigame = "ps-ui:var",
        PC1 = vector3(0.0, 0.0, 0.0), -- TODO: Configure coordinates
        PC2 = vector3(0.0, 0.0, 0.0), -- TODO: Configure coordinates
        PC3 = vector3(0.0, 0.0, 0.0)  -- TODO: Configure coordinates
    },
    SecurityBox = {
        coords = vector4(0.0, 0.0, 0.0, 0.0), -- TODO: Configure coordinates
        pedModel = `s_m_m_security_01`,
        spawnChance = 100,
        radius = 40.0,
        lootTable = {
            { item = "partb", chance = 70 },
            { item = "partc", chance = 30 }
        }
    },
    hackScene = {
        coords = vec3(0.0, 0.0, 0.0), -- TODO: Configure coordinates
        heading = 152.499,
    },
    vaultLoot = {
        spots = {
            vector3(0.0, 0.0, 0.0), -- TODO: Configure coordinates
            vector3(0.0, 0.0, 0.0),
            vector3(0.0, 0.0, 0.0),
            vector3(0.0, 0.0, 0.0),
            vector3(0.0, 0.0, 0.0),
        },
        lootTable = {
            { item = "goldbar", chance = 50 },
            { item = "inkedbills", chance = 100 },
            { item = "diamond", chance = 20 }
        },
        minigame = "ps-ui:var"
    },
    gateHackScene = {
        coords = vector3(0.0, 0.0, 0.0), -- TODO: Configure coordinates
        heading = 156.357
    },
},

['paleto'] = {
    powerbox = {
        coords = vec3(-105.23, 6472.85, 31.63),
        radius = 2.0,
        busy = false,
        minigame = "ps-ui:var"
    },
    -- TODO: Add complete bank configuration
},
]]
}





