module Main where

import XMonadMiral.Layout
import qualified XMonadMiral.Config as Config
import XMonadMiral.Model

assertEqual :: (Eq a, Show a) => String -> a -> a -> IO ()
assertEqual label expected actual
  | expected == actual = pure ()
  | otherwise = error (label ++ "\nexpected: " ++ show expected ++ "\nactual:   " ++ show actual)

main :: IO ()
main = do
  let one = addWindow 1 emptyModel
  assertEqual "single window is focused" (Just 1) (modelFocused one)
  assertEqual
    "single window uses full output in tall layout"
    [Placement 1 (Rect 0 0 1000 800)]
    (placementsFor 0 0 1000 800 one)

  let two = addWindow 2 one
  assertEqual "new window receives focus" (Just 2) (modelFocused two)
  assertEqual
    "two windows use master plus stack"
    [ Placement 1 (Rect 0 0 500 800)
    , Placement 2 (Rect 500 0 500 800)
    ]
    (placementsFor 0 0 1000 800 two)

  let three = addWindow 3 two
  assertEqual
    "three windows split the stack vertically"
    [ Placement 1 (Rect 0 0 500 801)
    , Placement 2 (Rect 500 0 500 401)
    , Placement 3 (Rect 500 401 500 400)
    ]
    (placementsFor 0 0 1000 801 three)

  let afterRemove = removeWindow 3 three
  assertEqual "removing focused window focuses the last remaining window" (Just 2) (modelFocused afterRemove)
  assertEqual "removed window leaves model order" [1, 2] (modelWindows afterRemove)

  let full = nextLayout three
  assertEqual "nextLayout switches to full layout" Full (modelLayout full)
  assertEqual
    "full layout gives every known window the output rectangle"
    [ Placement 1 (Rect 10 20 300 200)
    , Placement 2 (Rect 10 20 300 200)
    , Placement 3 (Rect 10 20 300 200)
    ]
    (placementsFor 10 20 300 200 full)

  let customLayoutModel = setLayoutHook (Tall 1 (3 / 100) (3 / 5) ||| Full) three
  assertEqual
    "configured tall ratio controls master width"
    [ Placement 1 (Rect 0 0 600 800)
    , Placement 2 (Rect 600 0 400 400)
    , Placement 3 (Rect 600 400 400 400)
    ]
    (placementsFor 0 0 1000 800 customLayoutModel)

  let singleFullModel = setLayoutHook Full three
  assertEqual "single layout hook accepts bare full layout" Full (modelLayout singleFullModel)
  assertEqual
    "single full layout gives every known window the output rectangle"
    [ Placement 1 (Rect 30 40 700 500)
    , Placement 2 (Rect 30 40 700 500)
    , Placement 3 (Rect 30 40 700 500)
    ]
    (placementsFor 30 40 700 500 singleFullModel)

  let four = addWindow 4 three
  let multiMasterModel = setLayoutHook (only (Tall 2 (3 / 100) (1 / 2))) four
  assertEqual
    "tall with two masters stacks master area vertically"
    [ Placement 1 (Rect 0 0 500 400)
    , Placement 2 (Rect 0 400 500 400)
    , Placement 3 (Rect 500 0 500 400)
    , Placement 4 (Rect 500 400 500 400)
    ]
    (placementsFor 0 0 1000 800 multiMasterModel)

  let clampedMasterCountModel = setLayoutHook (only (Tall 0 (3 / 100) (1 / 2))) three
  assertEqual
    "tall clamps non-positive master count to one master window"
    [ Placement 1 (Rect 0 0 500 800)
    , Placement 2 (Rect 500 0 500 400)
    , Placement 3 (Rect 500 400 500 400)
    ]
    (placementsFor 0 0 1000 800 clampedMasterCountModel)

  let clampedLowRatioModel = setLayoutHook (only (Tall 1 (3 / 100) (-1 / 10))) three
  assertEqual
    "tall clamps negative ratio to zero-width master area"
    [ Placement 1 (Rect 0 0 0 800)
    , Placement 2 (Rect 0 0 1000 400)
    , Placement 3 (Rect 0 400 1000 400)
    ]
    (placementsFor 0 0 1000 800 clampedLowRatioModel)

  let clampedHighRatioModel = setLayoutHook (only (Tall 1 (3 / 100) (11 / 10))) three
  assertEqual
    "tall clamps ratio above one to zero-width stack area"
    [ Placement 1 (Rect 0 0 1000 800)
    , Placement 2 (Rect 1000 0 0 400)
    , Placement 3 (Rect 1000 400 0 400)
    ]
    (placementsFor 0 0 1000 800 clampedHighRatioModel)

  let threeLayoutModel =
        setLayoutHook
          (Tall 2 (3 / 100) (1 / 2) ||| Full ||| Tall 1 (3 / 100) (3 / 5))
          four
  assertEqual "three-layout hook starts on first layout" (Tall 2 (3 / 100) (1 / 2)) (modelLayout threeLayoutModel)
  let afterFirstAdvance = nextLayout threeLayoutModel
  assertEqual "three-layout hook advances to full" Full (modelLayout afterFirstAdvance)
  let afterSecondAdvance = nextLayout afterFirstAdvance
  assertEqual "three-layout hook advances to third layout" (Tall 1 (3 / 100) (3 / 5)) (modelLayout afterSecondAdvance)
  let afterThirdAdvance = nextLayout afterSecondAdvance
  assertEqual "three-layout hook wraps to first layout" (Tall 2 (3 / 100) (1 / 2)) (modelLayout afterThirdAdvance)

  let shrunkMaster = shrinkMaster three
  assertEqual
    "shrinkMaster reduces tall master width by layout delta"
    [ Placement 1 (Rect 0 0 470 800)
    , Placement 2 (Rect 470 0 530 400)
    , Placement 3 (Rect 470 400 530 400)
    ]
    (placementsFor 0 0 1000 800 shrunkMaster)

  let expandedMaster = expandMaster three
  assertEqual
    "expandMaster increases tall master width by layout delta"
    [ Placement 1 (Rect 0 0 530 800)
    , Placement 2 (Rect 530 0 470 400)
    , Placement 3 (Rect 530 400 470 400)
    ]
    (placementsFor 0 0 1000 800 expandedMaster)

  let highRatioModel = setLayoutHook (only (Tall 1 (3 / 10) (9 / 10))) three
  assertEqual
    "expandMaster clamps tall ratio to one"
    [ Placement 1 (Rect 0 0 1000 800)
    , Placement 2 (Rect 1000 0 0 400)
    , Placement 3 (Rect 1000 400 0 400)
    ]
    (placementsFor 0 0 1000 800 (expandMaster highRatioModel))

  let focusedStackTop = focusWindow 2 three
  assertEqual
    "growFocusedVertical increases focused stack window height"
    [ Placement 1 (Rect 0 0 500 800)
    , Placement 2 (Rect 500 0 500 405)
    , Placement 3 (Rect 500 405 500 395)
    ]
    (placementsFor 0 0 1000 800 (growFocusedVertical focusedStackTop))

  assertEqual
    "shrinkFocusedVertical decreases focused stack window height"
    [ Placement 1 (Rect 0 0 500 800)
    , Placement 2 (Rect 500 0 500 393)
    , Placement 3 (Rect 500 393 500 407)
    ]
    (placementsFor 0 0 1000 800 (shrinkFocusedVertical focusedStackTop))

  assertEqual
    "vertical resize is no-op without focused group siblings"
    (placementsFor 0 0 1000 800 three)
    (placementsFor 0 0 1000 800 (growFocusedVertical (focusWindow 1 three)))

  assertEqual
    "full layout ignores resize commands"
    (placementsFor 0 0 1000 800 full)
    (placementsFor 0 0 1000 800 (growFocusedVertical (expandMaster full)))

  let configuredModel = addWindow 2 (addWindow 1 (modelFromConfig Config.def { Config.layoutHook = Full ||| Tall 1 (3 / 100) (1 / 2) }))
  assertEqual "modelFromConfig reads initial layout hook" Full (modelLayout configuredModel)
  assertEqual
    "configured full layout gives each window the full output"
    [ Placement 1 (Rect 0 0 700 500)
    , Placement 2 (Rect 0 0 700 500)
    ]
    (placementsFor 0 0 700 500 configuredModel)

  let configuredTerminalModel = modelFromConfig Config.def { Config.terminal = "wezterm" }
  assertEqual "modelFromConfig reads configured terminal" "wezterm" (modelTerminal configuredTerminalModel)

  let focusBase = addWindow 3 (addWindow 2 (addWindow 1 emptyModel))
  assertEqual "focus base order" [1, 2, 3] (modelWindows focusBase)
  assertEqual "focus base starts on newest window" (Just 3) (modelFocused focusBase)

  let focusWrappedNext = focusNextWindow focusBase
  assertEqual "focus next wraps from last to first" (Just 1) (modelFocused focusWrappedNext)

  let focusWrappedPrevious = focusPreviousWindow focusWrappedNext
  assertEqual "focus previous wraps from first to last" (Just 3) (modelFocused focusWrappedPrevious)

  let focusMiddle = focusWindow 2 focusBase
  assertEqual "focus next advances in window order" (Just 3) (modelFocused (focusNextWindow focusMiddle))
  assertEqual "focus previous moves backward in window order" (Just 1) (modelFocused (focusPreviousWindow focusMiddle))

  let swapped = swapFocusedWithMaster focusMiddle
  assertEqual "swap focused with master moves focus to head" [2, 1, 3] (modelWindows swapped)
  assertEqual "swap focused with master preserves focus" (Just 2) (modelFocused swapped)
  assertEqual
    "swapped focused window becomes master placement"
    [ Placement 2 (Rect 0 0 500 800)
    , Placement 1 (Rect 500 0 500 400)
    , Placement 3 (Rect 500 400 500 400)
    ]
    (placementsFor 0 0 1000 800 swapped)

  putStrLn "ModelTest: PASS"
