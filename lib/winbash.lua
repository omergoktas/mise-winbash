-- mise-winbash, https://github.com/omergoktas/mise-winbash
-- SPDX-License-Identifier: MIT
-- Copyright (c) 2026 Ömer Göktaş

-- Curated native Windows Bash releases, SHA-256-verified installation, applet
-- linking, and environment setup shared by the hooks.

local archiver = require("archiver")
local checksum = require("checksum")
local cmd = require("cmd")
local file = require("file")
local http = require("http")
local log = require("log")

local M = {}

M.versions = {
    "1.0.0",
}

-- BusyBox applets linked alongside bash, sh and env in winuxcmd/bin.
-- Leaves out unzip (which writes outside its target on Windows paths) and
-- utilities niubash already implements natively.
M.applets = {
    "awk",
    "bc",
    "bunzip2",
    "bzcat",
    "bzip2",
    "dc",
    "ed",
    "gunzip",
    "gzip",
    "hd",
    "iconv",
    "lzcat",
    "lzma",
    "uncompress",
    "unlzma",
    "unxz",
    "uudecode",
    "uuencode",
    "uuidgen",
    "wget",
    "xz",
    "xzcat",
    "zcat",
}

-- Each winbash version pins the exact mirrored release URLs and SHA-256
-- digests for both Windows architectures (windows-amd64 and windows-arm64).
M.releases = {
    ["1.0.0"] = {
        niubash = {
            ["windows-amd64"] = {
                name = "niubash-v1.5.1-win-x64.tar.gz",
                url = "https://github.com/omergoktas/mise-winbash/releases/download/niubash-v1.5.1/niubash-v1.5.1-win-x64.tar.gz",
                sha256 = "d3f5141172585cf7a2e31d21f4ad61d0514b74292ce499eef86c0e3d178d01a8",
            },
            ["windows-arm64"] = {
                name = "niubash-v1.5.1-win-arm64.tar.gz",
                url = "https://github.com/omergoktas/mise-winbash/releases/download/niubash-v1.5.1/niubash-v1.5.1-win-arm64.tar.gz",
                sha256 = "50f2b32cf74983c2eaa0c591196503db3cc00e92c0aac8b63ab60cf6a560123c",
            },
        },
        busybox = {
            ["windows-amd64"] = {
                name = "busybox-w64-FRP-6354-g5f09fb446.exe",
                url = "https://github.com/omergoktas/mise-winbash/releases/download/busybox-w32-FRP-6354-g5f09fb446/busybox-w64-FRP-6354-g5f09fb446.exe",
                sha256 = "95343c871869cc0ab57ecec26b2f9af0370eb9c954f7e5ddd017163e4e0d09a0",
            },
            ["windows-arm64"] = {
                name = "busybox-w64a-FRP-6354-g5f09fb446.exe",
                url = "https://github.com/omergoktas/mise-winbash/releases/download/busybox-w32-FRP-6354-g5f09fb446/busybox-w64a-FRP-6354-g5f09fb446.exe",
                sha256 = "ef426a4967f0a4657343242e85c290a8fb3272c6145c230439c587a0a97f9969",
            },
        },
    },
}

local function unique()
    local address = tostring({}):match("(%x+)$") or ""
    return tostring(os.time()) .. "-" .. address .. "-" .. tostring(math.random(100000, 999999))
end

local function move_replace(src, dst)
    if os.rename(src, dst) then
        return
    end
    os.remove(dst)
    assert(os.rename(src, dst))
end

local function rename(src, dst)
    local ok, moved, why = pcall(os.rename, src, dst)
    if ok and moved then
        return true
    end
    return false, ok and why or moved
end

local function verified(path, spec)
    return file.exists(path) and pcall(checksum.verify, path, "sha256:" .. spec.sha256)
end

-- Moves each file of an unpacked tree that the install lacks into place, so
-- a repair brings back a file deleted from a folder that stayed.
local function fill_missing(from, to)
    for _, entry in ipairs(file.list(from)) do
        local name = entry:match("([^\\/]+)[\\/]*$")
        local source, target = file.join_path(from, name), file.join_path(to, name)
        if file.stat(source).is_dir then
            fill_missing(source, target)
        elseif not file.exists(target) then
            file.mkdir(to)
            file.move(source, target)
        end
    end
end

local function copy_atomic(src, dst)
    local reader, rerr = io.open(src, "rb")
    if not reader then
        error("cannot read " .. src .. ": " .. tostring(rerr), 0)
    end
    local data = reader:read("*a")
    reader:close()

    local partial = dst .. ".tmp-" .. unique()
    local ok, err = pcall(function()
        local writer, werr = io.open(partial, "wb")
        if not writer then
            error("cannot write " .. partial .. ": " .. tostring(werr), 0)
        end
        writer:write(data)
        writer:close()
        move_replace(partial, dst)
    end)
    if not ok then
        os.remove(partial)
        error(err, 0)
    end
end

local function home_dir()
    local home = os.getenv("USERPROFILE") or os.getenv("HOME")
    if not home or home == "" then
        return nil
    end
    return home
end

function M.bin_dir(root)
    return file.join_path(root, "winuxcmd", "bin")
end

function M.setup_done_path()
    local home = home_dir()
    if not home then
        return nil
    end
    return file.join_path(home, ".niubash", ".setup-done")
end

function M.validate_version(version)
    if not M.releases[version] then
        error("unknown winbash version '" .. tostring(version) .. "' (available: " .. table.concat(M.versions, ", ") .. ")", 0)
    end
    return M.releases[version]
end

