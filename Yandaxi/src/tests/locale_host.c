/* Offline ABI smoke test. Pass the built yandaxi-locale.asi, never a game executable. */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <vise.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>

static int active, reject_focus, responses;
static vise_event_fn callback[2];
static void *owners[2];
static int same(vise_str_view_t view, const char *text)
{
    return view.len == strlen(text) && memcmp(view.data, text, view.len) == 0;
}
static vise_status_t VISE_CALL subscribe(void *ctx, vise_str_view_t name, vise_event_fn fn, void *owner, vise_handle_t *out)
{
    (void)ctx;
    assert(active < 2 && same(name, active ? "Yandaxi.focus.request.v1" : "Yandaxi.locale.request.v1"));
    if (active && reject_focus) return VISE_ERR_UNAVAILABLE;
    callback[active] = fn;
    owners[active] = owner;
    out->id = ++active;
    return VISE_OK;
}
static vise_status_t VISE_CALL unsubscribe(void *ctx, vise_handle_t handle)
{
    (void)ctx;
    assert(active && (int)handle.id == active);
    --active;
    return VISE_OK;
}
static vise_status_t VISE_CALL emit(void *ctx, vise_str_view_t name, vise_str_view_t payload, uint32_t flags)
{
    (void)ctx;
    assert(flags == VISE_EVENT_EMIT_DEFERRED);
    if (!responses) {
        assert(same(name, "Yandaxi.locale.response.v1"));
        assert(same(payload, "\"ru\"") || same(payload, "\"en\""));
    } else {
        assert(same(name, "Yandaxi.focus.response.v1"));
        /* This command-line harness owns no foreground window. */
        assert(same(payload, "false"));
    }
    ++responses;
    return VISE_OK;
}
int main(int argc, char **argv)
{
    assert(argc == 2);
    HMODULE library = LoadLibraryA(argv[1]);
    assert(library);
    vise_plugin_entry_fn init = (vise_plugin_entry_fn)GetProcAddress(library,"vise_plugin_init");
    vise_plugin_shutdown_fn shutdown = (vise_plugin_shutdown_fn)GetProcAddress(library,"vise_plugin_shutdown");
    assert(init && shutdown);
    vise_plugin_info_v1 info = {0};
    vise_host_api_v1 host = {.size=sizeof(host), .abi_major=1, .abi_minor=VISE_ABI_MINOR,
        .subscribe_event=subscribe, .unsubscribe_event=unsubscribe, .emit_event=emit};
    reject_focus = 1;
    assert(init(&host,&info) == VISE_ERR_UNAVAILABLE && !active);
    reject_focus = 0;
    assert(init(&host,&info) == VISE_OK && active == 2);
    assert(info.abi_major == 1 && info.abi_minor <= host.abi_minor);
    const vise_str_view_t sample = {"42",2};
    for (int i=0; i<2; ++i) callback[i](owners[i],sample,sample);
    shutdown(&host);
    assert(!active && responses == 2);
    FreeLibrary(library);
    printf("PASS VISE ABI 1.%d locale, background rejection and cleanup\n", VISE_ABI_MINOR);
    return 0;
}
