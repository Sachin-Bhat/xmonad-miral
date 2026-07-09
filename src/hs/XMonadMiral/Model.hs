module XMonadMiral.Model
  ( WindowId
  , Rect(..)
  , Placement(..)
  , Model
  , emptyModel
  , modelFromConfig
  , modelWindows
  , modelFocused
  , modelTerminal
  , modelLayout
  , setLayoutHook
  , addWindow
  , removeWindow
  , focusWindow
  , focusNextWindow
  , focusPreviousWindow
  , swapFocusedWithMaster
  , shrinkMaster
  , expandMaster
  , growFocusedVertical
  , shrinkFocusedVertical
  , nextLayout
  , placementsFor
  ) where

import Data.Int (Int32)
import Data.List (elemIndex)
import qualified Data.Map.Strict as Map
import Data.Word (Word32, Word64)
import qualified XMonadMiral.Config as Config
import XMonadMiral.Layout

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

data Model = Model
  { modelWindows :: ![WindowId]
  , modelFocused :: !(Maybe WindowId)
  , modelTerminal :: !String
  , modelLayoutHook :: !LayoutHook
  , modelLayoutIndex :: !Int
  , modelLayoutRatios :: !(Map.Map Int Rational)
  , modelVerticalWeights :: !(Map.Map WindowId Rational)
  } deriving (Eq, Show)

emptyModel :: Model
emptyModel = modelFromConfig Config.def

modelFromConfig :: Config.XConfig -> Model
modelFromConfig config = Model
  { modelWindows = []
  , modelFocused = Nothing
  , modelTerminal = Config.terminal config
  , modelLayoutHook = Config.layoutHook config
  , modelLayoutIndex = 0
  , modelLayoutRatios = Map.empty
  , modelVerticalWeights = Map.empty
  }

modelLayout :: Model -> Layout
modelLayout model =
  case activeLayout (modelLayoutIndex model) (modelLayoutHook model) of
    Tall masterCount delta ratio ->
      Tall masterCount delta (Map.findWithDefault ratio (modelLayoutIndex model) (modelLayoutRatios model))
    Full -> Full

setLayoutHook :: ToLayoutHook layout => layout -> Model -> Model
setLayoutHook layout model =
  model { modelLayoutHook = toLayoutHook layout, modelLayoutIndex = 0, modelLayoutRatios = Map.empty }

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
      , modelVerticalWeights = Map.delete windowId (modelVerticalWeights model)
      }

focusWindow :: WindowId -> Model -> Model
focusWindow windowId model
  | windowId `elem` modelWindows model = model { modelFocused = Just windowId }
  | otherwise = model

focusNextWindow :: Model -> Model
focusNextWindow = focusRelative 1

focusPreviousWindow :: Model -> Model
focusPreviousWindow = focusRelative (-1)

swapFocusedWithMaster :: Model -> Model
swapFocusedWithMaster model =
  case modelFocused model of
    Just focused | focused `elem` modelWindows model ->
      model { modelWindows = focused : filter (/= focused) (modelWindows model) }
    _ -> model

shrinkMaster :: Model -> Model
shrinkMaster = adjustMasterRatio (-1)

expandMaster :: Model -> Model
expandMaster = adjustMasterRatio 1

growFocusedVertical :: Model -> Model
growFocusedVertical = adjustFocusedVertical 1

shrinkFocusedVertical :: Model -> Model
shrinkFocusedVertical = adjustFocusedVertical (-1)

nextLayout :: Model -> Model
nextLayout model =
  model
    { modelLayoutIndex =
        nextLayoutIndex (modelLayoutIndex model) (modelLayoutHook model)
    }

placementsFor :: Int32 -> Int32 -> Word32 -> Word32 -> Model -> [Placement]
placementsFor x y width height model =
  case modelLayout model of
    Tall masterCount _ ratio ->
      tallPlacements masterCount ratio x y width height (modelVerticalWeights model) (modelWindows model)
    Full -> fullPlacements x y width height (modelWindows model)

tallPlacements :: Int -> Rational -> Int32 -> Int32 -> Word32 -> Word32 -> Map.Map WindowId Rational -> [WindowId] -> [Placement]
tallPlacements _ _ _ _ _ _ _ [] = []
tallPlacements masterCount ratio x y width height verticalWeights windows =
  let clampedMasterCount = max 1 masterCount
      (masterWindows, stackWindows) = splitAt clampedMasterCount windows
  in case stackWindows of
      [] ->
        zipWith Placement masterWindows (verticalStackFor verticalWeights x y width height masterWindows)
      _ ->
        let masterWidth = rationalWidth ratio width
            stackWidth = width - masterWidth
            stackX = x + fromIntegral masterWidth
            masterRects = verticalStackFor verticalWeights x y masterWidth height masterWindows
            stackRects = verticalStackFor verticalWeights stackX y stackWidth height stackWindows
        in zipWith Placement masterWindows masterRects ++ zipWith Placement stackWindows stackRects

