#include <miral/floating_window_manager.h>
#include <miral/runner.h>
#include <miral/set_window_management_policy.h>

int main(int argc, char const* argv[])
{
    miral::MirRunner runner{argc, argv};

    return runner.run_with({
        miral::set_window_management_policy<miral::FloatingWindowManager>()
    });
}
