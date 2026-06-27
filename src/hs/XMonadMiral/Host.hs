{-# LANGUAGE ForeignFunctionInterface #-}

module XMonadMiral.Host
  ( xmonadMiral
  ) where

import Control.Exception (bracket)
import Foreign.C.String (CString, withCString)
import Foreign.C.Types (CInt(..))
import Foreign.Marshal.Array (withArray)
import Foreign.Ptr (Ptr)
import System.Environment (getArgs, getProgName)
import XMonadMiral.Config (XConfig)
import XMonadMiral.FFI (destroyModelHandle, newModelHandle)

xmonadMiral :: XConfig -> IO ()
xmonadMiral config =
  bracket (newModelHandle config) destroyModelHandle $ \modelHandle -> do
    withProgramArgv $ \argc argv -> do
      exitCode <- c_xm_host_run argc argv modelHandle
      if exitCode == 0
        then pure ()
        else fail ("xmonad-miral exited with status " ++ show exitCode)

withProgramArgv :: (CInt -> Ptr CString -> IO a) -> IO a
withProgramArgv action = do
  program <- getProgName
  args <- getArgs
  withManyCString (program : args) $ \cArgs ->
    withArray cArgs $ \argv ->
      action (fromIntegral (length cArgs)) argv

withManyCString :: [String] -> ([CString] -> IO a) -> IO a
withManyCString [] action =
  action []
withManyCString (value:values) action =
  withCString value $ \cValue ->
    withManyCString values $ \cValues ->
      action (cValue : cValues)

foreign import ccall unsafe "xm_host_run"
  c_xm_host_run :: CInt -> Ptr CString -> Ptr () -> IO CInt
