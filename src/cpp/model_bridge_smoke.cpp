#include <HsFFI.h>

#include "xmonad_miral_model.h"

#include <array>
#include <cstring>
#include <cstddef>
#include <cstdlib>
#include <iostream>
#include <string>

namespace
{
void expect(bool condition, char const* message)
{
    if (!condition)
    {
        std::cerr << "model_bridge_smoke: " << message << "\n";
        std::exit(1);
    }
}
}

int main(int argc, char** argv)
{
    hs_init(&argc, &argv);

    auto model = xm_model_create();
    expect(model != nullptr, "model handle is null");

    auto terminal_required = xm_model_terminal(model, nullptr, 0);
    std::string terminal(terminal_required, '\0');
    auto terminal_written = xm_model_terminal(model, terminal.data(), terminal.size());
    expect(terminal_written == terminal_required, "terminal ABI size changed between calls");
    expect(std::strcmp(terminal.c_str(), "xterm") == 0, "default terminal is not xterm");

    xm_model_add_window(model, 1);
    xm_model_add_window(model, 2);
    xm_model_add_window(model, 3);
    expect(xm_model_focused_window(model) == 3, "newest window is not focused");

    xm_model_focus_next_window(model);
    expect(xm_model_focused_window(model) == 1, "focus next did not wrap to first window");

    xm_model_focus_prev_window(model);
    expect(xm_model_focused_window(model) == 3, "focus previous did not wrap to last window");

    xm_model_focus_window(model, 2);
    xm_model_swap_focused_with_master(model);
    expect(xm_model_focused_window(model) == 2, "swap did not preserve focused window");

    std::array<xm_placement, 3> placements{};
    auto required = xm_model_layout(model, 0, 0, 1000, 800, placements.data(), placements.size());

    expect(required == 3, "layout did not report three placements");
    expect(placements[0].window_id == 2, "master placement has wrong window id");
    expect(placements[0].x == 0, "master placement has wrong x");
    expect(placements[0].y == 0, "master placement has wrong y");
    expect(placements[0].width == 500, "master placement has wrong width");
    expect(placements[0].height == 800, "master placement has wrong height");
    expect(placements[1].window_id == 1, "first stack placement has wrong window id");
    expect(placements[1].x == 500, "first stack placement has wrong x");
    expect(placements[1].y == 0, "first stack placement has wrong y");
    expect(placements[1].width == 500, "first stack placement has wrong width");
    expect(placements[1].height == 400, "first stack placement has wrong height");
    expect(placements[2].window_id == 3, "second stack placement has wrong window id");
    expect(placements[2].x == 500, "second stack placement has wrong x");
    expect(placements[2].y == 400, "second stack placement has wrong y");
    expect(placements[2].width == 500, "second stack placement has wrong width");
    expect(placements[2].height == 400, "second stack placement has wrong height");

    xm_model_expand_master(model);
    required = xm_model_layout(model, 0, 0, 1000, 800, placements.data(), placements.size());
    expect(required == 3, "expanded layout did not report three placements");
    expect(placements[0].window_id == 2, "expanded master placement has wrong window id");
    expect(placements[0].width == 530, "expanded master placement has wrong width");
    expect(placements[1].x == 530, "expanded first stack placement has wrong x");
    expect(placements[1].width == 470, "expanded first stack placement has wrong width");

    xm_model_focus_window(model, 1);
    xm_model_grow_focused_vertical(model);
    required = xm_model_layout(model, 0, 0, 1000, 800, placements.data(), placements.size());
    expect(required == 3, "vertical resize layout did not report three placements");
    expect(placements[1].window_id == 1, "grown vertical placement has wrong window id");
    expect(placements[1].height == 405, "grown vertical placement has wrong height");
    expect(placements[2].window_id == 3, "shrunk sibling placement has wrong window id");
    expect(placements[2].y == 405, "shrunk sibling placement has wrong y");
    expect(placements[2].height == 395, "shrunk sibling placement has wrong height");

    xm_model_destroy(model);
    hs_exit();

    std::cout << "model_bridge_smoke: PASS\n";
    return 0;
}
