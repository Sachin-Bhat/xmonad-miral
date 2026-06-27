#include <HsFFI.h>

#include "xmonad_miral_model.h"

#include <array>
#include <cassert>
#include <cstddef>
#include <iostream>

int main(int argc, char** argv)
{
    hs_init(&argc, &argv);

    auto model = xm_model_create();
    assert(model != nullptr);

    xm_model_add_window(model, 1);
    xm_model_add_window(model, 2);

    std::array<xm_placement, 2> placements{};
    auto required = xm_model_layout(model, 0, 0, 1000, 800, placements.data(), placements.size());

    assert(required == 2);
    assert(placements[0].window_id == 1);
    assert(placements[0].x == 0);
    assert(placements[0].y == 0);
    assert(placements[0].width == 500);
    assert(placements[0].height == 800);
    assert(placements[1].window_id == 2);
    assert(placements[1].x == 500);
    assert(placements[1].y == 0);
    assert(placements[1].width == 500);
    assert(placements[1].height == 800);

    xm_model_destroy(model);
    hs_exit();

    std::cout << "model_bridge_smoke: PASS\n";
    return 0;
}