local function platform_specs(version)
    if RUNTIME.osType ~= "windows" then
        error("winbash is for Windows only, not " .. tostring(RUNTIME.osType), 0)
    end
    local release = M.validate_version(version)
    local key = RUNTIME.osType .. "-" .. RUNTIME.archType
    local niubash = release.niubash[key]
    local busybox = release.busybox[key]
    if not niubash or not busybox then
        error("winbash " .. version .. " has no build for " .. key, 0)
    end
    return niubash, busybox
end

local function download_verified(spec, cache_dir)
    file.mkdir(cache_dir)
    local cached = file.join_path(cache_dir, spec.name)
    if verified(cached, spec) then
        return cached
    end
    local partial = cached .. ".tmp-" .. unique()
    log.info("downloading " .. spec.name)
    local ok_dl, err_dl = pcall(http.download_file, { url = spec.url }, partial)
    if not ok_dl then
        os.remove(partial)
        error("failed to download " .. spec.url .. ": " .. tostring(err_dl), 0)
    end
    local ok_sum, err_sum = pcall(checksum.verify, partial, "sha256:" .. spec.sha256)
    if not ok_sum then
        os.remove(partial)
        error("SHA-256 verification failed for " .. spec.name .. ": " .. tostring(err_sum), 0)
    end
    -- Windows refuses to replace a file another install has open.
    if not rename(partial, cached) and not verified(cached, spec) then
        pcall(os.remove, cached)
        local moved, why = rename(partial, cached)
        if not moved then
            pcall(os.remove, partial)
            error("cannot put " .. spec.name .. " in " .. cache_dir .. ": " .. tostring(why), 0)
        end
    end
    pcall(os.remove, partial)
    return cached
end

function M.ensure_setup_done()
    local path = M.setup_done_path()
    if not path or file.exists(path) then
        return
    end
    file.mkdir(file.join_path(home_dir(), ".niubash"))
    local handle = io.open(path, "wb")
    if handle then
        handle:close()
    end
end

function M.install(root, version)
    local niubash, busybox = platform_specs(version)
    local cache_dir = file.join_path(RUNTIME.cacheDirPath or root, "downloads")
    local bin_dir = M.bin_dir(root)

    if not file.exists(file.join_path(root, "niu.exe")) or not file.exists(file.join_path(bin_dir, "bash.exe")) then
        local archive = download_verified(niubash, cache_dir)
        local unpacked = file.join_path(root, ".tmp-" .. unique())
        local ok, err = pcall(function()
            archiver.decompress(archive, unpacked, { strip_components = 1 })
            fill_missing(unpacked, root)
        end)
        pcall(file.remove, unpacked, { recursive = true })
        if not ok then
            error(err, 0)
        end
        if not file.exists(file.join_path(root, "niu.exe")) or not file.exists(file.join_path(bin_dir, "bash.exe")) then
            error("winbash archive unpacked without niu.exe or winuxcmd/bin/bash.exe", 0)
        end
    end

    local busybox_exe = file.join_path(bin_dir, "busybox.exe")
    local busybox_refreshed = false
    if not (file.exists(busybox_exe) and pcall(checksum.verify, busybox_exe, "sha256:" .. busybox.sha256)) then
        local cached_busybox = download_verified(busybox, cache_dir)
        copy_atomic(cached_busybox, busybox_exe)
        busybox_refreshed = true
    end

    for _, applet in ipairs(M.applets) do
        local target = file.join_path(bin_dir, applet .. ".exe")
        if busybox_refreshed or not file.exists(target) then
            cmd.exec(target, { shell = { busybox_exe, "ln", "-f", busybox_exe } })
        end
    end

    M.ensure_setup_done()
end

function M.is_satisfied(root, version)
    if RUNTIME.osType ~= "windows" then
        return false, "winbash is for Windows only"
    end
    local ok, err = pcall(M.validate_version, version)
    if not ok then
        return false, tostring(err)
    end
    local bin_dir = M.bin_dir(root)
    if not file.exists(file.join_path(root, "niu.exe")) or not file.exists(file.join_path(bin_dir, "bash.exe")) then
        return false, "shell binaries are missing"
    end
    if not file.exists(file.join_path(bin_dir, "busybox.exe")) then
        return false, "busybox.exe is missing"
    end
    for _, applet in ipairs(M.applets) do
        if not file.exists(file.join_path(bin_dir, applet .. ".exe")) then
            return false, "missing utility " .. applet .. ".exe"
        end
    end
    local marker = M.setup_done_path()
    if marker and not file.exists(marker) then
        return false, "first-run marker is missing"
    end
    return true, nil
end

local function optional_string(options, key)
    local value = options and options[key]
    if value == nil or value == "" then
        return nil
    end
    if type(value) ~= "string" then
        error('the winbash "' .. key .. '" option must be a string', 0)
    end
    return value
end

function M.env_keys(root, options)
    if RUNTIME.osType ~= "windows" then
        return {}
    end
    local home = home_dir()
    local histfile = home and (home:gsub("\\", "/") .. "/.bash_history") or nil
    local inputrc = optional_string(options, "inputrc")

    local keys = {
        { key = "NIU_UPDATE_CHECK", value = "0" },
        { key = "NIU_RC_POLICY", value = "bashrc-fallback" },
    }
    if histfile then
        keys[#keys + 1] = { key = "HISTFILE", value = histfile }
    end
    if inputrc then
        keys[#keys + 1] = { key = "INPUTRC", value = inputrc }
    end
    keys[#keys + 1] = { key = "PATH", value = M.bin_dir(root) }
    return keys
end

return M