fullPlacements :: Int32 -> Int32 -> Word32 -> Word32 -> [WindowId] -> [Placement]
fullPlacements x y width height =
  map (\windowId -> Placement windowId (Rect x y width height))

rationalWidth :: Rational -> Word32 -> Word32
rationalWidth ratio width =
  let boundedRatio = max 0 (min 1 ratio)
  in floor (fromIntegral width * boundedRatio)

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

verticalStackFor :: Map.Map WindowId Rational -> Int32 -> Int32 -> Word32 -> Word32 -> [WindowId] -> [Rect]
verticalStackFor verticalWeights x y width height windows
  | all hasDefaultWeight windows = verticalStack x y width height (length windows)
  | otherwise = weightedVerticalStack verticalWeights x y width height windows
  where
    hasDefaultWeight windowId =
      Map.findWithDefault defaultVerticalWeight windowId verticalWeights == defaultVerticalWeight

weightedVerticalStack :: Map.Map WindowId Rational -> Int32 -> Int32 -> Word32 -> Word32 -> [WindowId] -> [Rect]
weightedVerticalStack _ _ _ _ _ [] = []
weightedVerticalStack verticalWeights x y width height windows =
  let weights = map (weightFor verticalWeights) windows
      totalWeight = sum weights
      cumulativeWeights = scanl (+) 0 weights
      boundary cumulative =
        floor (fromIntegral height * cumulative / totalWeight) :: Word32
      boundaries = map boundary cumulativeWeights
      mkRect top bottom =
        Rect x (y + fromIntegral top) width (bottom - top)
  in zipWith mkRect boundaries (tail boundaries)

focusRelative :: Int -> Model -> Model
focusRelative step model =
  case modelWindows model of
    [] -> model
    windows ->
      let currentIndex =
            case modelFocused model >>= (`elemIndex` windows) of
              Just index -> index
              Nothing | step < 0 -> 0
              Nothing -> -1
          nextIndex = (currentIndex + step) `mod` length windows
      in model { modelFocused = Just (windows !! nextIndex) }

adjustMasterRatio :: Rational -> Model -> Model
adjustMasterRatio direction model =
  case modelLayout model of
    Tall _ delta ratio ->
      model
        { modelLayoutRatios =
            Map.insert
              (modelLayoutIndex model)
              (clampRatio (ratio + direction * delta))
              (modelLayoutRatios model)
        }
    Full -> model

adjustFocusedVertical :: Rational -> Model -> Model
adjustFocusedVertical direction model =
  case focusedVerticalResize model of
    Just (focused, delta) ->
      let currentWeight = weightFor (modelVerticalWeights model) focused
          nextWeight = max minimumVerticalWeight (currentWeight + direction * delta)
      in model { modelVerticalWeights = Map.insert focused nextWeight (modelVerticalWeights model) }
    Nothing -> model

focusedVerticalResize :: Model -> Maybe (WindowId, Rational)
focusedVerticalResize model =
  case (modelFocused model, modelLayout model) of
    (Just focused, Tall masterCount delta _) ->
      let group = focusedVerticalGroup (max 1 masterCount) focused (modelWindows model)
      in if length group > 1
          then Just (focused, delta)
          else Nothing
    _ -> Nothing

focusedVerticalGroup :: Int -> WindowId -> [WindowId] -> [WindowId]
focusedVerticalGroup masterCount focused windows =
  let (masterWindows, stackWindows) = splitAt masterCount windows
  in if focused `elem` masterWindows
      then masterWindows
      else if focused `elem` stackWindows
        then stackWindows
        else []

weightFor :: Map.Map WindowId Rational -> WindowId -> Rational
weightFor verticalWeights windowId =
  max minimumVerticalWeight (Map.findWithDefault defaultVerticalWeight windowId verticalWeights)

clampRatio :: Rational -> Rational
clampRatio = max 0 . min 1

defaultVerticalWeight :: Rational
defaultVerticalWeight = 1

minimumVerticalWeight :: Rational
minimumVerticalWeight = 1 / 10

lastMaybe :: [a] -> Maybe a
lastMaybe [] = Nothing
lastMaybe values = Just (last values)
