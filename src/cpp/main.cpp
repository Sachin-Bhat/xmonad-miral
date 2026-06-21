#include "HaskellModel.h"
#include "HaskellRuntime.h"
#include "XMonadMiralPolicy.h"

#include <miral/runner.h>
#include <miral/set_window_management_policy.h>

#include <cstddef>
#include <memory>
#include <vector>

int main(int argc, char** argv)
{
    HaskellRuntime runtime{argc, argv};

    std::vector<char const*> mir_args;
    mir_args.reserve(static_cast<std::size_t>(argc));
    for (int index = 0; index < argc; ++index)
        mir_args.push_back(argv[index]);

    auto model = std::make_shared<HaskellModel>();
    miral::MirRunner runner{argc, mir_args.data()};

    return runner.run_with({
        miral::set_window_management_policy<XMonadMiralPolicy>(model)
    });
}
