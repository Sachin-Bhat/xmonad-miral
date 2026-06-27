module Main where

import Data.List (isInfixOf)
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  args <- getArgs
  (haskellHostPath, cxxHostHeaderPath, cxxHostSourcePath) <-
    case args of
      [haskellPath, headerPath, sourcePath] -> pure (haskellPath, headerPath, sourcePath)
      _ -> die "usage: host-test HASKELL_HOST_SOURCE CXX_HOST_HEADER CXX_HOST_SOURCE"
  haskellHostSource <- readFile haskellHostPath
  assertContains
    "foreign import ccall safe \"xm_host_run\""
    haskellHostSource

  cxxHostHeader <- readFile cxxHostHeaderPath
  assertContains
    "extern \"C\" int xm_host_run(int argc, char** argv, xm_model_handle model_handle) noexcept;"
    cxxHostHeader

  cxxHostSource <- readFile cxxHostSourcePath
  assertContains
    "extern \"C\" int xm_host_run(int argc, char** argv, xm_model_handle model_handle) noexcept"
    cxxHostSource
  assertContains "catch (std::exception const& error)" cxxHostSource
  assertContains "catch (...)" cxxHostSource

assertContains :: String -> String -> IO ()
assertContains expected source
  | expected `isInfixOf` source = pure ()
  | otherwise = die ("missing expected source fragment: " ++ expected)
