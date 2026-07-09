{-# LANGUAGE ForeignFunctionInterface #-}

module XMonadMiral.FFI where

import Data.IORef (IORef, modifyIORef', newIORef, readIORef)
import Data.Int (Int32)
import Data.Word (Word32, Word64)
import Foreign.C.String (withCStringLen)
import Foreign.C.Types (CChar, CInt(..), CSize(..), CUInt(..))
import Foreign.Marshal.Utils (copyBytes)
import Foreign.Ptr (Ptr)
import Foreign.StablePtr
  ( StablePtr
  , castPtrToStablePtr
  , castStablePtrToPtr
  , deRefStablePtr
  , freeStablePtr
  , newStablePtr
  )
import Foreign.Storable (Storable(..), peekByteOff, pokeByteOff, pokeElemOff)
import XMonadMiral.Config (XConfig, def)
import XMonadMiral.Model

-- C++ owns MirAL objects; Haskell owns only model state behind this StablePtr.
type ModelRef = IORef Model

newModelHandle :: XConfig -> IO (Ptr ())
newModelHandle config = do
  ref <- newIORef (modelFromConfig config)
  stable <- newStablePtr ref
  pure (castStablePtrToPtr stable)

destroyModelHandle :: Ptr () -> IO ()
destroyModelHandle raw =
  freeStablePtr (castPtrToStablePtr raw :: StablePtr ModelRef)

-- Manual mirror of include/xmonad_miral_model.h:xm_placement.
data CPlacement = CPlacement
  { cPlacementWindowId :: !Word64
  , cPlacementX :: !Int32
  , cPlacementY :: !Int32
  , cPlacementWidth :: !Word32
  , cPlacementHeight :: !Word32
  }

instance Storable CPlacement where
  sizeOf _ = 24
  alignment _ = alignment (undefined :: Word64)

  peek ptr =
    CPlacement
      <$> peekByteOff ptr 0
      <*> peekByteOff ptr 8
      <*> peekByteOff ptr 12
      <*> peekByteOff ptr 16
      <*> peekByteOff ptr 20

  poke ptr placement = do
    pokeByteOff ptr 0 (cPlacementWindowId placement)
    pokeByteOff ptr 8 (cPlacementX placement)
    pokeByteOff ptr 12 (cPlacementY placement)
    pokeByteOff ptr 16 (cPlacementWidth placement)
    pokeByteOff ptr 20 (cPlacementHeight placement)

xm_model_create :: IO (Ptr ())
xm_model_create =
  newModelHandle def

xm_model_destroy :: Ptr () -> IO ()
xm_model_destroy =
  destroyModelHandle

xm_model_add_window :: Ptr () -> Word64 -> IO ()
xm_model_add_window raw windowId =
  withModel raw (\ref -> modifyIORef' ref (addWindow windowId))

xm_model_remove_window :: Ptr () -> Word64 -> IO ()
xm_model_remove_window raw windowId =
  withModel raw (\ref -> modifyIORef' ref (removeWindow windowId))

xm_model_focus_window :: Ptr () -> Word64 -> IO ()
xm_model_focus_window raw windowId =
  withModel raw (\ref -> modifyIORef' ref (focusWindow windowId))

xm_model_focus_next_window :: Ptr () -> IO ()
xm_model_focus_next_window raw =
  withModel raw (\ref -> modifyIORef' ref focusNextWindow)

xm_model_focus_prev_window :: Ptr () -> IO ()
xm_model_focus_prev_window raw =
  withModel raw (\ref -> modifyIORef' ref focusPreviousWindow)

xm_model_swap_focused_with_master :: Ptr () -> IO ()
xm_model_swap_focused_with_master raw =
  withModel raw (\ref -> modifyIORef' ref swapFocusedWithMaster)

xm_model_focused_window :: Ptr () -> IO Word64
xm_model_focused_window raw = do
  ref <- modelRef raw
  model <- readIORef ref
  pure (maybe 0 id (modelFocused model))

xm_model_next_layout :: Ptr () -> IO ()
xm_model_next_layout raw =
  withModel raw (\ref -> modifyIORef' ref nextLayout)

xm_model_shrink_master :: Ptr () -> IO ()
xm_model_shrink_master raw =
  withModel raw (\ref -> modifyIORef' ref shrinkMaster)

xm_model_expand_master :: Ptr () -> IO ()
xm_model_expand_master raw =
  withModel raw (\ref -> modifyIORef' ref expandMaster)

xm_model_grow_focused_vertical :: Ptr () -> IO ()
xm_model_grow_focused_vertical raw =
  withModel raw (\ref -> modifyIORef' ref growFocusedVertical)

xm_model_shrink_focused_vertical :: Ptr () -> IO ()
xm_model_shrink_focused_vertical raw =
  withModel raw (\ref -> modifyIORef' ref shrinkFocusedVertical)

xm_model_terminal :: Ptr () -> Ptr CChar -> CSize -> IO CSize
xm_model_terminal raw outTerminal (CSize capacity) = do
  ref <- modelRef raw
  model <- readIORef ref
  withCStringLen (modelTerminal model) $ \(source, terminalLength) -> do
    let required = terminalLength + 1
        capacityInt = fromIntegral capacity
    if capacityInt > 0
      then do
        let copyLength = min terminalLength (capacityInt - 1)
        copyBytes outTerminal source copyLength
        pokeElemOff outTerminal copyLength 0
      else pure ()
    pure (fromIntegral required)

xm_model_layout :: Ptr () -> CInt -> CInt -> CUInt -> CUInt -> Ptr CPlacement -> CSize -> IO CSize
xm_model_layout raw (CInt x) (CInt y) (CUInt width) (CUInt height) outPlacements (CSize capacity) = do
  ref <- modelRef raw
  model <- readIORef ref
  let placements = placementsFor
        (fromIntegral x)
        (fromIntegral y)
        (fromIntegral width)
        (fromIntegral height)
        model
      capacityInt = fromIntegral capacity
      visiblePlacements = take capacityInt placements
  mapM_ (pokePlacement outPlacements) (zip [0..] visiblePlacements)
  -- Report the full count so C++ can retry if its buffer was too small.
  pure (fromIntegral (length placements))

withModel :: Ptr () -> (ModelRef -> IO a) -> IO a
withModel raw action = modelRef raw >>= action

modelRef :: Ptr () -> IO ModelRef
modelRef raw =
  deRefStablePtr (castPtrToStablePtr raw :: StablePtr ModelRef)

pokePlacement :: Ptr CPlacement -> (Int, Placement) -> IO ()
pokePlacement outPlacements (index, Placement windowId (Rect x y width height)) =
  pokeElemOff outPlacements index (CPlacement windowId x y width height)

foreign export ccall xm_model_create :: IO (Ptr ())
foreign export ccall xm_model_destroy :: Ptr () -> IO ()
foreign export ccall xm_model_add_window :: Ptr () -> Word64 -> IO ()
foreign export ccall xm_model_remove_window :: Ptr () -> Word64 -> IO ()
foreign export ccall xm_model_focus_window :: Ptr () -> Word64 -> IO ()
foreign export ccall xm_model_focus_next_window :: Ptr () -> IO ()
foreign export ccall xm_model_focus_prev_window :: Ptr () -> IO ()
foreign export ccall xm_model_swap_focused_with_master :: Ptr () -> IO ()
foreign export ccall xm_model_focused_window :: Ptr () -> IO Word64
foreign export ccall xm_model_next_layout :: Ptr () -> IO ()
foreign export ccall xm_model_shrink_master :: Ptr () -> IO ()
foreign export ccall xm_model_expand_master :: Ptr () -> IO ()
foreign export ccall xm_model_grow_focused_vertical :: Ptr () -> IO ()
foreign export ccall xm_model_shrink_focused_vertical :: Ptr () -> IO ()
foreign export ccall xm_model_terminal :: Ptr () -> Ptr CChar -> CSize -> IO CSize
foreign export ccall xm_model_layout :: Ptr () -> CInt -> CInt -> CUInt -> CUInt -> Ptr CPlacement -> CSize -> IO CSize
