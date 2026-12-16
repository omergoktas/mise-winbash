-- mise-winbash, https://github.com/omergoktas/mise-winbash
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Exports the Windows shell environment variables and puts winbash's bin
-- folder on PATH.
function PLUGIN:EnvKeys(ctx)
    local winbash = require("winbash")
    return winbash.env_keys(ctx.path, ctx.options)
end
