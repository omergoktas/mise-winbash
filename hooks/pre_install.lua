-- mise-winbash, https://github.com/omergoktas/mise-winbash
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Hands mise no download: PostInstall downloads and SHA-256-verifies the
-- pinned upstream archives for this winbash release itself.
function PLUGIN:PreInstall(ctx)
    local winbash = require("winbash")
    winbash.validate_version(ctx.version)
    return { version = ctx.version }
end
