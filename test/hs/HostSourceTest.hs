module Main where

import Data.List (isInfixOf)
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  args <- getArgs
  hostPath <-
    case args of
      [path] -> pure path
      _ -> die "usage: host-test HOST_SOURCE"
  source <- readFile hostPath
  assertContains
    "foreign import ccall safe \"xm_host_run\""
    source

assertContains :: String -> String -> IO ()
assertContains expected source
  | expected `isInfixOf` source = pure ()
  | otherwise = die ("missing expected source fragment: " ++ expected)
