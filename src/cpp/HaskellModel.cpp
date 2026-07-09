#include "HaskellModel.h"

#include <algorithm>
#include <stdexcept>

HaskellModel::HaskellModel()
    : HaskellModel{xm_model_create(), HandleOwnership::Owned}
{
}

HaskellModel::HaskellModel(xm_model_handle existing_handle, HandleOwnership ownership)
    : handle{existing_handle},
      ownership{ownership}
{
    if (handle == nullptr)
        throw std::runtime_error{"HaskellModel received a null model handle"};
}

HaskellModel::~HaskellModel()
{
    if (ownership == HandleOwnership::Owned && handle != nullptr)
        xm_model_destroy(handle);
}

void HaskellModel::add_window(std::uint64_t window_id)
{
    xm_model_add_window(handle, window_id);
}

void HaskellModel::remove_window(std::uint64_t window_id)
{
    xm_model_remove_window(handle, window_id);
}

void HaskellModel::focus_window(std::uint64_t window_id)
{
    xm_model_focus_window(handle, window_id);
}

void HaskellModel::focus_next_window()
{
    xm_model_focus_next_window(handle);
}

void HaskellModel::focus_prev_window()
{
    xm_model_focus_prev_window(handle);
}

void HaskellModel::swap_focused_with_master()
{
    xm_model_swap_focused_with_master(handle);
}

auto HaskellModel::focused_window() const -> std::optional<std::uint64_t>
{
    auto const window_id = xm_model_focused_window(handle);
    if (window_id == 0)
        return std::nullopt;

    return window_id;
}

void HaskellModel::next_layout()
{
    xm_model_next_layout(handle);
}

void HaskellModel::shrink_master()
{
    xm_model_shrink_master(handle);
}

void HaskellModel::expand_master()
{
    xm_model_expand_master(handle);
}

void HaskellModel::grow_focused_vertical()
{
    xm_model_grow_focused_vertical(handle);
}

void HaskellModel::shrink_focused_vertical()
{
    xm_model_shrink_focused_vertical(handle);
}

auto HaskellModel::terminal() const -> std::string
{
    auto required = xm_model_terminal(handle, nullptr, 0);
    std::string buffer(required, '\0');

    required = xm_model_terminal(handle, buffer.data(), buffer.size());
    buffer.resize(required);

    if (!buffer.empty() && buffer.back() == '\0')
        buffer.pop_back();

    return buffer;
}

auto HaskellModel::layout(mir::geometry::Rectangle const& output, std::size_t capacity) const -> std::vector<xm_placement>
{
    auto effective_capacity = std::max<std::size_t>(capacity, 1);
    std::vector<xm_placement> placements(effective_capacity);

    // xm_model_layout follows the C pattern: fill what fits, return required.
    auto required = xm_model_layout(
        handle,
        output.top_left.x.as_int(),
        output.top_left.y.as_int(),
        static_cast<std::uint32_t>(output.size.width.as_int()),
        static_cast<std::uint32_t>(output.size.height.as_int()),
        placements.data(),
        placements.size());

    if (required > placements.size())
    {
        placements.resize(required);
        required = xm_model_layout(
            handle,
            output.top_left.x.as_int(),
            output.top_left.y.as_int(),
            static_cast<std::uint32_t>(output.size.width.as_int()),
            static_cast<std::uint32_t>(output.size.height.as_int()),
            placements.data(),
            placements.size());
    }

    placements.resize(required);
    return placements;
}
