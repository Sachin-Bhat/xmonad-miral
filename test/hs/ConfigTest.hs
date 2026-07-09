module Main where

import qualified Data.Map.Strict as Map
import XMonadMiral

assertEqual :: (Eq a, Show a) => String -> a -> a -> IO ()
assertEqual label expected actual
  | expected == actual = pure ()
  | otherwise = error (label ++ "\nexpected: " ++ show expected ++ "\nactual:   " ++ show actual)

main :: IO ()
main = do
  let config =
        def
          { terminal = "wezterm"
          , modMask = mod4Mask
          , layoutHook = Tall 1 (3 / 100) (1 / 2) ||| Full
          , manageHook =
              composeAll
                [ appId =? "firefox" --> doShift "2"
                , title =? "Picture-in-Picture" --> doFloat
                ]
          }

  assertEqual "terminal override is stored" "wezterm" (terminal config)
  assertEqual "workspace defaults follow xmonad convention" (map show [1 :: Int .. 9]) (workspaces config)
  assertEqual
    "mod-return spawns configured terminal"
    (Just (spawn "wezterm"))
    (Map.lookup (mod4Mask, xK_Return) (keys config config))
  assertEqual
    "mod-shift-return swaps focused window with master"
    (Just swapMaster)
    (Map.lookup (mod4Mask .|. shiftMask, xK_Return) (keys config config))
  assertEqual
    "mod-shift-c is kill"
    (Just kill)
    (Map.lookup (mod4Mask .|. shiftMask, xK_c) (keys config config))
  assertEqual
    "mod-h shrinks master area"
    (Just shrink)
    (Map.lookup (mod4Mask, xK_h) (keys config config))
  assertEqual
    "mod-l expands master area"
    (Just expand)
    (Map.lookup (mod4Mask, xK_l) (keys config config))
  assertEqual
    "mod-ctrl-k grows focused window vertically"
    (Just growVertical)
    (Map.lookup (mod4Mask .|. controlMask, xK_k) (keys config config))
  assertEqual
    "mod-ctrl-j shrinks focused window vertically"
    (Just shrinkVertical)
    (Map.lookup (mod4Mask .|. controlMask, xK_j) (keys config config))
  assertEqual
    "x actions compose in order"
    [Spawn "a", Kill]
    (runX (spawn "a" <> kill))

  let firefox = WindowInfo {windowAppId = Just "firefox", windowTitle = Just "Mozilla Firefox"}
  assertEqual "app-id manage hook shifts firefox" [DoShift "2"] (runManageHook (manageHook config) firefox)

  let pip = WindowInfo {windowAppId = Just "firefox", windowTitle = Just "Picture-in-Picture"}
  assertEqual
    "composeAll preserves all matching manage actions"
    [DoShift "2", DoFloat]
    (runManageHook (manageHook config) pip)

  let conflictingHook =
        composeAll
          [ appId =? "firefox" --> doShift "2"
          , appId =? "firefox" --> doShift "3"
          , appId =? "firefox" --> doIgnore
          , appId =? "firefox" --> doFocus
          ]
  assertEqual
    "manage hooks preserve matching actions in order"
    [DoShift "2", DoShift "3", DoIgnore, DoFocus]
    (runManageHook conflictingHook firefox)

  let terminalWindow = WindowInfo {windowAppId = Just "org.wezfurlong.wezterm", windowTitle = Just "wezterm"}
  assertEqual "non-matching manage hook returns no actions" [] (runManageHook (manageHook config) terminalWindow)

  putStrLn "ConfigTest: PASS"
