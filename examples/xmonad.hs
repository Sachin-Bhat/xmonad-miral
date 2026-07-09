import XMonadMiral

main :: IO ()
main =
  xmonadMiral $ def
    { terminal = "wezterm --config enable_wayland=true start --always-new-process"
    , modMask = mod4Mask
    , layoutHook = Tall 1 (3 / 100) (1 / 2) ||| Full
    , manageHook = composeAll
        [ appId =? "firefox" --> doShift "2"
        , title =? "Picture-in-Picture" --> doFloat
        ]
    }
