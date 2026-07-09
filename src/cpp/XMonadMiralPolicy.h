#ifndef XMONAD_MIRAL_POLICY_H
#define XMONAD_MIRAL_POLICY_H

#include "HaskellModel.h"

#include <miral/floating_window_manager.h>
#include <miral/window.h>
#include <miral/window_info.h>

#include <cstdint>
#include <map>
#include <memory>

class XMonadMiralPolicy : public miral::FloatingWindowManager
{
public:
    XMonadMiralPolicy(miral::WindowManagerTools const& tools, std::shared_ptr<HaskellModel> const& model);

    void handle_window_ready(miral::WindowInfo& window_info) override;
    void handle_modify_window(miral::WindowInfo& window_info, miral::WindowSpecification const& modifications) override;
    void handle_raise_window(miral::WindowInfo& window_info) override;
    bool handle_keyboard_event(MirKeyboardEvent const* event) override;

    void advise_focus_gained(miral::WindowInfo const& window_info) override;
    void advise_delete_window(miral::WindowInfo const& window_info) override;
    void advise_application_zone_create(miral::Zone const& application_zone) override;
    void advise_application_zone_update(miral::Zone const& updated, miral::Zone const& original) override;
    void advise_application_zone_delete(miral::Zone const& application_zone) override;
    void advise_end() override;

private:
    auto id_for(miral::Window const& window) -> std::uint64_t;
    void forget(miral::Window const& window);
    bool focus_model_window();
    bool close_active_window();
    bool spawn_terminal();
    void request_retile();
    void retile();

    std::shared_ptr<HaskellModel> model;

    // Keep MirAL windows in C++; expose only stable integer IDs to Haskell.
    std::map<miral::Window, std::uint64_t> ids_by_window;
    std::map<std::uint64_t, miral::Window> windows_by_id;
    std::uint64_t next_window_id = 1;
    bool retile_requested = false;
    bool applying_layout = false;
};

#endif
