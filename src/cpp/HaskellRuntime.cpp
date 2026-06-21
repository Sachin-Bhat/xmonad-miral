#include "HaskellRuntime.h"

#include <HsFFI.h>

HaskellRuntime::HaskellRuntime(int& argc, char**& argv)
{
    hs_init(&argc, &argv);
}

HaskellRuntime::~HaskellRuntime()
{
    hs_exit();
}
