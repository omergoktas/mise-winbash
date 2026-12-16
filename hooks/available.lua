-- mise-winbash, https://github.com/omergoktas/mise-winbash
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Lists curated winbash release versions.
function PLUGIN:Available(_ctx)
    local winbash = require("winbash")
    local result = {}
    for _, version in ipairs(winbash.versions) do
        table.insert(result, { version = version })
    end
    return result
end
