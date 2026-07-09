#ifndef XMONAD_MIRAL_MODEL_H
#define XMONAD_MIRAL_MODEL_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Opaque StablePtr-backed Haskell model handle. */
typedef void* xm_model_handle;

typedef struct xm_placement
{
    uint64_t window_id;
    int32_t x;
    int32_t y;
    uint32_t width;
    uint32_t height;
} xm_placement;

xm_model_handle xm_model_create(void);
void xm_model_destroy(xm_model_handle model);
void xm_model_add_window(xm_model_handle model, uint64_t window_id);
void xm_model_remove_window(xm_model_handle model, uint64_t window_id);
void xm_model_focus_window(xm_model_handle model, uint64_t window_id);
void xm_model_focus_next_window(xm_model_handle model);
void xm_model_focus_prev_window(xm_model_handle model);
void xm_model_swap_focused_with_master(xm_model_handle model);
uint64_t xm_model_focused_window(xm_model_handle model);
void xm_model_next_layout(xm_model_handle model);
void xm_model_shrink_master(xm_model_handle model);
void xm_model_expand_master(xm_model_handle model);
void xm_model_grow_focused_vertical(xm_model_handle model);
void xm_model_shrink_focused_vertical(xm_model_handle model);

/* Returns bytes required including NUL; writes a NUL-terminated terminal command if capacity allows. */
size_t xm_model_terminal(xm_model_handle model, char* out_terminal, size_t capacity);

/* Returns the total placements required; writes only as many as capacity. */
size_t xm_model_layout(
    xm_model_handle model,
    int32_t x,
    int32_t y,
    uint32_t width,
    uint32_t height,
    xm_placement* out_placements,
    size_t capacity);

#ifdef __cplusplus
}
#endif

#endif
