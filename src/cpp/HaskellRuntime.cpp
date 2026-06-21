#include "HaskellRuntime.h"

#include <HsFFI.h>

HaskellRuntime::HaskellRuntime(int& argc, char**& argv)
{
    // Must run before any foreign-exported Haskell function is called.
    hs_init(&argc, &argv);
}

HaskellRuntime::~HaskellRuntime()
{
    hs_exit();
}
