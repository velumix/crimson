/* Non-Windows portable stub for Crimson's native installer bridge. */
#include <stdint.h>
#include <stddef.h>

uint32_t crimson_win_inst_known_dir(uint32_t kind, uint8_t *out_ptr, size_t out_len) {
    (void)kind; (void)out_ptr; (void)out_len;
    return 0u;
}

uint32_t crimson_win_inst_reg_set_str(
    const uint8_t *subkey_ptr, size_t subkey_len,
    const uint8_t *name_ptr, size_t name_len,
    const uint8_t *val_ptr, size_t val_len
) {
    (void)subkey_ptr; (void)subkey_len; (void)name_ptr; (void)name_len; (void)val_ptr; (void)val_len;
    return 0u;
}

uint32_t crimson_win_inst_reg_set_dword(
    const uint8_t *subkey_ptr, size_t subkey_len,
    const uint8_t *name_ptr, size_t name_len,
    uint32_t val
) {
    (void)subkey_ptr; (void)subkey_len; (void)name_ptr; (void)name_len; (void)val;
    return 0u;
}

uint32_t crimson_win_inst_reg_del_tree(const uint8_t *subkey_ptr, size_t subkey_len) {
    (void)subkey_ptr; (void)subkey_len;
    return 0u;
}

void crimson_win_inst_notify_assoc(void) {}

uint32_t crimson_win_inst_add_path(const uint8_t *dir_ptr, size_t dir_len) {
    (void)dir_ptr; (void)dir_len;
    return 0u;
}

uint32_t crimson_win_inst_remove_path(const uint8_t *dir_ptr, size_t dir_len) {
    (void)dir_ptr; (void)dir_len;
    return 0u;
}

uint32_t crimson_win_inst_create_shortcut(
    const uint8_t *lnk_ptr, size_t lnk_len,
    const uint8_t *target_ptr, size_t target_len,
    const uint8_t *args_ptr, size_t args_len,
    const uint8_t *workdir_ptr, size_t workdir_len,
    const uint8_t *icon_ptr, size_t icon_len,
    const uint8_t *desc_ptr, size_t desc_len
) {
    (void)lnk_ptr; (void)lnk_len; (void)target_ptr; (void)target_len;
    (void)args_ptr; (void)args_len; (void)workdir_ptr; (void)workdir_len;
    (void)icon_ptr; (void)icon_len; (void)desc_ptr; (void)desc_len;
    return 0u;
}

uint32_t crimson_win_inst_launch(
    const uint8_t *exe_ptr, size_t exe_len,
    const uint8_t *args_ptr, size_t args_len,
    const uint8_t *workdir_ptr, size_t workdir_len
) {
    (void)exe_ptr; (void)exe_len; (void)args_ptr; (void)args_len; (void)workdir_ptr; (void)workdir_len;
    return 0u;
}
