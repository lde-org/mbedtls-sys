-- build.lua — static mbedTLS for packages that need TLS.
--
-- Builds one pinned release as static, position-independent libraries and
-- installs include/ + lib/libmbedtls.a + lib/libmbedx509.a + lib/libmbedcrypto.a
-- into the package's output directory. curl-sys and git2-sys read them through
-- build:dependency("mbedtls-sys"), so both link the same archives.
--
-- Sources and the build tree live in cacheDir, keyed by target, so a rebuild
-- for the same target continues incrementally; the output directory only gets
-- the installed headers and archives.

local build = require("lde-build")

-- lde locks in what a build starts, and ninja does not work like that on Windows: it cannot open its own pipes.
local GENERATOR = jit.os == "Windows" and '-G "MinGW Makefiles" -DCMAKE_MAKE_PROGRAM="%MAKE%"' or "-GNinja"
-- Without a number, make starts everything at once.
local PARALLEL = jit.os == "Windows" and " --parallel %NUMBER_OF_PROCESSORS%" or " --parallel"

-- >= 3.6.4 is required: 3.6.2 built with GCC 15+ breaks every TLS 1.3 handshake
-- (mbedTLS issues #9814 and #10234), and host builds use gcc here.
local VERSION = "3.6.8"
local NAME = "mbedtls-" .. VERSION

local targetKey = (build.target or "host"):gsub("[^%w._-]", "_")
local cache = build.cacheDir .. "/" .. targetKey
local tarball = cache .. "/" .. NAME .. ".tar.bz2"
local src = cache .. "/" .. NAME

if not build:exists(tarball) then
	build:write(tarball, build:fetch(
		"https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-" .. VERSION
			.. "/" .. NAME .. ".tar.bz2"))
end

if not build:exists(src .. "/CMakeLists.txt") then
	build:sh('tar -xjf "' .. tarball .. '" -C "' .. cache .. '"')
end

-- Its warnings are not fatal here: a newer compiler than its release knew warns
-- about code that is correct, and that is not this build's to fail on.
---@format disable-next
build:sh('cmake -S "' .. src .. '" -B "' .. src .. '/build" ' .. GENERATOR .. ' -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS=-g0 -DMBEDTLS_FATAL_WARNINGS=OFF -DENABLE_PROGRAMS=OFF -DENABLE_TESTING=OFF -DUSE_SHARED_MBEDTLS_LIBRARY=OFF -DUSE_STATIC_MBEDTLS_LIBRARY=ON -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_INSTALL_PREFIX="' .. build.outDir .. '"')
build:sh('cmake --build "' .. src .. '/build"' .. PARALLEL .. ' --target install')
