#ifndef XMONAD_MIRAL_HASKELL_MODEL_H
#define XMONAD_MIRAL_HASKELL_MODEL_H

#include "xmonad_miral_model.h"

#include <mir/geometry/rectangles.h>

#include <cstddef>
#include <cstdint>
#include <optional>
#include <string>
#include <vector>

class HaskellModel
{
public:
    enum class HandleOwnership
    {
        Owned,
        Borrowed
    };

    HaskellModel();
    explicit HaskellModel(xm_model_handle existing_handle, HandleOwnership ownership);
    ~HaskellModel();

    HaskellModel(HaskellModel const&) = delete;
    auto operator=(HaskellModel const&) -> HaskellModel& = delete;

    void add_window(std::uint64_t window_id);
    void remove_window(std::uint64_t window_id);
    void focus_window(std::uint64_t window_id);
    void focus_next_window();
    void focus_prev_window();
    void swap_focused_with_master();
    auto focused_window() const -> std::optional<std::uint64_t>;
    void next_layout();
    void shrink_master();
    void expand_master();
    void grow_focused_vertical();
    void shrink_focused_vertical();
    auto terminal() const -> std::string;

    auto layout(mir::geometry::Rectangle const& output, std::size_t capacity) const -> std::vector<xm_placement>;

private:
    xm_model_handle handle;
    HandleOwnership ownership;
};

#endif
