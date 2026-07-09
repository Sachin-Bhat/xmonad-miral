{-# LANGUAGE FlexibleInstances #-}

module XMonadMiral.Config
  ( XConfig(..)
  , X
  , XAction(..)
  , KeyMask
  , KeySym
  , WorkspaceId
  , WindowInfo(..)
  , ManageHook
  , ManageAction(..)
  , Query
  , def
  , defaultKeys
  , spawn
  , focusDown
  , focusUp
  , swapMaster
  , shrink
  , expand
  , growVertical
  , shrinkVertical
  , nextLayout
  , kill
  , appId
  , title
  , runX
  , runManageHook
  , composeAll
  , doShift
  , doFloat
  , doIgnore
  , doFocus
  , (=?)
  , (-->)
  , mod1Mask
  , mod4Mask
  , shiftMask
  , controlMask
  , xK_Return
  , xK_space
  , xK_h
  , xK_j
  , xK_k
  , xK_l
  , xK_c
  , (.|.)
  ) where

import Data.Bits ((.|.))
import qualified Data.Map.Strict as Map
import Data.Word (Word32)
import XMonadMiral.Layout

type KeyMask = Word32
type KeySym = Word32
type WorkspaceId = String

data XConfig = XConfig
  { terminal :: String
  , modMask :: KeyMask
  , workspaces :: [WorkspaceId]
  , layoutHook :: LayoutHook
  , manageHook :: ManageHook
  , startupHook :: X ()
  , logHook :: X ()
  , keys :: XConfig -> Map.Map (KeyMask, KeySym) (X ())
  , focusFollowsMouse :: Bool
  }

instance Show XConfig where
  show config =
    "XConfig { terminal = "
      ++ show (terminal config)
      ++ ", modMask = "
      ++ show (modMask config)
      ++ ", workspaces = "
      ++ show (workspaces config)
      ++ ", layoutHook = "
      ++ show (layoutHook config)
      ++ " }"

def :: XConfig
def =
  XConfig
    { terminal = "xterm"
    , modMask = mod1Mask
    , workspaces = map show [1 :: Int .. 9]
    , layoutHook = Tall 1 (3 / 100) (1 / 2) ||| Full
    , manageHook = mempty
    , startupHook = X []
    , logHook = X []
    , keys = defaultKeys
    , focusFollowsMouse = True
    }

newtype X a = X
  { xActions :: [XAction]
  } deriving (Eq, Show)

runX :: X a -> [XAction]
runX = xActions

instance Semigroup (X ()) where
  X left <> X right = X (left ++ right)

instance Monoid (X ()) where
  mempty = X []

data XAction
  = Spawn String
  | FocusDown
  | FocusUp
  | SwapMaster
  | Shrink
  | Expand
  | GrowVertical
  | ShrinkVertical
  | NextLayout
  | Kill
  deriving (Eq, Show)

spawn :: String -> X ()
spawn command = X [Spawn command]

focusDown :: X ()
focusDown = X [FocusDown]

focusUp :: X ()
focusUp = X [FocusUp]

swapMaster :: X ()
swapMaster = X [SwapMaster]

shrink :: X ()
shrink = X [Shrink]

expand :: X ()
expand = X [Expand]

growVertical :: X ()
growVertical = X [GrowVertical]

shrinkVertical :: X ()
shrinkVertical = X [ShrinkVertical]

-- Config action name stays as `nextLayout`; qualify XMonadMiral.Model when both are imported.
nextLayout :: X ()
nextLayout = X [NextLayout]

kill :: X ()
kill = X [Kill]

defaultKeys :: XConfig -> Map.Map (KeyMask, KeySym) (X ())
defaultKeys config =
  Map.fromList
    [ ((modMask config, xK_Return), spawn (terminal config))
    , ((modMask config .|. shiftMask, xK_Return), swapMaster)
    , ((modMask config, xK_j), focusDown)
    , ((modMask config, xK_k), focusUp)
    , ((modMask config, xK_h), shrink)
    , ((modMask config, xK_l), expand)
    , ((modMask config .|. controlMask, xK_k), growVertical)
    , ((modMask config .|. controlMask, xK_j), shrinkVertical)
    , ((modMask config, xK_space), nextLayout)
    , ((modMask config .|. shiftMask, xK_c), kill)
    ]

data WindowInfo = WindowInfo
  { windowAppId :: Maybe String
  , windowTitle :: Maybe String
  } deriving (Eq, Show)

newtype Query a = Query
  { runQuery :: WindowInfo -> a
  }

instance Functor Query where
  fmap f query = Query (f . runQuery query)

newtype ManageHook = ManageHook
  { runManageHook :: WindowInfo -> [ManageAction]
  }

instance Semigroup ManageHook where
  -- Matching hooks accumulate actions in composition order, even when they conflict.
  left <> right =
    ManageHook (\window -> runManageHook left window ++ runManageHook right window)

instance Monoid ManageHook where
  mempty = ManageHook (const [])

data ManageAction
  = DoShift WorkspaceId
  | DoFloat
  | DoIgnore
  | DoFocus
  deriving (Eq, Show)

appId :: Query String
appId = Query (maybe "" id . windowAppId)

title :: Query String
title = Query (maybe "" id . windowTitle)

(=?) :: Eq a => Query a -> a -> Query Bool
query =? expected =
  Query (\window -> runQuery query window == expected)

(-->) :: Query Bool -> ManageHook -> ManageHook
condition --> hook =
  ManageHook
    ( \window ->
        if runQuery condition window
          then runManageHook hook window
          else []
    )

composeAll :: [ManageHook] -> ManageHook
composeAll = mconcat

doShift :: WorkspaceId -> ManageHook
doShift workspace = ManageHook (const [DoShift workspace])

doFloat :: ManageHook
doFloat = ManageHook (const [DoFloat])

doIgnore :: ManageHook
doIgnore = ManageHook (const [DoIgnore])

doFocus :: ManageHook
doFocus = ManageHook (const [DoFocus])

mod1Mask :: KeyMask
mod1Mask = 0x0008

mod4Mask :: KeyMask
mod4Mask = 0x0040

shiftMask :: KeyMask
shiftMask = 0x0001

controlMask :: KeyMask
controlMask = 0x0004

xK_Return :: KeySym
xK_Return = 0xff0d

xK_space :: KeySym
xK_space = 0x0020

xK_h :: KeySym
xK_h = 0x0068

xK_j :: KeySym
xK_j = 0x006a

xK_k :: KeySym
xK_k = 0x006b

xK_l :: KeySym
xK_l = 0x006c

xK_c :: KeySym
xK_c = 0x0063
