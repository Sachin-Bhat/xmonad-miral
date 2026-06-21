# xmonad-miral

Experimental MirAL backend spike for xmonad-style Wayland window management.

## Screenshot

![xmonad-miral running on Artix](assets/xmonad-miral-on-artix.png)

## Dependency Discovery

The build uses `pkg-config` to discover MirAL:

```sh
pkg-config --modversion miral
```

Contributor installs in `/usr` normally work without environment variables because distro packages place `miral.pc` under `/usr/lib/pkgconfig`.

CMake source installs that use the default prefix normally install under `/usr/local`; those work when `/usr/local/lib/pkgconfig` is part of `pkg-config`'s search path. On many systems that is already true.

For a custom source install under `$HOME/.local`, this shell needs:

```sh
. ./scripts/dev-env.sh
```

That helper prepends:

- `$HOME/.local/lib/pkgconfig` for build discovery
- `$HOME/.local/lib` for runtime linking
- `$HOME/.local/bin` for Mir demo tools

The project does not hard-code any user-specific home directory.

## Build

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build --parallel 8
```

## Smoke Test

```sh
./build/xmonad-miral --help
```

## Nested Run

From an X11 session:

```sh
WAYLAND_DISPLAY=wayland-99 ./build/xmonad-miral --platform-display-libs mir:x11
```

Then run Wayland clients with:

```sh
WAYLAND_DISPLAY=wayland-99 <client>
```

## Verified Local Commands

With Mir installed to `$HOME/.local`:

```sh
. ./scripts/dev-env.sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build --parallel 8
./build/model-test
./build/model-bridge-smoke
./build/xmonad-miral --help
```

Nested X11 smoke test:

```sh
. ./scripts/dev-env.sh
mkdir -p build/runtime
export XDG_RUNTIME_DIR="$(pwd)/build/runtime"
export WAYLAND_DISPLAY=xmonad-miral-test
./build/xmonad-miral --platform-display-libs mir:x11 --x11-output 640x480
```

Then connect a Wayland client in another shell:

```sh
. ./scripts/dev-env.sh
export XDG_RUNTIME_DIR="$(pwd)/build/runtime"
WAYLAND_DISPLAY=xmonad-miral-test mir_demo_client_wayland
```

## License

BSD-3-Clause. See [LICENSE](LICENSE).
