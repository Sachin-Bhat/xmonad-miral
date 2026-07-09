#include "XMonadMiralPolicy.h"

#include <miral/toolkit_event.h>
#include <miral/window_manager_tools.h>
#include <miral/window_specification.h>

#include <sys/wait.h>
#include <unistd.h>

#include <cerrno>
#include <string>
#include <xkbcommon/xkbcommon-keysyms.h>

using mir::geometry::Point;
using mir::geometry::Size;
using miral::toolkit::mir_keyboard_event_action;
using miral::toolkit::mir_keyboard_event_keysym;
using miral::toolkit::mir_keyboard_event_modifiers;

namespace
{
MirInputEventModifiers constexpr modifier_mask =
    mir_input_event_modifier_alt |
    mir_input_event_modifier_shift |
    mir_input_event_modifier_ctrl |
    mir_input_event_modifier_meta;

MirInputEventModifiers constexpr primary_modifiers =
    mir_input_event_modifier_alt |
    mir_input_event_modifier_meta;

auto normalized_modifiers(MirKeyboardEvent const* event) -> MirInputEventModifiers
{
    return mir_keyboard_event_modifiers(event) & modifier_mask;
}

bool has_xmonad_modifier(MirInputEventModifiers modifiers)
{
    auto const primary = modifiers & primary_modifiers;
    auto const rest = modifiers & ~primary_modifiers;
    return rest == 0 &&
        (primary == mir_input_event_modifier_alt ||
         primary == mir_input_event_modifier_meta);
}

bool has_xmonad_shift_modifier(MirInputEventModifiers modifiers)
{
    auto const primary = modifiers & primary_modifiers;
    auto const rest = modifiers & ~(primary_modifiers | mir_input_event_modifier_shift);
    return rest == 0 &&
        (modifiers & mir_input_event_modifier_shift) &&
        (primary == mir_input_event_modifier_alt ||
         primary == mir_input_event_modifier_meta);
}

bool has_xmonad_control_modifier(MirInputEventModifiers modifiers)
{
    auto const primary = modifiers & primary_modifiers;
    auto const rest = modifiers & ~(primary_modifiers | mir_input_event_modifier_ctrl);
    return rest == 0 &&
        (modifiers & mir_input_event_modifier_ctrl) &&
        (primary == mir_input_event_modifier_alt ||
         primary == mir_input_event_modifier_meta);
}

bool spawn_shell_command(std::string const& command)
{
    if (command.empty())
        return false;

    auto const child = fork();
    if (child < 0)
        return false;

    if (child == 0)
    {
        auto const grandchild = fork();
        if (grandchild == 0)
        {
            execl("/bin/sh", "sh", "-lc", command.c_str(), nullptr);
            _exit(127);
        }

        _exit(grandchild < 0 ? 127 : 0);
    }

    int status = 0;
    while (waitpid(child, &status, 0) < 0 && errno == EINTR)
    {
    }

    return true;
}
}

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

bool XMonadMiralPolicy::handle_keyboard_event(MirKeyboardEvent const* event)
{
    if (miral::FloatingWindowManager::handle_keyboard_event(event))
        return true;

    if (mir_keyboard_event_action(event) != mir_keyboard_action_down)
        return false;

    auto const modifiers = normalized_modifiers(event);
    auto const keysym = mir_keyboard_event_keysym(event);

    if (has_xmonad_modifier(modifiers))
    {
        switch (keysym)
        {
        case XKB_KEY_j:
        case XKB_KEY_J:
            model->focus_next_window();
            return focus_model_window();

        case XKB_KEY_k:
        case XKB_KEY_K:
            model->focus_prev_window();
            return focus_model_window();

        case XKB_KEY_h:
        case XKB_KEY_H:
            model->shrink_master();
            request_retile();
            return true;

        case XKB_KEY_l:
        case XKB_KEY_L:
            model->expand_master();
            request_retile();
            return true;

        case XKB_KEY_Return:
        case XKB_KEY_KP_Enter:
            return spawn_terminal();

        case XKB_KEY_space:
            model->next_layout();
            request_retile();
            return true;

        default:
            break;
        }
    }

    if (has_xmonad_control_modifier(modifiers))
    {
        switch (keysym)
        {
        case XKB_KEY_j:
        case XKB_KEY_J:
            model->shrink_focused_vertical();
            request_retile();
            return true;

        case XKB_KEY_k:
        case XKB_KEY_K:
            model->grow_focused_vertical();
            request_retile();
            return true;

        default:
            break;
        }
    }

    if (has_xmonad_shift_modifier(modifiers))
    {
        switch (keysym)
        {
        case XKB_KEY_Return:
        case XKB_KEY_KP_Enter:
            model->swap_focused_with_master();
            focus_model_window();
            request_retile();
            return true;

        case XKB_KEY_c:
        case XKB_KEY_C:
            return close_active_window();

        default:
            break;
        }
    }

    return false;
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

bool XMonadMiralPolicy::focus_model_window()
{
    auto const focused = model->focused_window();
    if (!focused)
        return false;

    auto const known_window = windows_by_id.find(*focused);
    if (known_window == windows_by_id.end())
        return false;

    if (!known_window->second)
        return false;

    auto const selected = tools.select_active_window(known_window->second);
    if (selected)
        tools.raise_tree(selected);

    return true;
}

bool XMonadMiralPolicy::close_active_window()
{
    if (auto const active = tools.active_window())
    {
        tools.ask_client_to_close(active);
        return true;
    }

    return false;
}

bool XMonadMiralPolicy::spawn_terminal()
{
    return spawn_shell_command(model->terminal());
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
