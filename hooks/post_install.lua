-- mise-winbash, https://github.com/omergoktas/mise-winbash
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Installs the pinned native Bash shell and curated Unix utilities for this
-- winbash release and creates the first-run marker so interactive sessions
-- start quietly.
function PLUGIN:PostInstall(ctx)
    local winbash = require("winbash")
    winbash.install(ctx.rootPath, ctx.runtimeVersion)
end
