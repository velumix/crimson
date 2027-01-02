/* Non-Windows portable fallback stub for Crimson's native chrome, tray & embedded RGBA logo. */
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include "crimson_logo_data.h"

uint32_t crimson_win_init(float caption_h_pt, float left_w_pt, float right_w_pt, uint32_t is_shell) {
    (void)caption_h_pt; (void)left_w_pt; (void)right_w_pt; (void)is_shell;
    return 0u;
}

void crimson_win_set_drag_bounds(float caption_h_pt, float left_w_pt, float right_w_pt) {
    (void)caption_h_pt; (void)left_w_pt; (void)right_w_pt;
}

void crimson_win_minimize(void) {}
void crimson_win_toggle_maximize(void) {}
uint32_t crimson_win_is_maximized(void) { return 0u; }
void crimson_win_hide_to_tray(void) {}
void crimson_win_close(void) {}
void crimson_win_cleanup_tray(void) {}
uint32_t crimson_win_poll_tray_cmd(void) { return 0u; }
uint32_t crimson_win_poll_gesture(void) { return 0u; }
uint32_t crimson_win_attach_console(uint32_t allow_conpty_alloc) { (void)allow_conpty_alloc; return 1u; }
uint32_t crimson_win_has_redirected_stdin(void) { return 0u; }

uint32_t crimson_win_logo_dim(void) {
    return (uint32_t)CRIMSON_LOGO_DIM;
}

uint32_t crimson_win_copy_logo_rgba(uint8_t *out_ptr, size_t out_len, uint32_t is_shell) {
    size_t need = (size_t)CRIMSON_LOGO_DIM * (size_t)CRIMSON_LOGO_DIM * 4u;
    if (!out_ptr || out_len < need) return 0u;
    const unsigned char *src = is_shell ? CRSH_LOGO_RGBA : CRIMSON_LOGO_RGBA;
    memcpy(out_ptr, src, need);
    return (uint32_t)need;
}
