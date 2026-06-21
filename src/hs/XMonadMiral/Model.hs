module XMonadMiral.Model
  ( WindowId
  , Rect(..)
  , Placement(..)
  , Layout(..)
  , Model
  , emptyModel
  , modelWindows
  , modelFocused
  , modelLayout
  , addWindow
  , removeWindow
  , focusWindow
  , toggleLayout
  , placementsFor
  ) where

import Data.Int (Int32)
import Data.Word (Word32, Word64)

type WindowId = Word64

data Rect = Rect
  { rectX :: !Int32
  , rectY :: !Int32
  , rectWidth :: !Word32
  , rectHeight :: !Word32
  } deriving (Eq, Show)

data Placement = Placement
  { placementWindowId :: !WindowId
  , placementRect :: !Rect
  } deriving (Eq, Show)

data Layout = Tall | Full
  deriving (Eq, Show)

data Model = Model
  { modelWindows :: ![WindowId]
  , modelFocused :: !(Maybe WindowId)
  , modelLayout :: !Layout
  } deriving (Eq, Show)

emptyModel :: Model
emptyModel = Model
  { modelWindows = []
  , modelFocused = Nothing
  , modelLayout = Tall
  }

addWindow :: WindowId -> Model -> Model
addWindow windowId model
  | windowId `elem` modelWindows model = focusWindow windowId model
  | otherwise = model
      { modelWindows = modelWindows model ++ [windowId]
      , modelFocused = Just windowId
      }

removeWindow :: WindowId -> Model -> Model
removeWindow windowId model =
  let remaining = filter (/= windowId) (modelWindows model)
      nextFocus =
        case modelFocused model of
          Just focused | focused /= windowId && focused `elem` remaining -> Just focused
          _ -> lastMaybe remaining
  in model
      { modelWindows = remaining
      , modelFocused = nextFocus
      }

focusWindow :: WindowId -> Model -> Model
focusWindow windowId model
  | windowId `elem` modelWindows model = model { modelFocused = Just windowId }
  | otherwise = model

toggleLayout :: Model -> Model
toggleLayout model =
  model
    { modelLayout =
        case modelLayout model of
          Tall -> Full
          Full -> Tall
    }

placementsFor :: Int32 -> Int32 -> Word32 -> Word32 -> Model -> [Placement]
placementsFor x y width height model =
  case modelLayout model of
    Tall -> tallPlacements x y width height (modelWindows model)
    Full -> fullPlacements x y width height (modelWindows model)

tallPlacements :: Int32 -> Int32 -> Word32 -> Word32 -> [WindowId] -> [Placement]
tallPlacements _ _ _ _ [] = []
tallPlacements x y width height [windowId] =
  [Placement windowId (Rect x y width height)]
tallPlacements x y width height (masterWindow:stackWindows) =
  let masterWidth = (width * 3) `div` 5
      stackWidth = width - masterWidth
      masterRect = Rect x y masterWidth height
      stackX = x + fromIntegral masterWidth
      stackRects = verticalStack stackX y stackWidth height (length stackWindows)
  in Placement masterWindow masterRect : zipWith Placement stackWindows stackRects

fullPlacements :: Int32 -> Int32 -> Word32 -> Word32 -> [WindowId] -> [Placement]
fullPlacements x y width height =
  map (\windowId -> Placement windowId (Rect x y width height))

verticalStack :: Int32 -> Int32 -> Word32 -> Word32 -> Int -> [Rect]
verticalStack _ _ _ _ count | count <= 0 = []
verticalStack x y width height count =
  let countWord = fromIntegral count :: Word32
      baseHeight = height `div` countWord
      extraRows = height `mod` countWord
      heightAt index =
        baseHeight + if fromIntegral index < extraRows then 1 else 0
      mkRect index offsetY =
        let thisHeight = heightAt index
        in (Rect x (y + fromIntegral offsetY) width thisHeight, offsetY + thisHeight)
      go index offsetY
        | index >= count = []
        | otherwise =
            let (rect, nextOffsetY) = mkRect index offsetY
            in rect : go (index + 1) nextOffsetY
  in go 0 0

lastMaybe :: [a] -> Maybe a
lastMaybe [] = Nothing
lastMaybe values = Just (last values)
