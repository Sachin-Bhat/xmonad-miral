module XMonadMiral.Layout
  ( Layout(..)
  , LayoutHook
  , ToLayoutHook(..)
  , only
  , layoutChoices
  , activeLayout
  , nextLayoutIndex
  , defaultLayoutHook
  , (|||)
  ) where

data Layout
  = Tall !Int !Rational !Rational
      -- The second field mirrors xmonad's delta and is reserved for resize support;
      -- placement currently uses the master count and ratio.
  | Full
  deriving (Eq, Show)

newtype LayoutHook = LayoutHook
  { layoutChoices :: [Layout]
  } deriving (Eq, Show)

class ToLayoutHook a where
  toLayoutHook :: a -> LayoutHook

instance ToLayoutHook Layout where
  toLayoutHook layout = LayoutHook [layout]

instance ToLayoutHook LayoutHook where
  toLayoutHook = id

only :: Layout -> LayoutHook
only = toLayoutHook

infixr 5 |||

(|||) :: (ToLayoutHook left, ToLayoutHook right) => left -> right -> LayoutHook
left ||| right =
  LayoutHook (layoutChoices (toLayoutHook left) ++ layoutChoices (toLayoutHook right))

activeLayout :: Int -> LayoutHook -> Layout
activeLayout index (LayoutHook []) =
  activeLayout index defaultLayoutHook
activeLayout index (LayoutHook layouts) =
  layouts !! (index `mod` length layouts)

nextLayoutIndex :: Int -> LayoutHook -> Int
nextLayoutIndex index (LayoutHook []) =
  nextLayoutIndex index defaultLayoutHook
nextLayoutIndex index (LayoutHook layouts) =
  (index + 1) `mod` length layouts

defaultLayoutHook :: LayoutHook
defaultLayoutHook = Tall 1 (3 / 100) (1 / 2) ||| Full
