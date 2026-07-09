# xmonad-miral

Experimental MirAL backend spike for xmonad-style Wayland window management.

## Screenshot

![xmonad-miral running on Artix](assets/xmonad-miral-on-artix.png)

## Dependency Discovery

The build uses `pkg-config` to discover MirAL:

```sh
pkg-config --modversion miral
```

Distro/default `/usr` installs normally work without environment variables because `miral.pc` is already in the default `pkg-config` search path.

For a custom MirAL source install under `$HOME/.local`, use:

```sh
. ./scripts/dev-env.sh
```

That helper prepends:

- `$HOME/.local/lib/pkgconfig` for build discovery
- `$HOME/.local/lib` for runtime linking
- `$HOME/.local/bin` for Mir demo tools

The project does not hard-code any user-specific home directory.

## Example Config

When MirAL is found, `examples/xmonad.hs` builds to `build/example-xmonad-miral` through the `example_config` target.

```haskell
import XMonadMiral

main :: IO ()
main =
  xmonadMiral $ def
    { terminal = "wezterm"
    , modMask = mod4Mask
    , layoutHook = Tall 1 (3 / 100) (1 / 2) ||| Full
    , manageHook = composeAll
        [ appId =? "firefox" --> doShift "2"
        , title =? "Picture-in-Picture" --> doFloat
        ]
    }
```

## Build And Verify

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build --parallel 8
ctest --test-dir build --output-on-failure
```

When MirAL is found, the compositor executable and example config target are available:

```sh
cmake --build build --target example_config --parallel 8
./build/xmonad-miral --help
./build/example-xmonad-miral --help
```

## Keybindings

The initial spike accepts either Alt or Super/Meta as `Mod`.

| Binding | Action |
| --- | --- |
| `Mod+j` | Focus next window |
| `Mod+k` | Focus previous window |
| `Mod+h` | Shrink master area |
| `Mod+l` | Expand master area |
| `Mod+Ctrl+j` | Shrink focused window vertically |
| `Mod+Ctrl+k` | Grow focused window vertically |
| `Mod+Return` | Launch configured terminal |
| `Mod+Shift+Return` | Swap focused window with master |
| `Mod+Space` | Toggle layout |
| `Mod+Shift+c` | Ask focused client to close |

MirAL's `FloatingWindowManager` bindings still run first, including `Alt+F4`.

## No-MirAL Test Path

```sh
mkdir -p build/no-miral-pkgconfig
PKG_CONFIG_LIBDIR="$(pwd)/build/no-miral-pkgconfig" PKG_CONFIG_PATH= \
  cmake -S . -B build-no-miral -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build-no-miral --target model_test config_test host_test --parallel 8
ctest --test-dir build-no-miral --output-on-failure
```

## Nested X11 Smoke

From an X11 session:

```sh
export XDG_RUNTIME_DIR=/run/user/$(id -u)
export WAYLAND_DISPLAY=xmonad-miral-test
./build/example-xmonad-miral --platform-display-libs mir:x11 --x11-output 640x480
```

Then run Wayland clients with:

```sh
export XDG_RUNTIME_DIR=/run/user/$(id -u)
export WAYLAND_DISPLAY=xmonad-miral-test
<client>
```

Keyboard check with WezTerm:

```sh
. ./scripts/dev-env.sh
export XDG_RUNTIME_DIR=/run/user/$(id -u)
WAYLAND_DISPLAY=xmonad-miral-test wezterm --config enable_wayland=true start --always-new-process --cwd .
```

Launch three clients, then verify:

- `Mod+j` and `Mod+k` move focus between terminals.
- `Mod+Return` launches the configured terminal.
- `Mod+h` and `Mod+l` resize the master area horizontally.
- `Mod+Ctrl+j` and `Mod+Ctrl+k` resize the focused terminal vertically.
- `Mod+Shift+Return` moves the focused terminal into the master area.
- `Mod+Space` toggles between tall and full layouts.
- `Mod+Shift+c` closes the focused terminal.

## License

BSD-3-Clause. See [LICENSE](LICENSE).
