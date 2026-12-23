#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <vise.h>
#include <string.h>
#include <wchar.h>

#define VIEW(text) {text, sizeof(text) - 1}
/* VISE 0.7.1 through 0.9.0 share the same host table. This plugin uses
 * the event bus only, no later draw or pause-menu extensions. */
#define YANDAXI_ABI_MINOR 8

static const vise_str_view_t request = VIEW("Yandaxi.locale.request.v1");
static const vise_str_view_t response = VIEW("Yandaxi.locale.response.v1");
static const vise_str_view_t russian = VIEW("\"ru\"");
static const vise_str_view_t english = VIEW("\"en\"");
static vise_handle_t subscription;
static vise_handle_t focus_subscription;
static const vise_str_view_t focus_request = VIEW("Yandaxi.focus.request.v1");
static const vise_str_view_t focus_response = VIEW("Yandaxi.focus.response.v1");

/* Keyboard polling already honours focus. The controller and wheel may
 * keep sending buttons while another application is in the foreground. */
static void VISE_CALL report_focus(void *user, vise_str_view_t name, vise_str_view_t payload)
{
    const vise_host_api_v1 *host = user;
    const vise_str_view_t inactive = VIEW("false");
    DWORD pid = 0;
    HWND foreground = GetForegroundWindow();
    (void)name;
    if (foreground) GetWindowThreadProcessId(foreground, &pid);
    (void)host->emit_event(host->ctx, focus_response,
        pid == GetCurrentProcessId() ? payload : inactive, VISE_EVENT_EMIT_DEFERRED);
}

static vise_str_view_t selected_locale(void)
{
    /* Resolve from vodka.exe, independent of the working directory. */
    static const wchar_t suffix[] = L"plugins\\yandaxi-locale.ini";
    wchar_t path[MAX_PATH], value[8];
    DWORD length = GetModuleFileNameW(NULL, path, MAX_PATH);
    wchar_t *slash = length && length < MAX_PATH ? wcsrchr(path, L'\\') : NULL;
    if (slash && (size_t)(slash + 1 - path) + ARRAYSIZE(suffix) <= ARRAYSIZE(path)) {
        memcpy(slash + 1, suffix, sizeof(suffix));
        GetPrivateProfileStringW(L"Yandaxi", L"Language", L"", value, ARRAYSIZE(value), path);
        if (wcscmp(value, L"ru") == 0) return russian;
        if (wcscmp(value, L"en") == 0) return english;
    }
    return PRIMARYLANGID(GetUserDefaultUILanguage()) == LANG_RUSSIAN ? russian : english;
}

static void VISE_CALL report_locale(void *user, vise_str_view_t name, vise_str_view_t payload)
{
    const vise_host_api_v1 *host = user;
    const vise_str_view_t locale = selected_locale();

    (void)name;
    (void)payload;
    (void)host->emit_event(host->ctx, response, locale, VISE_EVENT_EMIT_DEFERRED);
}

VISE_PLUGIN_ENTRY(const vise_host_api_v1 *host, vise_plugin_info_v1 *info)
{
    if (!info)
        return VISE_ERR_INVALID_ARG;
    if (!host || host->size < sizeof(vise_host_api_v1) ||
        host->abi_major != VISE_ABI_MAJOR || host->abi_minor < YANDAXI_ABI_MINOR ||
        !host->subscribe_event || !host->unsubscribe_event || !host->emit_event)
        return VISE_ERR_ABI_MISMATCH;

    const vise_plugin_info_v1 descriptor = {
        sizeof(descriptor), VISE_ABI_MAJOR, YANDAXI_ABI_MINOR,
        VIEW("Yandaxi Locale"), VIEW("1.3.0"), VIEW("Yandaxi")
    };
    *info = descriptor;
    vise_status_t status = host->subscribe_event(host->ctx, request, report_locale, (void *)host, &subscription);
    if (status != VISE_OK) return status;
    status = host->subscribe_event(host->ctx, focus_request, report_focus, (void *)host, &focus_subscription);
    if (status != VISE_OK) (void)host->unsubscribe_event(host->ctx, subscription);
    return status;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1 *host)
{
    (void)host->unsubscribe_event(host->ctx, focus_subscription);
    (void)host->unsubscribe_event(host->ctx, subscription);
}
