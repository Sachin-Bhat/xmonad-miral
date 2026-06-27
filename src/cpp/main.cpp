#include "HaskellModel.h"
#include "HaskellRuntime.h"
#include "MiralHost.h"

#include <memory>

int main(int argc, char** argv)
{
    HaskellRuntime runtime{argc, argv};
    auto model = std::make_shared<HaskellModel>();
    return run_miral_host(argc, argv, model);
}
