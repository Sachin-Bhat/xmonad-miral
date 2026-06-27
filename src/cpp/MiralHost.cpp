#include "MiralHost.h"
#include "XMonadMiralPolicy.h"

#include <miral/runner.h>
#include <miral/set_window_management_policy.h>

#include <cstddef>
#include <memory>
#include <vector>

int run_miral_host(int argc, char** argv, std::shared_ptr<HaskellModel> const& model)
{
    std::vector<char const*> mir_args;
    mir_args.reserve(static_cast<std::size_t>(argc));
    for (int index = 0; index < argc; ++index)
        mir_args.push_back(argv[index]);

    miral::MirRunner runner{argc, mir_args.data()};

    return runner.run_with({
        miral::set_window_management_policy<XMonadMiralPolicy>(model)
    });
}

extern "C" int xm_host_run(int argc, char** argv, xm_model_handle model_handle)
{
    auto model = std::make_shared<HaskellModel>(
        model_handle,
        HaskellModel::HandleOwnership::Borrowed);

    return run_miral_host(argc, argv, model);
}
