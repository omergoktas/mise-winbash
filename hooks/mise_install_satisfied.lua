-- mise-winbash, https://github.com/omergoktas/mise-winbash
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Reports whether the installed winbash release holds its shell binaries,
-- linked utilities, and first-run marker, from disk alone with no network.
function PLUGIN:MiseInstallSatisfied(ctx)
    local winbash = require("winbash")
    local ok, satisfied, reason = pcall(winbash.is_satisfied, ctx.path, ctx.version)
    if not ok then
        return { satisfied = false, reason = tostring(satisfied) }
    end
    if not satisfied then
        return { satisfied = false, reason = reason }
    end
    return { satisfied = true }
end
