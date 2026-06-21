#include "XMonadMiralPolicy.h"

#include <miral/window_manager_tools.h>
#include <miral/window_specification.h>

using mir::geometry::Point;
using mir::geometry::Size;

XMonadMiralPolicy::XMonadMiralPolicy(
    miral::WindowManagerTools const& tools,
    std::shared_ptr<HaskellModel> const& model)
    : miral::FloatingWindowManager{tools},
      model{model}
{
}

void XMonadMiralPolicy::handle_window_ready(miral::WindowInfo& window_info)
{
    miral::FloatingWindowManager::handle_window_ready(window_info);

    if (!window_info.can_be_active())
        return;

    auto const window = window_info.window();
    auto const window_id = id_for(window);

    model->add_window(window_id);
    model->focus_window(window_id);
    request_retile();
}

void XMonadMiralPolicy::handle_modify_window(
    miral::WindowInfo& window_info,
    miral::WindowSpecification const& modifications)
{
    miral::FloatingWindowManager::handle_modify_window(window_info, modifications);

    // Ignore the modify callbacks caused by our own tools.modify_window calls.
    if (!applying_layout)
        request_retile();
}

void XMonadMiralPolicy::handle_raise_window(miral::WindowInfo& window_info)
{
    miral::FloatingWindowManager::handle_raise_window(window_info);

    auto const known_window = ids_by_window.find(window_info.window());
    if (known_window != ids_by_window.end())
        model->focus_window(known_window->second);
}

void XMonadMiralPolicy::advise_focus_gained(miral::WindowInfo const& window_info)
{
    miral::FloatingWindowManager::advise_focus_gained(window_info);

    auto const known_window = ids_by_window.find(window_info.window());
    if (known_window != ids_by_window.end())
        model->focus_window(known_window->second);
}

void XMonadMiralPolicy::advise_delete_window(miral::WindowInfo const& window_info)
{
    forget(window_info.window());
    request_retile();
}

void XMonadMiralPolicy::advise_application_zone_create(miral::Zone const&)
{
    request_retile();
}

void XMonadMiralPolicy::advise_application_zone_update(miral::Zone const&, miral::Zone const&)
{
    request_retile();
}

void XMonadMiralPolicy::advise_application_zone_delete(miral::Zone const&)
{
    request_retile();
}

void XMonadMiralPolicy::advise_end()
{
    miral::WindowManagementPolicy::advise_end();

    // Apply one layout pass after MirAL finishes a batch of related callbacks.
    if (!retile_requested)
        return;

    retile_requested = false;
    retile();
}

auto XMonadMiralPolicy::id_for(miral::Window const& window) -> std::uint64_t
{
    auto const known_window = ids_by_window.find(window);
    if (known_window != ids_by_window.end())
        return known_window->second;

    auto const window_id = next_window_id++;
    ids_by_window.emplace(window, window_id);
    windows_by_id.emplace(window_id, window);
    return window_id;
}

void XMonadMiralPolicy::forget(miral::Window const& window)
{
    auto const known_window = ids_by_window.find(window);
    if (known_window == ids_by_window.end())
        return;

    auto const window_id = known_window->second;
    model->remove_window(window_id);
    windows_by_id.erase(window_id);
    ids_by_window.erase(known_window);
}

void XMonadMiralPolicy::request_retile()
{
    retile_requested = true;
}

void XMonadMiralPolicy::retile()
{
    if (windows_by_id.empty())
        return;

    auto const output = tools.active_output();
    auto const placements = model->layout(output, windows_by_id.size());

    applying_layout = true;

    for (auto const& placement : placements)
    {
        auto const known_window = windows_by_id.find(placement.window_id);
        if (known_window == windows_by_id.end())
            continue;

        auto const& window = known_window->second;
        if (!window)
            continue;

        miral::WindowSpecification modifications;
        modifications.state() = mir_window_state_restored;
        modifications.top_left() = Point{placement.x, placement.y};
        modifications.size() = Size{
            static_cast<int>(placement.width),
            static_cast<int>(placement.height)};

        tools.modify_window(window, modifications);
    }

    applying_layout = false;

    if (auto const active = tools.active_window())
        tools.raise_tree(active);
}
