// Legacy FR framework host fallback inside DmShell: used only when a game framework carries loader=FR (no embedded dm_glue_version).
#pragma once

const char *dm_fr_start_game(const char *const *argv, int argc, const void *game_image);
void dm_fr_present_game(void *window);
void dm_fr_focus_event(int ev);
