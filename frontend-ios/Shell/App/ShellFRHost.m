// Legacy FR framework host fallback inside DmShell: hosts dm/host and front_ios.m for older frameworks that carry only _dmgame_image_marker.
#import <UIKit/UIKit.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include "front.h"
#include "ShellFRHost.h"

int dm_main(int argc, char **argv);
UIViewController *front_ios_root(void);
void front_ios_focus_event(int ev);

static char **g_fr_argv;
static int g_fr_argc;
static int g_fr_boot_ok;
static _Atomic int g_fr_boot_once;

const char *dm_fr_start_game(const char *const *argv, int argc, const void *game_image) {
    if (argc < 2 || !game_image) return "The game's start arguments are incomplete.";
    setenv("DM_MSL_ALLOW_COMPAT", "1", 1);
    if (!getenv("DM_PSO_PREPARE")) setenv("DM_PSO_PREPARE", "0", 1);
    front_hud_env();
    dm_set_game_image_header(game_image);
    for (int i = 0; i < g_fr_argc; i++) free(g_fr_argv[i]);
    free(g_fr_argv);
    g_fr_argc = argc;
    g_fr_argv = calloc((size_t)argc + 1, sizeof(char *));
    for (int i = 0; i < argc; i++) g_fr_argv[i] = strdup(argv[i]);
    atomic_store(&g_fr_boot_once, 0);
    g_fr_boot_ok = 1;
    dm_host_preload_start(g_fr_argc, g_fr_argv);
    return NULL;
}

void dm_fr_present_game(void *win) {
    UIWindow *window = (__bridge UIWindow *)win;
    if (!window) { fprintf(stderr, "[RED] shell: no window for the FR game view\n"); return; }
    UIViewController *game = front_ios_root();
    window.rootViewController = game;
    [game setNeedsUpdateOfSupportedInterfaceOrientations];
    [window.windowScene requestGeometryUpdateWithPreferences:[[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:UIInterfaceOrientationMaskLandscape]
                                                errorHandler:^(NSError *e) { fprintf(stderr, "shell: landscape request: %s\n", e.localizedDescription.UTF8String); }];
}

void dm_fr_focus_event(int ev) {
    front_ios_focus_event(ev);
}

static void *fr_boot_thread(void *p) {
    (void)p;
    void crash_thread_init(void); crash_thread_init();
    void dm_host_set_shell_quit(void (*fn)(const char *));
    void dm_shell_quit_from_guest(const char *why);
    dm_host_set_shell_quit(dm_shell_quit_from_guest);
    int rc = dm_main(g_fr_argc, g_fr_argv);
    fprintf(stderr, "boot(FR): dm_main returned %d\n", rc);
    dm_shell_quit_from_guest("dm_main returned");
    return NULL;
}

void front_ios_boot(void) {
    if (!g_fr_boot_ok || atomic_exchange(&g_fr_boot_once, 1)) return;
    void front_ios_audio_session(void); front_ios_audio_session();
    pthread_attr_t a; pthread_attr_init(&a); pthread_attr_setstacksize(&a, 64u << 20);
    pthread_t t; pthread_create(&t, &a, fr_boot_thread, NULL); pthread_detach(t);
}

int front_ios_boot_ok(void) { return g_fr_boot_ok; }
const char *front_ios_boot_message(void) { return NULL; }
const char *front_ios_device_check(void) { return NULL; }

int dm_locate_game_data(void) {
    const char *r = getenv("DM_ROMFS"); struct stat st;
    if (r && !stat(r, &st)) return 1;
    fprintf(stderr, "[RED] shell(FR): the game data at %s is gone\n", r ?: "(not set)");
    return 0;
}

bool dm_show_launcher(void *view_controller, void (*done)(void)) {
    (void)view_controller; (void)done;
    return false;
}

bool front_ios_hud_enabled_from_saved_choice(void) {
    return false;
}

