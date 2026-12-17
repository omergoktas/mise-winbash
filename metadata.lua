-- mise-winbash, https://github.com/omergoktas/mise-winbash
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- A mise tool plugin that installs a curated native Bash environment for
-- Windows under versioned winbash releases.
PLUGIN = {
    name = "winbash",
    version = "1.1.0",
    description = "Native Bash and Unix utilities for Windows",
    homepage = "https://github.com/omergoktas/mise-winbash",
    license = "MIT",
    -- PreInstall returns no URL: PostInstall downloads and SHA-256-verifies
    -- the pinned components itself, so `mise install --locked` needs no URL
    -- in mise.lock.
    downloads = false,
}
