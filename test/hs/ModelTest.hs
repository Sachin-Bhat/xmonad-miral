module Main where

import XMonadMiral.Layout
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

  let full = toggleLayout three
  assertEqual "toggle switches to full layout" Full (modelLayout full)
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

  putStrLn "ModelTest: PASS"
