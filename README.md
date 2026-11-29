# mbedtls-sys

Static mbedTLS build for linking to libraries that need it.

## Usage

The output directory can be used via `build:dependency("mbedtls-sys")` which has this format:

- `include/`: headers
- `lib/`: archives

So then you can use it in your build script with other native libraries such as libgit2, curl, etc.
