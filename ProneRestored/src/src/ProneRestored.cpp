// Prone Restored for GTA VI. VISE plugin, game build 1.0.2.1, Jason and Lucia.
// Copyright (C) 2026 ItsReaperGirl
// https://github.com/ItsReaperGirl/ProneRestored-VI
//
// This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public
// License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any
// later version. It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the
// implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License
// (LICENSE) for more details.
//
// What it does: holding crouch goes prone, it replaces the rest function; while
// prone, pressing crouch makes you get up and crouch, pressing jump gets you up standing. Getting down and up uses the engine's own prone transition clips and works even when walking/running/sprinting. Aiming in prone is the
// engine's own aim: three refusals in its weapon code are patched out, and its aim tree (which has no prone branch) is
// answered with aim definitions built from the engine's own prone poses and sweeps. Reloads keep the side they start
// on; a shot without aim aims first. An optional key switches the handgun's prone aim style.
//
// Settings: ProneRestored.ini next to the plugin (generated with defaults on first launch or when missing).
// Log: ProneRestored.log next to the plugin, new each start.
// How each piece was found, and what was tried and dropped: docs/RESEARCH.md.
#include <vise.hpp>

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

#include <share.h>

#include <algorithm>
#include <cstdarg>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <string>
#include <utility>
#include <initializer_list>

namespace {

// ---- natives (build 1.0.2.1; argument layout as the handlers read them) ----
constexpr uint64_t kPlayerPedId = 0x6471F11FF69D8A77ull;
constexpr uint64_t kForcePedMotionState = 0xB0A8F2350D769A2Full; // ped(2), hash, reset, update state, pre camera
constexpr uint64_t kRequestAnimDict = 0xCDE06B4B579D5D52ull;     // u32 dict hash
constexpr uint64_t kHasAnimDictLoaded = 0xFF64BF35D8009017ull;   // u32 dict hash -> bool
constexpr uint64_t kPlayScriptedAnim = 0xB818030E885E113Aull;    // ped(2), const ScriptedAnimParams*
constexpr uint64_t kAnimCurrentTime = 0x61D7758C9D8ADFC7ull;     // ped(2), dict, clip -> f32 phase
constexpr uint64_t kIsPlayingAnim = 0x593B6EB7211B62A3ull;       // ped(2), dict, clip, flags (bit 0 set) -> bool
constexpr uint64_t kStopAnimTask = 0x2BF15FF56800C95Eull;        // ped(2), dict, clip, f32 blend out
constexpr uint64_t kStopAnimPlayback = 0x2DC73A2E11F7366Dull;    // ped(2), unused cell, bool secondary
constexpr uint64_t kIsControlPressed = 0x6A8DA5B50C5DE432ull;    // i32 pad, u32 control joaat -> bool
constexpr uint64_t kIsControlJustPressed = 0xE224B6D0A7FBE8EFull; // i32 pad, u32 control joaat -> bool
constexpr uint64_t kDisableControl = 0xF863094301664992ull;      // i32 pad, u32 control joaat, bool
constexpr uint64_t kEntitySpeed = 0x5ACC207E04945AEFull;         // ent(2) -> f32 m/s
constexpr uint64_t kInVehicle = 0xE2DA35F466854298ull;           // ped(2), bool -> bool
constexpr uint64_t kIsSwimming = 0xED6A4B3D621CD89Cull;          // ped(2) -> bool
constexpr uint64_t kIsFalling = 0x0E3B205C046D5EFDull;           // ped(2) -> bool
constexpr uint64_t kIsRagdoll = 0xA7E3A4AAB81B1688ull;           // ped(2) -> bool
constexpr uint32_t kInputDuck = 0xDB096B85;                     // joaat("INPUT_DUCK"); scripts pass Hash("input_...")
constexpr uint32_t kInputJump = 0xD9D0E1C0;                     // joaat("INPUT_JUMP")

// ---- motion states ----
constexpr uint32_t kIdle = 0x9072A713; // joaat("motionstate_idle")
constexpr uint32_t kWalk = 0xD827C3DB; // joaat("motionstate_walk")
constexpr uint32_t kRun = 0xFFF7E7A4;  // joaat("motionstate_run")
constexpr uint32_t kProneIdle = 0x67F65CA9;
constexpr uint32_t kCrouchIdle = 0x43FB099E;
constexpr uint32_t kCrouchWalk = 0x08C31A98;
constexpr uint32_t kCrouchRun = 0x3593CF09;
constexpr uint32_t kProneWalk = 0x86C9EB50;
constexpr uint32_t kProneRun = 0xAE5197DB;

// The parameter block PLAY_ENTITY_SCRIPTED_ANIM reads (0x90 bytes). Layout and defaults copied from how the game's
// own scripts fill it (headerdata.cs func_173E7A and the player call in 0x08D17348.cs): the field names are our
// best reading, the values are the game's.
struct alignas(16) AnimParams {
    uint64_t header = 0;          // +0x00 not read
    uint32_t dict = 0;            // +0x08 joaat of the dictionary name
    uint32_t clip = 0;            // +0x0C joaat of the clip name (without .clip)
    float start_phase = 0.0f;     // +0x10 start point, 0..1
    float rate = 1.0f;            // +0x14 the game's default 1.0
    float weight = 1.0f;          // +0x18 the game's default 1.0
    uint32_t filter = 0;          // +0x1C a hash or 0
    float blend_in = 0.25f;       // +0x20 most likely blend-in time in seconds (the game: 0.15, default 0.125)
    float blend_out = 0.25f;      // +0x24 most likely blend-out time in seconds (default 0.125)
    int32_t duration_ms = -1;     // +0x28 the game's default -1
    uint32_t pad2c = 0;           // +0x2C
    uint32_t pad30 = 0;           // +0x30
    uint32_t clear_first = 0;     // +0x34 read as a flag by the handler (clears the ped's tasks first)
    uint64_t flags = 0;           // +0x38
    uint64_t secondary = 1;       // +0x40 bit 0: secondary-task path (what the engine uses for the player); 0 = script task
    uint64_t ik = 0;              // +0x48
    float field50 = -1.0f;        // +0x50 the game's default -1.0
    uint32_t pad54 = 0;           // +0x54
    float pos[3] = {};            // +0x58
    uint32_t pad64 = 0;           // +0x64
    float rot[3] = {};            // +0x68
    uint8_t tail[0x1C] = {};      // +0x74
};
static_assert(sizeof(AnimParams) == 0x90);
static_assert(offsetof(AnimParams, duration_ms) == 0x28);
static_assert(offsetof(AnimParams, flags) == 0x38);
static_assert(offsetof(AnimParams, secondary) == 0x40);
static_assert(offsetof(AnimParams, field50) == 0x50);
static_assert(offsetof(AnimParams, pos) == 0x58);
static_assert(offsetof(AnimParams, rot) == 0x68);

constexpr uint64_t kHoldLastFrame = 0;   // plain one-shot

constexpr uint32_t joaat(const char* s)
{
    uint32_t h = 0;
    for (; *s; ++s) {
        char c = *s;
        if (c >= 'A' && c <= 'Z')
            c = static_cast<char>(c - 'A' + 'a');
        h += static_cast<uint8_t>(c);
        h += h << 10;
        h ^= h >> 6;
    }
    h += h << 3;
    h ^= h >> 11;
    h += h << 15;
    return h;
}

struct Clip {
    const char* what;
    const char* dict;
    const char* clip;
};

// ---- the clips (names read from the dictionaries in anim.rpf) ----
constexpr Clip kOnFootToProne{"get down (standing)", "gameplay@locomotion@male_generic@normal@prone@transition@on_foot_to_prone",
                              "idle_transition"};
constexpr Clip kCrouchToProne{"get down (crouching)", "gameplay@locomotion@male_generic@normal@prone@transition@crouch_to_prone",
                              "idle_transition"};
constexpr Clip kRunToProne{"get down from a run", "gameplay@locomotion@male_generic@normal@prone@transition@run_to_prone_run",
                           "transition_l"};
constexpr Clip kProneToCrouch{"up to crouch", "gameplay@locomotion@male_generic@normal@prone@transition@prone_to_crouch",
                              "idle_transition"};
constexpr Clip kWalkToProne{"get down from a walk", "gameplay@locomotion@male_generic@normal@prone@transition@walk_to_prone_walk",
                            "transition_l"};
constexpr Clip kCrouchWalkToProne{"get down from a crouch-walk",
                                  "gameplay@locomotion@male_generic@normal@prone@transition@crouch_walk_to_prone_walk",
                                  "transition_l"};
constexpr Clip kProneToOnFoot{"up to standing", "gameplay@locomotion@male_generic@normal@prone@transition@prone_to_on_foot",
                              "idle_transition"};
constexpr Clip kProneWalkToWalk{"crawl up to walk", "gameplay@locomotion@male_generic@normal@prone@transition@prone_walk_to_walk",
                                "transition_l"};
constexpr Clip kProneRunToRun{"fast crawl up to run", "gameplay@locomotion@male_generic@normal@prone@transition@prone_run_to_run",
                              "transition_l"};
constexpr Clip kProneWalkToCrouch{"crawl up to crouch-walk",
                                  "gameplay@locomotion@male_generic@normal@prone@transition@prone_walk_to_crouch_walk",
                                  "transition_l"};
constexpr Clip kProneRunToCrouch{"fast crawl up to crouch-run",
                                 "gameplay@locomotion@male_generic@normal@prone@transition@prone_run_to_crouch_run",
                                 "transition_l"};

// ---- state ----
enum class After { kNothing, kState };

struct Job {
    bool on = false;
    Clip clip{};
    uint64_t flags = kHoldLastFrame;
    After after = After::kNothing;
    bool started = false;
    DWORD since = 0;
    float switch_at = -1.0f; // <0: switch the motion state as the clip starts; else at this phase
    float blend_in = 0.0f;   // seconds
    float rate = 1.0f;
    float start_phase = 0.0f;
    uint32_t state = 0; // motion state to switch to
    int still_ticks = 0; // consecutive ticks with no movement input
    bool switched = false;
};

struct Key {
    int vk;
    bool was_down;
};

vise::Host g_host{nullptr};
vise_handle_t g_tick{};
FILE* g_log = nullptr;
Job g_job;
bool g_prone = false; // prone by our doing, not yet left
Key g_keys[] = {{0, false}}; // [0] handgun style; vk 0 = unbound

void log(const char* fmt, ...)
{
    char line[512];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(line, sizeof line, fmt, ap);
    va_end(ap);
    if (g_log) {
        fprintf(g_log, "[%lu] %s\n", GetTickCount() / 100 % 100000, line);
        fflush(g_log);
    }
}

// Every get-down, get-up and aim, only with Detailed = 1 in the ini. Load, setup and faults are always written.
bool g_detailed_log = false;

template <typename... Args> void log_event(const char* fmt, Args... args)
{
    if (g_detailed_log)
        log(fmt, args...);
}

bool call(uint64_t hash, vise::NativeCall& nc) { return g_host.invoke_native(hash, nc) == VISE_OK; }

constexpr uint64_t kControlNormal = 0xACD84A9C13C36472ull; // i32 pad, u32 control -> f32
constexpr uint32_t kInputMoveUd = 0xFDA83190;              // joaat("INPUT_MOVE_UD")
constexpr uint32_t kInputMoveLr = 0x4D8FB4C1;              // joaat("INPUT_MOVE_LR")

float control_normal(uint32_t input)
{
    vise::NativeCall c{};
    c.push_i32(0);
    c.push_u32(input);
    return call(kControlNormal, c) ? c.return_f32() : 0.0f;
}

bool move_input_held()
{
    const float ud = control_normal(kInputMoveUd), lr = control_normal(kInputMoveLr);
    return ud * ud + lr * lr > 0.04f; // stick past 0.2
}

bool player_ped(uint64_t& a, uint64_t& b)
{
    vise::NativeCall p{};
    if (!call(kPlayerPedId, p))
        return false;
    a = p.return_u64(0);
    b = p.return_u64(1);
    return true;
}

bool force_state(uint64_t a, uint64_t b, uint32_t state, bool reset = false)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    c.push_u32(state);
    c.push_bool(reset); // reset=true under a playing clip makes the get-down pop
    c.push_i32(0);
    c.push_bool(false);
    return call(kForcePedMotionState, c);
}

bool dict_loaded(uint32_t dict)
{
    vise::NativeCall r{};
    r.push_u32(dict);
    call(kRequestAnimDict, r);
    vise::NativeCall h{};
    h.push_u32(dict);
    return call(kHasAnimDictLoaded, h) && h.return_bool();
}

bool g_handgun_style_key = false;
int g_handgun_style = 0; // 0 chest-down (the rifle's prone pose), 1 raised on the side

void play(uint64_t a, uint64_t b, const Clip& clip, uint64_t flags, float blend_in, float rate, float start_phase = 0.0f, uint32_t filter = 0)
{
    static AnimParams params; // static: the game may read it after the call returns
    params = AnimParams{};
    params.dict = joaat(clip.dict);
    params.clip = joaat(clip.clip);
    params.flags = flags;
    params.blend_in = blend_in;
    params.rate = rate;
    params.start_phase = start_phase;
    params.filter = filter;
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    c.push_u64(reinterpret_cast<uint64_t>(&params));
    call(kPlayScriptedAnim, c);
}

bool playing(uint64_t a, uint64_t b, const Clip& clip)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    c.push_u32(joaat(clip.dict));
    c.push_u32(joaat(clip.clip));
    c.push_i32(3);
    return call(kIsPlayingAnim, c) && c.return_bool();
}

float phase(uint64_t a, uint64_t b, const Clip& clip)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    c.push_u32(joaat(clip.dict));
    c.push_u32(joaat(clip.clip));
    return call(kAnimCurrentTime, c) ? c.return_f32() : -1.0f;
}

void stop_playback(uint64_t a, uint64_t b, bool secondary)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    c.push_u64(0); // the handler skips this cell
    c.push_bool(secondary);
    call(kStopAnimPlayback, c);
}

constexpr float kStopBlend = -4.0f; // blend-out speed for stop(): a quarter second

void stop(uint64_t a, uint64_t b, const Clip& clip)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    c.push_u32(joaat(clip.dict));
    c.push_u32(joaat(clip.clip));
    c.push_f32(kStopBlend);
    call(kStopAnimTask, c);
}

void start_job(const Clip& clip, uint64_t flags, After after, float switch_at = -1.0f, float blend_in = 0.25f,
               float rate = 1.0f)
{
    if (g_job.on) {
        uint64_t a = 0, b = 0;
        if (player_ped(a, b))
            stop(a, b, g_job.clip);
    }
    g_job = Job{};
    g_job.on = true;
    g_job.clip = clip;
    g_job.flags = flags;
    g_job.after = after;
    g_job.switch_at = switch_at;
    g_job.blend_in = blend_in;
    g_job.rate = rate;
    g_job.since = GetTickCount();
    log_event("%s: asking for %s / %s (dict %08X, clip %08X)", clip.what, clip.dict, clip.clip, joaat(clip.dict),
        joaat(clip.clip));
}

bool game_stance(uint64_t a, uint64_t b, uint32_t stance, uint32_t state, float blend = 0.0f);

void switch_state(uint64_t a, uint64_t b)
{
    if (g_job.switched)
        return;
    // Through the engine's own stance record, so its locomotion, crawl and camera follow; FORCE_PED_MOTION_STATE only
    // as a fallback.
    if (g_job.after == After::kState) {
        const uint32_t st = g_job.state;
        const bool prone = st == kProneIdle || st == kProneWalk || st == kProneRun;
        const bool crouch = st == kCrouchIdle || st == kCrouchWalk || st == kCrouchRun;
        const bool stand = st == kIdle || st == kWalk || st == kRun;
        if ((prone || crouch || stand) && game_stance(a, b, prone ? 2 : crouch ? 1 : 0, st)) {
            g_job.switched = true;
            log_event("%s: the game's own %s stance set under the clip", g_job.clip.what, prone ? "prone" : crouch ? "crouch" : "standing");
            return;
        }
    }
    if (g_job.after != After::kState)
        return;
    if (!force_state(a, b, g_job.state)) { // left unswitched: the clip's end tries again
        log("%s: the motion state could not be switched under the clip", g_job.clip.what);
        return;
    }
    g_job.switched = true;
    log_event("%s: motion state switched under the clip", g_job.clip.what);
}

void finish_job(uint64_t a, uint64_t b, const char* why)
{
    if (g_job.switched && g_job.after != After::kNothing) {
        stop(a, b, g_job.clip);
        stop_playback(a, b, true);  // our clip runs on the secondary layer (+0x40 = 1)
        log_event("%s: %s (state was already switched; clip stopped)", g_job.clip.what, why);
        g_job.on = false;
        return;
    }
    if (g_job.after == After::kState) { // the switch at the clip's start failed
        force_state(a, b, g_job.state);
        stop(a, b, g_job.clip);
        log_event("%s: %s, now in the asked state", g_job.clip.what, why);
    }
    g_job.on = false;
}

void start_to_state(const Clip& clip, uint32_t state, float blend_in, float rate);
// Clip rate of each transition ([Advanced] ...Speed); 0.8 by default, 1.0 reads as rushed
struct TransitionSpeeds {
    float down_still = 0.8f, down_walking = 0.8f, down_running = 0.8f;
    float up_still = 0.8f, up_walking = 0.8f, up_running = 0.8f;
};
TransitionSpeeds g_speeds;

void step_job()
{
    if (!g_job.on)
        return;
    uint64_t a = 0, b = 0;
    if (!player_ped(a, b))
        return;
    const DWORD age = GetTickCount() - g_job.since;
    if (!g_job.started) {
        if (!dict_loaded(joaat(g_job.clip.dict))) {
            if (age > 4000) {
                log("%s: the dictionary did not load in 4 s - wrong name or not streamable", g_job.clip.what);
                g_job.on = false;
            }
            return;
        }
        play(a, b, g_job.clip, g_job.flags, g_job.blend_in, g_job.rate, g_job.start_phase);
        g_job.started = true;
        if (g_job.switch_at < 0.0f)
            switch_state(a, b);
        g_job.since = GetTickCount();
        log_event("%s: clip started", g_job.clip.what);
        return;
    }
    const bool is_playing = playing(a, b, g_job.clip);
    const float p = phase(a, b, g_job.clip);
    if (g_job.after == After::kNothing)
        return;
    if (!g_job.switched && g_job.switch_at >= 0.0f && p >= g_job.switch_at)
        switch_state(a, b);
    // Movement released during a clip that ends moving: a get-down is handed to the engine's prone locomotion, which
    // knows how to stop. A get-up must not be cut while the body is still rising (it looks like the get-up was
    // skipped): before kBodyUpAt the still get-up takes over at the matching point and he finishes rising in place;
    // after it the engine's locomotion takes over.
    constexpr float kBodyUpAt = 0.6f; // measured on the run get-ups: upright and accelerating from ~60 %
    const bool to_prone = g_job.state == kProneWalk || g_job.state == kProneRun;
    const bool getting_up = g_job.state == kWalk || g_job.state == kRun || g_job.state == kCrouchWalk || g_job.state == kCrouchRun;
    if ((to_prone || getting_up) && g_job.switched && age > 150 && !move_input_held()) {
        if (++g_job.still_ticks < 3)
            return;
        if (getting_up && p < kBodyUpAt) {
            const bool standing = g_job.state == kWalk || g_job.state == kRun;
            const float at = p / kBodyUpAt * 0.85f; // the still get-up is upright at ~85 %
            log_event("%s: movement let go while getting up (%.2f), finishing the get-up in place from %.2f", g_job.clip.what, p, at);
            start_to_state(standing ? kProneToOnFoot : kProneToCrouch, standing ? kIdle : kCrouchIdle, 0.15f, g_speeds.up_still);
            g_job.start_phase = at;
            return;
        }
        finish_job(a, b, "movement let go");
        return;
    }
    g_job.still_ticks = 0;
    if ((!is_playing || p >= 0.97f) && age > 300)
        finish_job(a, b, "clip ended");
    else if (age > 4000)
        finish_job(a, b, "4 s passed");
}

// Switch the motion state in the same tick the clip starts: switching mid-clip cuts the clip off. With no blend-in the
// new state never shows through, and the camera follows it from the start.
constexpr float kAtStart = -1.0f;

uint64_t g_game = 0;
uint64_t g_game_size = 0;

// One page within rel32 reach of the game's code, for hook stubs. RWX because the stubs keep counters next to their
// code. Never freed: a game thread may still be inside a stub when the mod unloads.
void* alloc_cave_near_game()
{
    SYSTEM_INFO si{};
    GetSystemInfo(&si);
    const uint64_t step = si.dwAllocationGranularity;
    for (uint64_t at = (g_game + g_game_size + step - 1) & ~(step - 1); at < g_game + 0x70000000ull; at += step)
        if (void* p = VirtualAlloc(reinterpret_cast<void*>(at), 0x1000, MEM_RESERVE | MEM_COMMIT, PAGE_EXECUTE_READWRITE))
            return p;
    return nullptr;
}

bool write_game_code(uint64_t at, const void* bytes, size_t n)
{
    DWORD old = 0, ignored = 0;
    if (!VirtualProtect(reinterpret_cast<void*>(at), n, PAGE_EXECUTE_READWRITE, &old))
        return false;
    std::memcpy(reinterpret_cast<void*>(at), bytes, n);
    VirtualProtect(reinterpret_cast<void*>(at), n, old, &ignored);
    FlushInstructionCache(GetCurrentProcess(), reinterpret_cast<void*>(at), n);
    return true;
}

// Puts the game's original bytes back, but only where our own patch is still in place: if another mod has written
// over it since, its change is left alone.
void restore_game_code(uint64_t at, const void* ours, const void* original, size_t n, const char* what)
{
    if (std::memcmp(reinterpret_cast<const void*>(at), ours, n) != 0) {
        log("%s: +0x%llX was changed by someone else since; left as it is", what, static_cast<unsigned long long>(at - g_game));
        return;
    }
    write_game_code(at, original, n);
}

int32_t rel32(uint64_t from_end, uint64_t to) { return static_cast<int32_t>(static_cast<int64_t>(to) - static_cast<int64_t>(from_end)); }

bool fits_rel32(uint64_t from_end, uint64_t to)
{
    const int64_t d = static_cast<int64_t>(to) - static_cast<int64_t>(from_end);
    return d >= INT32_MIN && d <= INT32_MAX;
}

// Under vodka the game is not the process's main module; VISE knows its base.
void find_game(const vise::Host& api)
{
    vise_target_image_info_v1 img{};
    img.size = sizeof img;
    if (api.target_image(&img) != VISE_OK || !img.base_address) {
        log("game: VISE did not give the game's base, nothing placed");
        return;
    }
    g_game = img.base_address;
    g_game_size = img.image_size ? img.image_size : 0x0B06C000;
}

// ---- the engine's stance ----
// The player's motion object holds the stance at +0x14 / +0x18 (0 stand, 1 crouch, 2 prone) and a slot byte at
// +0x40; locomotion picks idle/walk/run states for that stance. Found the way the engine finds it: entity handle -> ped
// (+0x526E340), ped +0x9C -> motion handle -> object (+0x4D9F7C0).
constexpr uint64_t kHandleToPedRva = 0x526E340;
constexpr uint64_t kMotionObjectRva = 0x4D9F7C0;
using HandleToPed = uint8_t*(__fastcall*)(const uint64_t* handle16);
using MotionObject = uint8_t*(__fastcall*)(uint32_t motion_handle);
// +0x5C193F0 (ped, speed class 1 idle .. 5, blend): requests the locomotion state for the stance in slot +0x14 and
// that speed (through +0xE232D0). Writing the stance alone does nothing until this is called.
constexpr uint64_t kRequestLocomotionRva = 0x5C193F0;
constexpr uint8_t kRequestLocomotionCode[] = {0x41, 0x56, 0x56, 0x57, 0x53, 0x48, 0x83, 0xEC, 0x68};
using RequestLocomotion = void(__fastcall*)(uint8_t* ped, int speed_class, float blend);

// The two functions above get called every tick, so before doing anything we make sure this is the game build the
// mod was made for (1.0.2.1). If it isn't, the mod switches itself off instead of risking a crash. We compare bytes
// a little way into each function, not the first ones: another mod may have hooked the start, and that shouldn't
// switch us off.
constexpr uint8_t kHandleToPedInside[] = {0x48, 0x89, 0xC6, 0x48, 0x8B, 0x00, 0xBA, 0x59, 0x16, 0x82, 0x94}; // at +0x526E34F
constexpr uint8_t kMotionObjectInside[] = {0x81, 0xE1, 0xFF, 0xFF, 0x01, 0x00, 0x0F, 0xAF, 0x0D, 0xF1, 0xF6, 0xE1, 0x05}; // at +0x4D9F7CE
bool g_build_ok = false; // false: the mod does nothing at all

bool game_is_expected_build()
{
    if (!g_game || g_game_size < kRequestLocomotionRva + sizeof kRequestLocomotionCode)
        return false;
    return std::memcmp(reinterpret_cast<const void*>(g_game + kHandleToPedRva + 0x0F), kHandleToPedInside, sizeof kHandleToPedInside) == 0 &&
           std::memcmp(reinterpret_cast<const void*>(g_game + kMotionObjectRva + 0x0E), kMotionObjectInside, sizeof kMotionObjectInside) == 0 &&
           std::memcmp(reinterpret_cast<const void*>(g_game + kRequestLocomotionRva), kRequestLocomotionCode, sizeof kRequestLocomotionCode) == 0;
}

uint8_t* player_ped_pointer(uint64_t a, uint64_t b)
{
    if (!g_game)
        return nullptr;
    alignas(16) uint64_t h[2] = {a, b};
    uint8_t* ped = reinterpret_cast<HandleToPed>(g_game + kHandleToPedRva)(h);
    return ped && !IsBadReadPtr(ped + 0x9C, 4) ? ped : nullptr;
}

uint8_t* player_motion_object(uint64_t a, uint64_t b)
{
    uint8_t* ped = player_ped_pointer(a, b);
    if (!ped)
        return nullptr;
    uint8_t* obj = reinterpret_cast<MotionObject>(g_game + kMotionObjectRva)(*reinterpret_cast<uint32_t*>(ped + 0x9C));
    return obj && !IsBadReadPtr(obj, 0x200) ? obj : nullptr;
}

// ---- hold: keep the engine from ending our prone ----
// Every stance change goes through +0xA00F00 (motion object, stance, ...), the only caller of the slot writer
// +0x77BC00. Without a prone aim of its own the engine asks for crouch there as soon as the player aims. While the hold
// is on, any other stance for the player's motion object is refused; our own get-ups clear g_prone first.
constexpr uint64_t kSetStanceRva = 0xA00F00;
constexpr uint8_t kSetStanceCode[] = {0x56, 0x57, 0x55, 0x53, 0x48, 0x83, 0xEC, 0x28}; // push rsi,rdi,rbp,rbx ; sub rsp,28
constexpr char kHoldTag[8] = {'P', 'R', 'N', 'H', 'O', 'L', 'D', '1'};

struct HoldCave {
    volatile uint8_t on;           // +0x00 1 = refuse other stances for obj
    uint8_t pad[7];
    volatile uint64_t obj;         // +0x08 the player's motion object
    volatile uint64_t last_return; // +0x10 where the last refused request came from
    volatile uint32_t last_stance; // +0x18 the stance it asked for
    volatile uint32_t refused;     // +0x1C how many were refused
    char tag[8];                   // +0x20
    uint8_t code[0x80];            // +0x28
};
HoldCave* g_hold = nullptr;
uint8_t g_hold_jump[8] = {}; // what we wrote at kSetStanceRva
bool g_gate_on = false; // the prone aim refusals are patched out
constexpr uint32_t kInputAim = 0xF84FA74F;

bool control(uint64_t native, uint32_t input);
bool game_stance(uint64_t a, uint64_t b, uint32_t stance, uint32_t state, float blend);

// ---- hold crouch: prone where the game would rest ----
// Holding crouch normally makes you rest. The game handles that with a prompt (8C955209), and when the hold
// finishes it runs one small function (+0x36FC360, entry 63 of the table at +0x64CA9D0) that tells the game to
// start resting. With HoldCrouch on we swap that function for our own, so the game never rests and step_controls
// goes prone instead. The game still decides when the prompt shows up.
constexpr uint64_t kRestPromptTableRva = 0x64CA9D0;
constexpr int kRestPromptFiredEntry = 63;
constexpr uint64_t kRestPromptFiredRva = 0x36FC360;
constexpr uint8_t kRestPromptFiredCode[] = {0xC6, 0x05, 0x5E, 0x91, 0x24, 0x07, 0x01, 0xC3}; // mov byte [rip+x], 1 ; ret

// The game only lets you rest in some places, and prone shouldn't have those limits. Before it shows the prompt,
// the game (+0xCAE4E0) asks three functions:
//   +0xCAE6B0  are you standing still?      -> we answer yes whenever prone is possible
//   +0xB8DE00  are you starting or stopping? -> same
//   +0xCAEA30  a long list of other reasons to say no. We leave it alone except for two of them:
//       +0xCAEBEA  you're standing on a prop or a car -> removed
//       +0xCAEA36  the player state (+0xA94542C) isn't 0. Running is state 5, so we let state 5 through
//                  whenever prone is possible. Every other state still gets the game's no.
// After those three, the prompt's own "can I show" function (+0x2043010) checks one more thing: a flag at
// +0xA945731 for "you can rest on this spot". It's off on a table or a car, so we skip that check (+0x2043070).
// The game's functions still run, we only change the answers. Jumping still works because the game says no through
// a different exit (+0xCAEABF) the moment a jump starts, and we don't touch that one.
struct RestCheck {
    uint64_t call_rva;
    uint64_t target_rva;
};
constexpr RestCheck kRestChecks[] = {{0xCAE4EF, 0xCAE6B0}, {0xCAE4FC, 0xB8DE00}};
constexpr int kRestCheckCount = sizeof kRestChecks / sizeof kRestChecks[0];
constexpr uint64_t kRestOnPropRva = 0xCAEBEA;
constexpr uint8_t kRestOnPropCode[] = {0x0F, 0x82, 0xA2, 0x00, 0x00, 0x00}; // jb "no"
constexpr uint8_t kRestOnPropOff[] = {0x90, 0x90, 0x90, 0x90, 0x90, 0x90};
constexpr uint64_t kRestSpotRva = 0x2043069;
constexpr uint8_t kRestSpotCode[] = {0x80, 0x3D, 0xC1, 0x26, 0x90, 0x08, 0x01, 0x75, 0x50}; // cmp byte [flag], 1 ; jne "no"
constexpr uint8_t kRestSpotOff[] = {0x90, 0x90};                                             // in place of the jne
constexpr uint64_t kRestStateCallRva = 0xCAEA36;
constexpr uint64_t kRestStateCheckRva = 0x48DEF0;
constexpr uint64_t kPlayerStateRva = 0xA94542C;
constexpr uint8_t kPlayerStateRunning = 5;

struct RestPromptCave {
    volatile uint8_t held;  // +0x00 1 = the hold completed, not yet acted on
    volatile uint8_t allow; // +0x01 1 = answer the three checks with yes (set every tick)
    uint8_t pad[14];
    uint8_t code[16];
    uint8_t check_code[kRestCheckCount][32];
    uint8_t state_code[32];
};
RestPromptCave* g_rest_prompt = nullptr;
bool g_hold_crouch = true; // [Controls] HoldCrouch

uint64_t rest_prompt_fired_slot() { return g_game + kRestPromptTableRva + 8ull * kRestPromptFiredEntry; }

bool g_rest_check_hooked[kRestCheckCount] = {};
bool g_rest_on_prop_off = false;
bool g_rest_state_hooked = false;
bool g_rest_spot_off = false;

// Which function the game's call at this address goes to right now. 0 if it isn't a call.
uint64_t call_target_at(uint64_t site)
{
    auto* code = reinterpret_cast<const uint8_t*>(site);
    if (IsBadReadPtr(code, 5) || code[0] != 0xE8)
        return 0;
    int32_t rel = 0;
    std::memcpy(&rel, code + 1, 4);
    return site + 5 + rel;
}

void hook_rest_checks()
{
    RestPromptCave* cave = g_rest_prompt;
    for (int i = 0; i < kRestCheckCount; ++i) {
        const uint64_t site = g_game + kRestChecks[i].call_rva;
        const uint64_t target = g_game + kRestChecks[i].target_rva;
        uint8_t* c = cave->check_code[i];
        const uint64_t at = reinterpret_cast<uint64_t>(c);
        if (call_target_at(site) != target || !fits_rel32(site + 5, at) || !fits_rel32(at + 9, target)) {
            log("hold crouch: check %d is not what was expected, left to the game", i + 1);
            continue;
        }
        const uint8_t head[] = {0x48, 0x83, 0xEC, 0x28, 0xE8}; // sub rsp, 28 ; call the game's check
        std::memcpy(c, head, sizeof head);
        const int32_t to_check = rel32(at + 9, target);
        std::memcpy(c + 5, &to_check, 4);
        const uint8_t test[] = {0x80, 0x3D, 0, 0, 0, 0, 0x00}; // cmp byte [allow], 0
        std::memcpy(c + 9, test, sizeof test);
        const int32_t to_allow = rel32(at + 16, reinterpret_cast<uint64_t>(&cave->allow));
        std::memcpy(c + 11, &to_allow, 4);
        const uint8_t tail[] = {0x74, 0x02, 0xB0, 0x01, 0x48, 0x83, 0xC4, 0x28, 0xC3}; // je +2 ; mov al, 1 ; add rsp, 28 ; ret
        std::memcpy(c + 16, tail, sizeof tail);
        FlushInstructionCache(GetCurrentProcess(), c, 32);
        const int32_t to_stub = rel32(site + 5, at);
        g_rest_check_hooked[i] = write_game_code(site + 1, &to_stub, 4);
    }
}

// ---- the hold's prompt says Prone ----
// The game shows the hold as "REST" next to the crouch button, and it should say PRONE. The game has no "Prone"
// text of its own, so we give it ours: when the game looks up the label "Rest" (36118290), it picks up the text at
// +0xC3F49E, and that's where we hand it our own word instead.
constexpr uint64_t kTextResolvedRva = 0xC3F49E;
constexpr uint32_t kRestLabel = 0x36118290;
constexpr uint8_t kTextResolvedCode[] = {0x48, 0x8B, 0x7C, 0x24, 0x40, 0x8A, 0x4E, 0x2F}; // mov rdi,[rsp+40] ; mov cl,[rsi+2F]
struct RestLabelCave {
    char word[32];
    uint8_t code[32];
};
RestLabelCave* g_rest_label = nullptr;
uint8_t g_rest_label_jump[5] = {};

void hook_rest_label()
{
    const uint64_t at = g_game + kTextResolvedRva;
    if (std::memcmp(reinterpret_cast<void*>(at), kTextResolvedCode, sizeof kTextResolvedCode) != 0) {
        log("hold crouch: the text code is not what was expected, the prompt keeps the game's word");
        return;
    }
    auto* cave = reinterpret_cast<RestLabelCave*>(alloc_cave_near_game());
    if (!cave)
        return;
    std::strcpy(cave->word, "Prone");
    uint8_t* c = cave->code;
    const uint64_t base = reinterpret_cast<uint64_t>(c);
    int n = 0;
    const auto put = [&](std::initializer_list<uint8_t> b) { for (uint8_t x : b) c[n++] = x; };
    const auto rip = [&](uint64_t to) {
        const int32_t r = rel32(base + n + 4, to);
        std::memcpy(c + n, &r, 4);
        n += 4;
    };
    put({0x48, 0x8B, 0x7C, 0x24, 0x40});             // mov rdi, [rsp+40]   (the replaced instruction)
    put({0x81, 0x7E, 0x28});                         // cmp dword [rsi+28], the Rest label
    for (int i = 0; i < 4; ++i)
        c[n++] = static_cast<uint8_t>(kRestLabel >> (8 * i));
    put({0x75, 0x07});                               // jne back
    put({0x48, 0x8D, 0x3D});                         // lea rdi, [word]
    rip(reinterpret_cast<uint64_t>(cave->word));
    put({0xE9});                                     // back: jmp the next instruction
    rip(at + 5);
    FlushInstructionCache(GetCurrentProcess(), cave, sizeof(RestLabelCave));
    uint8_t jump[5] = {0xE9, 0, 0, 0, 0};
    const int32_t to_cave = rel32(at + 5, base);
    std::memcpy(jump + 1, &to_cave, 4);
    if (!fits_rel32(at + 5, base) || !write_game_code(at, jump, sizeof jump))
        return;
    std::memcpy(g_rest_label_jump, jump, sizeof jump);
    g_rest_label = cave;
}

void unhook_rest_label()
{
    if (!g_rest_label)
        return;
    restore_game_code(g_game + kTextResolvedRva, g_rest_label_jump, kTextResolvedCode, sizeof g_rest_label_jump, "hold crouch");
    g_rest_label = nullptr; // the page stays: the game keeps pointing at the word
}

// The two things we change inside the game's third check, plus the "can rest on this spot" check.
void hook_rest_ground_and_state()
{
    RestPromptCave* cave = g_rest_prompt;
    const uint64_t prop = g_game + kRestOnPropRva;
    if (std::memcmp(reinterpret_cast<void*>(prop), kRestOnPropCode, sizeof kRestOnPropCode) == 0)
        g_rest_on_prop_off = write_game_code(prop, kRestOnPropOff, sizeof kRestOnPropOff);
    else
        log("hold crouch: the prop and car rule is not what was expected, left to the game");
    const uint64_t spot = g_game + kRestSpotRva;
    if (std::memcmp(reinterpret_cast<void*>(spot), kRestSpotCode, sizeof kRestSpotCode) == 0)
        g_rest_spot_off = write_game_code(spot + 7, kRestSpotOff, sizeof kRestSpotOff);
    else
        log("hold crouch: the resting spot rule is not what was expected, left to the game");
    const uint64_t site = g_game + kRestStateCallRva;
    const uint64_t target = g_game + kRestStateCheckRva;
    uint8_t* c = cave->state_code;
    const uint64_t at = reinterpret_cast<uint64_t>(c);
    if (call_target_at(site) != target || !fits_rel32(site + 5, at) || !fits_rel32(at + 26, target) ||
        !fits_rel32(at + 6, g_game + kPlayerStateRva)) {
        log("hold crouch: the player state rule is not what was expected, left to the game");
        return;
    }
    const uint8_t code[] = {0x8B, 0x05, 0, 0, 0, 0,                    // mov eax, [player state]
                            0x83, 0xF8, kPlayerStateRunning,           // cmp eax, running
                            0x75, 0x0C,                                // jne the game's check
                            0x80, 0x3D, 0, 0, 0, 0, 0x00,              // cmp byte [allow], 0
                            0x74, 0x03,                                // je the game's check
                            0x31, 0xC0, 0xC3,                          // xor eax, eax ; ret ("the state is fine")
                            0xE9, 0, 0, 0, 0};                         // jmp the game's check
    std::memcpy(c, code, sizeof code);
    const int32_t to_state = rel32(at + 6, g_game + kPlayerStateRva);
    std::memcpy(c + 2, &to_state, 4);
    const int32_t to_allow = rel32(at + 18, reinterpret_cast<uint64_t>(&cave->allow));
    std::memcpy(c + 13, &to_allow, 4);
    const int32_t to_check = rel32(at + 28, target);
    std::memcpy(c + 24, &to_check, 4);
    FlushInstructionCache(GetCurrentProcess(), c, 32);
    const int32_t to_stub = rel32(site + 5, at);
    g_rest_state_hooked = write_game_code(site + 1, &to_stub, 4);
}

void unhook_rest_ground_and_state()
{
    if (g_rest_on_prop_off)
        write_game_code(g_game + kRestOnPropRva, kRestOnPropCode, sizeof kRestOnPropCode);
    g_rest_on_prop_off = false;
    if (g_rest_spot_off)
        write_game_code(g_game + kRestSpotRva + 7, kRestSpotCode + 7, 2);
    g_rest_spot_off = false;
    if (g_rest_state_hooked) {
        const uint64_t site = g_game + kRestStateCallRva;
        const int32_t back = rel32(site + 5, g_game + kRestStateCheckRva);
        write_game_code(site + 1, &back, 4);
    }
    g_rest_state_hooked = false;
}

void unhook_rest_checks()
{
    unhook_rest_ground_and_state();
    for (int i = 0; i < kRestCheckCount; ++i) {
        if (!g_rest_check_hooked[i])
            continue;
        const uint64_t site = g_game + kRestChecks[i].call_rva;
        const int32_t back = rel32(site + 5, g_game + kRestChecks[i].target_rva);
        write_game_code(site + 1, &back, 4);
        g_rest_check_hooked[i] = false;
    }
}

void hook_rest_prompt()
{
    if (!g_game || g_rest_prompt)
        return;
    const uint64_t slot = rest_prompt_fired_slot();
    const uint64_t original = g_game + kRestPromptFiredRva;
    if (IsBadReadPtr(reinterpret_cast<void*>(slot), 8) || *reinterpret_cast<uint64_t*>(slot) != original ||
        std::memcmp(reinterpret_cast<void*>(original), kRestPromptFiredCode, sizeof kRestPromptFiredCode) != 0) {
        log("hold crouch: skipped, the game's rest prompt is not what was expected");
        return;
    }
    auto* cave = reinterpret_cast<RestPromptCave*>(alloc_cave_near_game());
    if (!cave) {
        log("hold crouch: skipped, no memory near the game");
        return;
    }
    const uint64_t at = reinterpret_cast<uint64_t>(cave->code);
    const uint8_t code[] = {0xC6, 0x05, 0, 0, 0, 0, 0x01, 0xC3}; // mov byte [held], 1 ; ret
    std::memcpy(cave->code, code, sizeof code);
    const int32_t to_flag = rel32(at + 7, reinterpret_cast<uint64_t>(&cave->held));
    std::memcpy(cave->code + 2, &to_flag, 4);
    FlushInstructionCache(GetCurrentProcess(), cave, sizeof(RestPromptCave));
    if (!write_game_code(slot, &at, 8)) {
        log("hold crouch: could not write the hook (error %lu)", GetLastError());
        return;
    }
    g_rest_prompt = cave;
    log("hold crouch: holding crouch goes prone (the game's rest is off)");
    hook_rest_checks();
    hook_rest_ground_and_state();
    hook_rest_label();
}

void unhook_rest_prompt()
{
    if (!g_rest_prompt)
        return;
    g_rest_prompt->allow = 0;
    unhook_rest_label();
    unhook_rest_checks();
    const uint64_t original = g_game + kRestPromptFiredRva;
    if (*reinterpret_cast<uint64_t*>(rest_prompt_fired_slot()) == reinterpret_cast<uint64_t>(g_rest_prompt->code))
        write_game_code(rest_prompt_fired_slot(), &original, 8);
    g_rest_prompt = nullptr; // the page stays: a game thread may still be inside it
}

// True once each time a crouch hold finishes.
bool crouch_hold_completed()
{
    if (!g_rest_prompt || !g_rest_prompt->held)
        return false;
    g_rest_prompt->held = 0;
    return true;
}

void hook_set_stance()
{
    if (!g_game) {
        log("hold: skipped, the game's base is not known");
        return;
    }
    const uint64_t at = g_game + kSetStanceRva;
    auto* now = reinterpret_cast<const uint8_t*>(at);
    if (std::memcmp(now, kSetStanceCode, sizeof kSetStanceCode) != 0) {
        log("hold: skipped, +0x%llX is not the expected code: %02X %02X %02X %02X %02X %02X %02X %02X",
            static_cast<unsigned long long>(kSetStanceRva), now[0], now[1], now[2], now[3], now[4], now[5], now[6], now[7]);
        return;
    }
    auto* cave = reinterpret_cast<HoldCave*>(alloc_cave_near_game());
    if (!cave) {
        log("hold: skipped, no memory near the game");
        return;
    }
    std::memcpy(cave->tag, kHoldTag, 8);
    uint8_t* const original = cave->code + 0x50; // the replaced instructions, then back into the game
    uint8_t* c = cave->code;
    const auto here = [&] { return reinterpret_cast<uint64_t>(c); };
    const auto put = [&](std::initializer_list<uint8_t> b) { for (uint8_t x : b) *c++ = x; };
    const auto put32 = [&](int32_t v) { std::memcpy(c, &v, 4); c += 4; };
    const auto rip = [&](std::initializer_list<uint8_t> op, uint64_t target, int after = 0) {
        put(op);
        put32(rel32(here() + 4 + after, target));
    };
    rip({0x80, 0x3D}, reinterpret_cast<uint64_t>(&cave->on), 1); // cmp byte [on], 0
    put({0x00});
    rip({0x0F, 0x84}, reinterpret_cast<uint64_t>(original));                // je original
    rip({0x48, 0x3B, 0x0D}, reinterpret_cast<uint64_t>(&cave->obj));        // cmp rcx, [obj]
    rip({0x0F, 0x85}, reinterpret_cast<uint64_t>(original));                // jne original
    put({0x83, 0xFA, 0x02});                                                // cmp edx, 2
    rip({0x0F, 0x84}, reinterpret_cast<uint64_t>(original));                // je original (prone itself is fine)
    put({0x48, 0x8B, 0x04, 0x24});                                          // mov rax, [rsp]
    rip({0x48, 0x89, 0x05}, reinterpret_cast<uint64_t>(&cave->last_return)); // mov [last_return], rax
    rip({0x89, 0x15}, reinterpret_cast<uint64_t>(&cave->last_stance));      // mov [last_stance], edx
    rip({0xFF, 0x05}, reinterpret_cast<uint64_t>(&cave->refused));          // inc dword [refused]
    put({0xC3});                                                            // ret
    if (c > original) {
        log("hold: skipped, the patch code does not fit");
        VirtualFree(cave, 0, MEM_RELEASE);
        return;
    }
    c = original;
    for (uint8_t x : kSetStanceCode)
        *c++ = x;
    rip({0xE9}, at + sizeof kSetStanceCode);
    if (!fits_rel32(at + 5, reinterpret_cast<uint64_t>(cave->code)) || !fits_rel32(here(), at + sizeof kSetStanceCode)) {
        log("hold: skipped, the memory found is too far from the game");
        VirtualFree(cave, 0, MEM_RELEASE);
        return;
    }
    FlushInstructionCache(GetCurrentProcess(), cave, sizeof(HoldCave));
    uint8_t jump[sizeof kSetStanceCode] = {0xE9, 0, 0, 0, 0, 0x90, 0x90, 0x90};
    const int32_t to_cave = rel32(at + 5, reinterpret_cast<uint64_t>(cave->code));
    std::memcpy(jump + 1, &to_cave, 4);
    if (!write_game_code(at, jump, sizeof jump)) {
        log("hold: could not write the hook (error %lu)", GetLastError());
        return;
    }
    std::memcpy(g_hold_jump, jump, sizeof jump);
    g_hold = cave;
    log("hold: hook in place at +0x%llX (only active while we are prone)", static_cast<unsigned long long>(kSetStanceRva));
}

void unhook_set_stance()
{
    if (!g_hold)
        return;
    g_hold->on = 0;
    restore_game_code(g_game + kSetStanceRva, g_hold_jump, kSetStanceCode, sizeof kSetStanceCode, "hold");
    g_hold = nullptr; // the page stays: a game thread may still be inside it
}

// Hold only while prone, and only for the player.
void step_hold(uint64_t a, uint64_t b)
{
    if (!g_hold)
        return;
    uint8_t* obj = g_prone ? player_motion_object(a, b) : nullptr;
    g_hold->obj = reinterpret_cast<uint64_t>(obj);
    g_hold->on = obj ? 1 : 0;
}

void disable_control(uint32_t input);

// ---- aim hooks: data shared with the three stubs (the stubs address these fields by fixed offset) ----
struct TreeProbe {
    uint64_t player;           // +0x00 the player's ped
    uint8_t unused08[0x58];    // +0x08
    uint32_t sel_index;        // +0x60 selector calls seen for the player
    uint32_t pad64;
    struct { uint64_t selector, request; } sel[4]; // +0x68 the last four (selector, request) pairs for the player
    uint64_t cur_selector;     // +0xA8 the player's aim selector
    uint64_t leaf;             // +0xB0 last tree walk result for it (0 = nothing)
    uint32_t walks;            // +0xB8
    uint8_t unusedbc[0x24];    // +0xBC
    uint64_t definition;       // +0xE0 our prone aim definition for long guns
    uint8_t unusede8[8];       // +0xE8
    uint64_t definition_short; // +0xF0 ... for handguns
    uint32_t handovers;        // +0xF8 times the walk stub answered with one of them
    uint32_t padfc;
    uint64_t request;          // +0x100 the player's aim request
    uint8_t pose_lock;         // +0x108 1 = keep the body pose the request has now
    uint8_t pad109[3];
    uint32_t pose_locks;       // +0x10C times the lock kept a pose
    uint64_t pose_table;       // +0x110 the rifle's prone pose table, given to a prone aim that has none (0 = off)
    uint32_t tables_given;     // +0x118 times it was given
    uint32_t pad11c;
    uint64_t aim_pose;         // +0x120 the rifle's prone body pose 5C7759F3, the pick's answer while going into aim
    uint32_t poses_given;      // +0x128 times it was given
    uint32_t pad12c;
    uint64_t given_to;         // +0x130 the controller we last gave the table (the rifle's own get no pose from us)
    uint8_t code[0x200];
};
static_assert(offsetof(TreeProbe, sel_index) == 0x60 && offsetof(TreeProbe, sel) == 0x68 && offsetof(TreeProbe, cur_selector) == 0xA8);
static_assert(offsetof(TreeProbe, leaf) == 0xB0 && offsetof(TreeProbe, walks) == 0xB8 && offsetof(TreeProbe, definition) == 0xE0);
static_assert(offsetof(TreeProbe, definition_short) == 0xF0 && offsetof(TreeProbe, handovers) == 0xF8);
static_assert(offsetof(TreeProbe, request) == 0x100 && offsetof(TreeProbe, pose_lock) == 0x108 && offsetof(TreeProbe, pose_locks) == 0x10C);
static_assert(offsetof(TreeProbe, pose_table) == 0x110 && offsetof(TreeProbe, tables_given) == 0x118);
static_assert(offsetof(TreeProbe, aim_pose) == 0x120 && offsetof(TreeProbe, poses_given) == 0x128 && offsetof(TreeProbe, given_to) == 0x130);
// Reload side lock. +0xF24870 (pose controller, request) re-picks the body pose every frame (+0x1EBAE0 returns it,
// +0x24AEB70 writes request+0x78; the controller keeps the current one at +0xA8). Prone reloads come as a left/right
// pair by camera yaw, so looking across mid-reload flipped him. At +0xF24E36, right after the pick, the current pose
// is kept while the lock is on.
constexpr uint64_t kPosePickSiteRva = 0xF24E36;
constexpr uint8_t kPosePickSiteCode[] = {0x49, 0x89, 0xC6, 0xC6, 0x87, 0xCF, 0x00, 0x00, 0x00, 0x01}; // mov r14, rax ; mov byte [rdi+0xCF], 1
bool g_pose_lock_hooked = false;
// Handgun body pose. Each change of aim state gets a new body pose controller (+0xF24870, controller, request). Its
// first check: no pose table at +0xA0 -> clear the request's body pose and leave. A prone handgun aim starts with no
// table (its prone leaf is misfiled in the game's data), so the body never turns after the camera and past about 87
// degrees right the aim wraps to the far end of its sweep. A stub at that check gives such a controller the rifle's
// prone pose table first (player's request in aim only); the controller then picks the rifle's prone body pose
// (5C7759F3, the pose the handgun's chest-down aim entry uses) and runs as for the rifle.
constexpr uint64_t kControllerCheckRva = 0xF248D0;
constexpr uint8_t kControllerCheckCode[] = {0x48, 0x83, 0xB9, 0xA0, 0x00, 0x00, 0x00, 0x00, 0x48, 0x89, 0xD6}; // cmp qword [rcx+0xA0], 0 ; mov rsi, rdx
bool g_table_hooked = false;
static_assert(offsetof(TreeProbe, definition_short) == 0xF0 && offsetof(TreeProbe, handovers) == 0xF8);
// Inside the tree query +0x42B9CA0, right after the walk (+0x42B9CEC); +0x42B9D93 is its "nothing found" exit.
constexpr uint64_t kWalkSiteRva = 0x42B9CEC, kWalkFailRva = 0x42B9D93;
constexpr uint8_t kWalkSiteCode[] = {0x48, 0x85, 0xC0, 0x0F, 0x84, 0x9E, 0x00, 0x00, 0x00}; // test rax, rax ; je +0x42B9D93
bool g_lookup_hooked = false;
static_assert(offsetof(TreeProbe, sel_index) == 0x60 && offsetof(TreeProbe, sel) == 0x68);
// +0xAE9890 (selector, ped, request) gathers 16 keys (weapon class, weapon state, stance...), and when they change
// asks the tree +0x42B9CA0 for its aim definition. A stub at its entry notes the player's selector and request.
constexpr uint64_t kSelectorRva = 0xAE9890;
constexpr uint8_t kSelectorCode[] = {0x41, 0x57, 0x41, 0x56, 0x56, 0x57, 0x53, 0x48, 0x81, 0xEC}; // push r15,r14,rsi,rdi,rbx ; sub rsp
TreeProbe* g_tree_probe = nullptr;
bool g_tree_hooked = false;

// the jumps we wrote at the three aim sites (E9 rel32, then nops up to the replaced length)
uint8_t g_jump_selector[7] = {0xE9, 0, 0, 0, 0, 0x90, 0x90};
uint8_t g_jump_walk[9] = {0xE9, 0, 0, 0, 0, 0x90, 0x90, 0x90, 0x90};
uint8_t g_jump_pose[10] = {0xE9, 0, 0, 0, 0, 0x90, 0x90, 0x90, 0x90, 0x90};
uint8_t g_jump_table[11] = {0xE9, 0, 0, 0, 0, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90};

void hook_tree_probe()
{
    static bool tried = false;
    if (tried || !g_game)
        return;
    tried = true;
    const uint64_t site_s = g_game + kSelectorRva, site_w = g_game + kWalkSiteRva, site_k = g_game + kPosePickSiteRva, fail = g_game + kWalkFailRva;
    if (std::memcmp(reinterpret_cast<const void*>(site_s), kSelectorCode, sizeof kSelectorCode) ||
        std::memcmp(reinterpret_cast<const void*>(site_w), kWalkSiteCode, sizeof kWalkSiteCode) ||
        std::memcmp(reinterpret_cast<const void*>(site_k), kPosePickSiteCode, sizeof kPosePickSiteCode)) {
        log("aim hooks: the game's code is not what this build expects, not placed (prone aim off)");
        return;
    }
    if (!g_tree_probe)
        g_tree_probe = reinterpret_cast<TreeProbe*>(alloc_cave_near_game());
    if (!g_tree_probe) {
        log("aim hooks: no memory near the game (prone aim off)");
        return;
    }
    TreeProbe* t = g_tree_probe;
    std::memset(t, 0, sizeof *t);
    uint8_t* w = t->code;
    const auto put = [&](std::initializer_list<uint8_t> bytes) { for (uint8_t v : bytes) *w++ = v; };
    const auto put64 = [&](uint64_t v) { std::memcpy(w, &v, 8); w += 8; };
    const auto jump_back = [&](uint64_t to) { *w++ = 0xE9; const int32_t r = rel32(reinterpret_cast<uint64_t>(w) + 4, to); std::memcpy(w, &r, 4); w += 4; };
    const uint64_t stub_s = reinterpret_cast<uint64_t>(w);
    put({0x49, 0xBB}); put64(reinterpret_cast<uint64_t>(t)); // mov r11, probe
    put({0x49, 0x3B, 0x13});                               // cmp rdx, [r11]     (rdx = ped)
    put({0x75, 0x18});                                     // jne skip
    put({0x41, 0x8B, 0x43, 0x60});                         // mov eax, [r11+0x60]
    put({0x41, 0xFF, 0x43, 0x60});                         // inc dword [r11+0x60]
    put({0x83, 0xE0, 0x03, 0xC1, 0xE0, 0x04});             // and eax, 3 ; shl eax, 4
    put({0x49, 0x89, 0x4C, 0x03, 0x68});                   // mov [r11+rax+0x68], rcx  (selector)
    put({0x4D, 0x89, 0x44, 0x03, 0x70});                   // mov [r11+rax+0x70], r8   (request)
    put({0x41, 0x57, 0x41, 0x56, 0x56, 0x57, 0x53});       // the replaced pushes
    jump_back(site_s + 7);
    const auto if_player_selector = [&](uint8_t skip) {
        put({0x49, 0xBB}); put64(reinterpret_cast<uint64_t>(t)); // mov r11, probe
        put({0x49, 0x3B, 0x9B, 0xA8, 0x00, 0x00, 0x00});       // cmp rbx, [r11+0xA8]   (rbx = selector)
        put({0x75, skip});                                     // jne skip
    };
    const uint64_t stub_w = reinterpret_cast<uint64_t>(w);
    // Walk found nothing for the player's aim (the tree has no prone branch): write our definition into the answer
    // (out1, in rsi) and leave through the "nothing found" exit. LongArms and ShortArms get their own.
    if_player_selector(0x55);
    put({0x49, 0x89, 0x83, 0xB0, 0x00, 0x00, 0x00});           // mov [r11+0xB0], rax   (the leaf, or 0)
    put({0x41, 0xFF, 0x83, 0xB8, 0x00, 0x00, 0x00});           // inc dword [r11+0xB8]
    put({0x48, 0x85, 0xC0, 0x75, 0x42});                       // test rax, rax ; jnz skip
    put({0x81, 0x7F, 0x10, 0x36, 0x2F, 0x1E, 0xB0});           // cmp dword [rdi+0x10], B01E2F36   (key 2 = aim; rdi = the keys)
    put({0x75, 0x39});                                         // jne skip
    put({0x4D, 0x8B, 0x93, 0xE0, 0x00, 0x00, 0x00});           // mov r10, [r11+0xE0]   (long gun definition)
    put({0x81, 0x7F, 0x0C, 0x93, 0x83, 0xA8, 0x2C});           // cmp dword [rdi+0x0C], 2CA88393   (key 1 = LongArms)
    put({0x74, 0x10});                                         // je have
    put({0x4D, 0x8B, 0x93, 0xF0, 0x00, 0x00, 0x00});           // mov r10, [r11+0xF0]   (handgun definition)
    put({0x81, 0x7F, 0x0C, 0x03, 0x23, 0xD0, 0x74});           // cmp dword [rdi+0x0C], 74D02303   (key 1 = ShortArms)
    put({0x75, 0x19});                                         // jne skip
    put({0x4D, 0x85, 0xD2, 0x74, 0x14});                       // have: test r10, r10 ; jz skip
    put({0x48, 0x85, 0xF6, 0x74, 0x0F});                       // test rsi, rsi ; jz skip
    put({0x4C, 0x89, 0x16});                                   // mov [rsi], r10   (the answer)
    put({0x41, 0xFF, 0x83, 0xF8, 0x00, 0x00, 0x00});           // inc dword [r11+0xF8]
    jump_back(fail);                                           // leave the function
    put({0x48, 0x85, 0xC0, 0x74, 0x05});                       // skip: test rax, rax ; jz +5
    jump_back(site_w + 9);
    jump_back(fail);
    // short forward jumps, patched once the target is known
    const auto jcc8 = [&](uint8_t op) { *w++ = op; *w++ = 0; return w - 1; };
    const auto land = [&](uint8_t* at) { *at = static_cast<uint8_t>(w - (at + 1)); };
    const uint64_t stub_k = reinterpret_cast<uint64_t>(w);
    put({0x49, 0xBB}); put64(reinterpret_cast<uint64_t>(t)); // mov r11, probe
    put({0x49, 0x3B, 0xB3, 0x00, 0x01, 0x00, 0x00});       // cmp rsi, [r11+0x100]   (rsi = the request)
    uint8_t* const k_other = jcc8(0x75);                   // jne done
    put({0x41, 0x80, 0xBB, 0x08, 0x01, 0x00, 0x00, 0x00}); // cmp byte [r11+0x108], 0   (reload side lock)
    uint8_t* const k_no_lock = jcc8(0x74);                 // je aim_pose
    put({0x4C, 0x8B, 0x97, 0xA8, 0x00, 0x00, 0x00});       // mov r10, [rdi+0xA8]   (the pose in use)
    put({0x4D, 0x85, 0xD2});                               // test r10, r10
    uint8_t* const k_none = jcc8(0x74);                    // jz aim_pose
    put({0x4C, 0x89, 0xD0});                               // mov rax, r10   (keep it)
    put({0x41, 0xFF, 0x83, 0x0C, 0x01, 0x00, 0x00});       // inc dword [r11+0x10C]
    uint8_t* const k_kept = jcc8(0xEB);                    // jmp done
    land(k_no_lock);
    land(k_none);
    // aim_pose: going into a prone aim, the pick answers with the rifle's prone body pose, the pose the handgun's aim
    // entry names (with the rifle's table the pick could choose another of its poses, and the aim then shows nothing)
    put({0x49, 0x3B, 0xBB, 0x30, 0x01, 0x00, 0x00});       // cmp rdi, [r11+0x130]   (a controller we gave the table)
    uint8_t* const k_theirs = jcc8(0x75);                  // jne done
    put({0x4D, 0x8B, 0x93, 0x20, 0x01, 0x00, 0x00});       // mov r10, [r11+0x120]
    put({0x4D, 0x85, 0xD2});                               // test r10, r10
    uint8_t* const k_off = jcc8(0x74);                     // jz done
    put({0x81, 0xBE, 0xE8, 0x00, 0x00, 0x00, 0x36, 0x2F, 0x1E, 0xB0}); // cmp dword [rsi+0xE8], B01E2F36   (state: aim)
    uint8_t* const k_aiming = jcc8(0x74);                  // je give
    put({0x81, 0xBE, 0xF0, 0x00, 0x00, 0x00, 0x36, 0x2F, 0x1E, 0xB0}); // cmp dword [rsi+0xF0], B01E2F36   (going into aim)
    uint8_t* const k_not_aim = jcc8(0x75);                 // jne done
    land(k_aiming);
    put({0x4C, 0x89, 0xD0});                               // give: mov rax, r10
    put({0x41, 0xFF, 0x83, 0x28, 0x01, 0x00, 0x00});       // inc dword [r11+0x128]
    land(k_other);
    land(k_theirs);
    land(k_kept);
    land(k_off);
    land(k_not_aim);
    put({0x49, 0x89, 0xC6});                               // done: mov r14, rax (replaced)
    put({0xC6, 0x87, 0xCF, 0x00, 0x00, 0x00, 0x01});       // mov byte [rdi+0xCF], 1 (replaced)
    jump_back(site_k + 10);
    const uint64_t site_c = g_game + kControllerCheckRva;
    const uint64_t stub_c = reinterpret_cast<uint64_t>(w);
    put({0x49, 0xBB}); put64(reinterpret_cast<uint64_t>(t));            // mov r11, probe
    put({0x49, 0x3B, 0x93, 0x00, 0x01, 0x00, 0x00});                    // cmp rdx, [r11+0x100]   (rdx = the request)
    uint8_t* const other = jcc8(0x75);                                  // jne original
    put({0x48, 0x83, 0xB9, 0xA0, 0x00, 0x00, 0x00, 0x00});              // cmp qword [rcx+0xA0], 0   (rcx = the controller)
    uint8_t* const has_table = jcc8(0x75);                              // jne original
    put({0x4D, 0x8B, 0x93, 0x10, 0x01, 0x00, 0x00});                    // mov r10, [r11+0x110]   (our table)
    put({0x4D, 0x85, 0xD2});                                            // test r10, r10
    uint8_t* const off = jcc8(0x74);                                    // jz original
    put({0x81, 0xBA, 0xE8, 0x00, 0x00, 0x00, 0x36, 0x2F, 0x1E, 0xB0});  // cmp dword [rdx+0xE8], B01E2F36   (state: aim)
    uint8_t* const aiming = jcc8(0x74);                                 // je give
    put({0x81, 0xBA, 0xF0, 0x00, 0x00, 0x00, 0x36, 0x2F, 0x1E, 0xB0});  // cmp dword [rdx+0xF0], B01E2F36   (going into aim)
    uint8_t* const not_aim = jcc8(0x75);                                // jne original
    land(aiming);
    put({0x4C, 0x89, 0x91, 0xA0, 0x00, 0x00, 0x00});                    // give: mov [rcx+0xA0], r10
    put({0x49, 0x89, 0x8B, 0x30, 0x01, 0x00, 0x00});                    // mov [r11+0x130], rcx   (remember the controller)
    put({0x41, 0xFF, 0x83, 0x18, 0x01, 0x00, 0x00});                    // inc dword [r11+0x118]
    land(other);
    land(has_table);
    land(off);
    land(not_aim);
    put({0x48, 0x83, 0xB9, 0xA0, 0x00, 0x00, 0x00, 0x00});              // original: cmp qword [rcx+0xA0], 0
    put({0x48, 0x89, 0xD6});                                            // mov rsi, rdx
    jump_back(site_c + 11);                                             // back before its je, flags as the game set them
    if (!fits_rel32(site_s + 5, stub_s) || !fits_rel32(site_w + 5, stub_w) || !fits_rel32(site_k + 5, stub_k)) {
        log("aim hooks: the memory found is too far from the game (prone aim off)");
        return;
    }
    FlushInstructionCache(GetCurrentProcess(), t, sizeof *t);
    uint8_t* const js = g_jump_selector;
    uint8_t* const jw = g_jump_walk;
    uint8_t* const jk = g_jump_pose;
    int32_t r = rel32(site_s + 5, stub_s);
    std::memcpy(js + 1, &r, 4);
    r = rel32(site_w + 5, stub_w);
    std::memcpy(jw + 1, &r, 4);
    r = rel32(site_k + 5, stub_k);
    std::memcpy(jk + 1, &r, 4);
    // selector first: the other two only act on what it noted
    g_tree_hooked = write_game_code(site_s, js, 7);
    g_lookup_hooked = g_tree_hooked && write_game_code(site_w, jw, 9);
    g_pose_lock_hooked = g_lookup_hooked && write_game_code(site_k, jk, 10);
    if (g_lookup_hooked && !std::memcmp(reinterpret_cast<const void*>(site_c), kControllerCheckCode, sizeof kControllerCheckCode) &&
        fits_rel32(site_c + 5, stub_c)) {
        r = rel32(site_c + 5, stub_c);
        std::memcpy(g_jump_table + 1, &r, 4);
        g_table_hooked = write_game_code(site_c, g_jump_table, sizeof g_jump_table);
    }
    if (!g_table_hooked)
        log("aim hooks: the handgun's body pose hook is not in place (the handgun aim stops partway to the right)");
    log("aim hooks: %s", g_pose_lock_hooked ? "in place" : g_lookup_hooked ? "in place but NO reload side lock" : "NOT in place (prone aim off)");
}

void unhook_tree_probe()
{
    if (g_table_hooked)
        restore_game_code(g_game + kControllerCheckRva, g_jump_table, kControllerCheckCode, sizeof g_jump_table, "aim hooks");
    g_table_hooked = false;
    if (g_pose_lock_hooked)
        restore_game_code(g_game + kPosePickSiteRva, g_jump_pose, kPosePickSiteCode, sizeof g_jump_pose, "aim hooks");
    if (g_lookup_hooked)
        restore_game_code(g_game + kWalkSiteRva, g_jump_walk, kWalkSiteCode, sizeof g_jump_walk, "aim hooks");
    if (g_tree_hooked)
        restore_game_code(g_game + kSelectorRva, g_jump_selector, kSelectorCode, sizeof g_jump_selector, "aim hooks");
    g_pose_lock_hooked = g_lookup_hooked = g_tree_hooked = false;
}

// Prone aim definitions, built from entries that exist in the game's data. Definition (0x30): {type, name, entry
// list, count/room, blend list, count}. Entry (0x38): {type, +8 pose id, +0xC/+0x14/+0x1C (set, item) intro / limits /
// extra, +0x28 pose (set, item), +0x30 sweep (set, item)}. Never freed: the engine keeps pointing at it.
uint64_t g_prone_definition = 0, g_prone_definition_short = 0;
// Type words: vtable addresses inside the game image (definition, entry).
constexpr uint64_t kAimDefinitionTypeRva = 0x634A698, kAimEntryTypeRva = 0x66A69C0;

void build_prone_definitions()
{
    if (g_prone_definition || !g_game)
        return;
    const uint64_t def_type = g_game + kAimDefinitionTypeRva, entry_type = g_game + kAimEntryTypeRva;
    // a type word is a vtable inside the game image; anything else means another build
    for (const uint64_t t : {def_type, entry_type}) {
        const uint64_t first = IsBadReadPtr(reinterpret_cast<void*>(t), 8) ? 0 : *reinterpret_cast<uint64_t*>(t);
        if (first < g_game + 0x1000 || first >= g_game + 0x5F40000) {
            static bool said = false;
            if (!said)
                log("prone definition: the game's types are not where this build expects them, not built");
            said = true;
            return;
        }
    }
    auto* mem = static_cast<uint8_t*>(VirtualAlloc(nullptr, 0x1000, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE));
    if (!mem)
        return;
    struct Pair { uint32_t set, item; };
    struct Entry { uint64_t type; uint32_t pose; Pair intro, limits, third; uint32_t pad; Pair pose_ref, sweep; };
    static_assert(sizeof(Entry) == 0x38 && offsetof(Entry, pose_ref) == 0x28 && offsetof(Entry, sweep) == 0x30 && offsetof(Entry, limits) == 0x14);
    // long gun: the two entries of the scoped prone sweep item (set F64EC6FE, item CD8E8EFD)
    auto* e = reinterpret_cast<Entry*>(mem + 0x200);
    e[0] = {entry_type, 0x5C7759F3, {0x30B75C70, 0x243C2D87}, {0xF64EC6FE, 0x81946E07}, {0, 0}, 0, {0xC686A03F, 0x5C7759F3}, {0xF64EC6FE, 0x12DC1F91}};
    e[1] = {entry_type, 0xA4B5F85D, {0x30B75C70, 0xED153FFB}, {0xF64EC6FE, 0x81946E07}, {0, 0}, 0, {0xC686A03F, 0xA4B5F85D}, {0xF64EC6FE, 0xD6373976}};
    // handgun: one entry only, so the engine takes it without scoring it against a body pose (the handgun has none in
    // prone: its pose leaf is misfiled in the game's data). Chest-down = the rifle's prone pose with the handgun
    // sweep of the scoped prone handgun item (6BFDB276 / E2F222A2); raised = the prone sweep item 8D985375 / D387377D.
    e[2] = {entry_type, 0x5C7759F3, {0x59D562E0, 0xCBBDF588}, {0xF64EC6FE, 0x81946E07}, {0, 0}, 0, {0xC686A03F, 0x5C7759F3}, {0x6BFDB276, 0x67CA466D}};
    auto* ptrs = reinterpret_cast<uint64_t*>(mem + 0x100);
    ptrs[0] = reinterpret_cast<uint64_t>(&e[0]);
    ptrs[1] = reinterpret_cast<uint64_t>(&e[1]);
    ptrs[2] = reinterpret_cast<uint64_t>(&e[2]);
    auto* def = reinterpret_cast<uint64_t*>(mem);
    def[0] = def_type;
    def[1] = 0x50524F4E;                             // a name of our own
    def[2] = reinterpret_cast<uint64_t>(&ptrs[0]);   // entries
    def[3] = 2 | (2 << 16);                          // count 2, room 2
    def[4] = 0;                                      // no blends: engine default
    def[5] = 0;
    def[8] = def_type;                               // the handgun's definition at +0x40
    def[9] = 0x50524F53;
    def[10] = reinterpret_cast<uint64_t>(&ptrs[2]);
    def[11] = 1 | (1 << 16);
    def[12] = 0;
    def[13] = 0;
    // e[2] is the handgun entry in use; e[3] chest-down and e[4] raised are the sources for the style key.
    e[3] = e[2];
    e[4] = {entry_type, 0xCDC8C228, {0x8D985375, 0xFA8FA4E3}, {0x8D985375, 0xD33AD1F6}, {0xAC9E7E35, 0x99EB4537}, 0, {0x3BEFED58, 0xCDC8C228},
            {0x8D985375, 0xFF1F07D7}};
    if (g_handgun_style == 1)
        e[2] = e[4];
    g_prone_definition = reinterpret_cast<uint64_t>(mem);
    g_prone_definition_short = reinterpret_cast<uint64_t>(mem + 0x40);
    log("prone definitions: built, long gun at %llX, handgun at %llX", static_cast<unsigned long long>(g_prone_definition),
        static_cast<unsigned long long>(g_prone_definition_short));
}

void step_prone_definitions()
{
    if (!g_tree_probe)
        return;
    const bool on = g_prone;
    if (on)
        build_prone_definitions();
    if (g_handgun_style_key) {
        g_handgun_style_key = false;
        g_handgun_style ^= 1;
        if (g_prone_definition) { // rewritten in place; takes effect at the next aim
            uint8_t* e = reinterpret_cast<uint8_t*>(g_prone_definition) + 0x200;
            std::memcpy(e + 2 * 0x38, e + (g_handgun_style ? 4 : 3) * 0x38, 0x38);
        }
        log_event("handgun prone aim: %s", g_handgun_style ? "raised on the side (the downed style, for behind cover)" : "chest-down");
    }
    const uint64_t def_long = on ? g_prone_definition : 0, def_short = on ? g_prone_definition_short : 0;
    if (g_tree_probe->definition != def_long || g_tree_probe->definition_short != def_short) {
        g_tree_probe->definition = def_long;
        g_tree_probe->definition_short = def_short;
        log_event("prone definitions: %s", def_long ? "in use (prone aim with a long gun or a handgun is answered with ours)" : "not in use");
    }
}

// While the aim request is in a reload state (AE2016C6 prone reload, 5DA46B68 plain), the pose picked for that state
// is held. A new state gets one fresh pick first (the prone reload passes through more than one).
// The player's aim request (motion object +0x1EB0), or null.
uint8_t* aim_request(uint8_t* obj)
{
    uint8_t* req = obj && !IsBadReadPtr(obj + 0x1EB0, 8) ? *reinterpret_cast<uint8_t**>(obj + 0x1EB0) : nullptr;
    return req && !IsBadReadPtr(req, 0x100) ? req : nullptr;
}

uint32_t weapon_state(uint8_t* req) { return req ? *reinterpret_cast<uint32_t*>(req + 0xE8) : 0; }

void step_reload_side_lock(uint64_t a, uint64_t b)
{
    if (!g_tree_probe)
        return;
    uint8_t* req = g_prone ? aim_request(player_motion_object(a, b)) : nullptr;
    static uint32_t lock_state = 0;
    static DWORD state_since = 0;
    if (!req) {
        g_tree_probe->pose_lock = 0;
        lock_state = 0;
        return;
    }
    g_tree_probe->request = reinterpret_cast<uint64_t>(req);
    const uint32_t state = weapon_state(req);
    const bool reload_state = state == 0xAE2016C6 || state == 0x5DA46B68;
    const DWORD now = GetTickCount();
    if (!reload_state) {
        if (g_tree_probe->pose_lock)
            log_event("reload side: free again (%u picks held)", g_tree_probe->pose_locks);
        g_tree_probe->pose_lock = 0;
        lock_state = 0;
        return;
    }
    if (state != lock_state) {
        g_tree_probe->pose_lock = 0;
        lock_state = state;
        state_since = now;
        return;
    }
    if (!g_tree_probe->pose_lock && now - state_since >= 120 && *reinterpret_cast<uint64_t*>(req + 0x78)) {
        g_tree_probe->pose_lock = 1;
        log_event("reload side: held (state %08X, pose %08X)", state, *reinterpret_cast<uint32_t*>(*reinterpret_cast<uint64_t*>(req + 0x78) + 8));
    }
}

// Places the aim hooks once, then keeps their view of the player, the definitions and the reload lock current.
// One line for each prone aim, 0.6 s after aim is pressed: what the engine is doing with it. For reports of aims
// that don't come up.
void report_prone_aim(uint64_t a, uint64_t b)
{
    if (!g_detailed_log)
        return;
    static bool was_held = false;
    static DWORD check_at = 0;
    static uint32_t handovers_at_press = 0, walks_at_press = 0;
    const bool held = g_prone && control(kIsControlPressed, kInputAim);
    const DWORD now = GetTickCount();
    if (held && !was_held) {
        check_at = now + 600;
        handovers_at_press = g_tree_probe->handovers;
        walks_at_press = g_tree_probe->walks;
    }
    was_held = held;
    if (!check_at || now < check_at)
        return;
    check_at = 0;
    if (!held)
        return;
    uint8_t* obj = player_motion_object(a, b);
    const auto* slots = obj ? reinterpret_cast<const uint32_t*>(obj + 0x14) : nullptr;
    log("prone aim: weapon state %08X, tree asked %u times, our definition given %u times, stance %u %u byte %u, refusals %s, selector %s",
        weapon_state(aim_request(obj)), g_tree_probe->walks - walks_at_press, g_tree_probe->handovers - handovers_at_press, slots ? slots[0] : 9,
        slots ? slots[1] : 9, obj ? obj[0x40] : 9, g_gate_on ? "off" : "ON", g_tree_probe->cur_selector ? "known" : "NOT known");
}

// Asked about many values that are not pointers at all (ids, counts), so it asks Windows about the memory instead of
// trying to read it: IsBadReadPtr reads and catches the fault, and vodka logs every such fault as an exception.
bool readable(uint64_t p, size_t n)
{
    if (p < 0x10000 || p > 0x7FFFFFFFFFFFull || (p & 7))
        return false;
    MEMORY_BASIC_INFORMATION mbi{};
    if (!VirtualQuery(reinterpret_cast<void*>(p), &mbi, sizeof mbi) || mbi.State != MEM_COMMIT || (mbi.Protect & (PAGE_GUARD | PAGE_NOACCESS)))
        return false;
    constexpr DWORD kReadable = PAGE_READONLY | PAGE_READWRITE | PAGE_WRITECOPY | PAGE_EXECUTE_READ | PAGE_EXECUTE_READWRITE | PAGE_EXECUTE_WRITECOPY;
    if (!(mbi.Protect & kReadable))
        return false;
    const uint64_t end = reinterpret_cast<uint64_t>(mbi.BaseAddress) + mbi.RegionSize;
    return p + n <= end || readable(end, p + n - end);
}

// In the rifle's prone pose set C686A03F: its pose table (type word game+0x634A508, id 99E25FB1) and its prone body
// pose (type word game+0x634CEF8, id 5C7759F3), in place in an array of the set or pointed to from one. Sets
// are registered at game+0x7C26480 (pointer; sorted 16-byte {id, set} entries at +0x128, 16-bit count at +0x130); the
// table sits in one of the arrays the set points to. About 16 ms, once.
uint64_t find_in_rifle_pose_set(uint64_t type_rva, uint32_t id)
{
    const uint64_t global = g_game + 0x7C26480;
    const uint64_t reg = readable(global, 8) ? *reinterpret_cast<uint64_t*>(global) : 0;
    if (!readable(reg + 0x128, 0x10))
        return 0;
    const uint64_t sets = *reinterpret_cast<uint64_t*>(reg + 0x128);
    const uint32_t count = *reinterpret_cast<uint16_t*>(reg + 0x130);
    if (!count || !readable(sets, count * 16ull))
        return 0;
    const auto is_table = [&](uint64_t p) {
        return readable(p, 0x10) && *reinterpret_cast<uint64_t*>(p) == g_game + type_rva && *reinterpret_cast<uint32_t*>(p + 8) == id;
    };
    for (uint32_t i = 0; i < count; ++i) {
        if (*reinterpret_cast<uint32_t*>(sets + i * 16ull) != 0xC686A03F)
            continue;
        const uint64_t set = *reinterpret_cast<uint64_t*>(sets + i * 16ull + 8);
        if (!readable(set, 0x400))
            return 0;
        for (uint64_t off = 0; off < 0x400; off += 8) {
            const uint64_t array = *reinterpret_cast<uint64_t*>(set + off);
            if (!readable(array, 8))
                continue;
            for (uint64_t k = 0; k < 4096; ++k) {
                const uint64_t at = array + k * 8;
                if ((at & 0xFFF) == 0 && !readable(at, 8))
                    break;
                if (is_table(at))
                    return at;
                const uint64_t q = *reinterpret_cast<uint64_t*>(at);
                if (q > 0x10000 && (q & 7) == 0 && is_table(q))
                    return q;
            }
        }
        return 0;
    }
    return 0;
}

void step_handgun_body_pose()
{
    static uint64_t table = 0, pose = 0;
    static bool looked = false;
    if (!g_table_hooked)
        return;
    if (!looked) {
        looked = true;
        table = find_in_rifle_pose_set(0x634A508, 0x99E25FB1);
        pose = find_in_rifle_pose_set(0x634CEF8, 0x5C7759F3);
        if (!table || !pose)
            table = pose = 0;
        log(table ? "handgun body pose: the rifle's prone pose table and pose found"
                  : "handgun body pose: the rifle's prone pose table or pose was NOT found (the handgun aim stops partway to the right)");
    }
    g_tree_probe->pose_table = g_prone ? table : 0;
    g_tree_probe->aim_pose = g_prone ? pose : 0;
    static uint32_t said = 0;
    if (g_tree_probe->tables_given != said) {
        said = g_tree_probe->tables_given;
        log_event("handgun body pose: given to a prone aim (%u times)", said);
    }
}

void step_tree_probe(uint64_t a, uint64_t b)
{
    hook_tree_probe();
    if (!g_tree_probe)
        return;
    g_tree_probe->player = reinterpret_cast<uint64_t>(player_ped_pointer(a, b));
    // every tick: the selector changes (weapon swaps, cutscenes), and a stale one means no prone aim
    if (g_tree_probe->sel_index)
        g_tree_probe->cur_selector = g_tree_probe->sel[(g_tree_probe->sel_index - 1) & 3].selector;
    step_prone_definitions();
    step_reload_side_lock(a, b);
    report_prone_aim(a, b);
    step_handgun_body_pose();
}

uint32_t speed_class_of(uint32_t state)
{
    if (state == kProneWalk || state == kCrouchWalk || state == kWalk)
        return 2;
    if (state == kProneRun || state == kCrouchRun || state == kRun)
        return 4;
    return 1;
}

// Write the stance into both slots and request the matching locomotion state, as the engine's own handler does.
bool game_stance(uint64_t a, uint64_t b, uint32_t stance, uint32_t state, float blend)
{
    uint8_t* ped = player_ped_pointer(a, b);
    uint8_t* obj = player_motion_object(a, b);
    const auto* code = reinterpret_cast<const uint8_t*>(g_game + kRequestLocomotionRva);
    if (!ped || !obj || std::memcmp(code, kRequestLocomotionCode, sizeof kRequestLocomotionCode) != 0) {
        log("stance: could not set stance %u (%s)", stance, !ped || !obj ? "no ped" : "+0x5C193F0 is not the expected code");
        return false;
    }
    auto* slots = reinterpret_cast<volatile uint32_t*>(obj + 0x14);
    slots[0] = stance;
    slots[1] = stance;
    reinterpret_cast<RequestLocomotion>(g_game + kRequestLocomotionRva)(ped, static_cast<int>(speed_class_of(state)), blend);
    return true;
}

uint32_t live_stance(const uint8_t* obj) { return reinterpret_cast<const uint32_t*>(obj + 0x14)[obj[0x40] & 1]; }

// ---- the engine's own aim in prone ----
// +0xC7B0A0 answers "may this ped use his weapon now" and refuses for prone in three places: prone being entered
// (+0xC7B0FD), prone (+0xC7B113), prone being left (+0xC7B128). All three must go: the "being entered" state lasts
// about six seconds after getting down. Each is a 6-byte jne to "return 0", replaced with nops.
struct RefusalJump {
    uint64_t rva;
    uint8_t code[6]; // jne -> return 0
};
constexpr RefusalJump kProneAimRefusals[] = {
    {0xC7B0FD, {0x0F, 0x85, 0x93, 0x01, 0x00, 0x00}},
    {0xC7B113, {0x0F, 0x85, 0x7D, 0x01, 0x00, 0x00}},
    {0xC7B128, {0x0F, 0x85, 0x68, 0x01, 0x00, 0x00}},
};
constexpr uint8_t kSixNops[] = {0x90, 0x90, 0x90, 0x90, 0x90, 0x90};
bool g_native_tried = false;

bool hook_prone_aim_refusal()
{
    if (!g_game)
        return false;
    for (const RefusalJump& j : kProneAimRefusals)
        if (std::memcmp(reinterpret_cast<const void*>(g_game + j.rva), j.code, sizeof j.code) != 0) {
            log("native aim: skipped, +0x%llX is not the expected code", static_cast<unsigned long long>(j.rva));
            return false;
        }
    // all three or none: a half-patched function would refuse the aim at random moments
    size_t done = 0;
    DWORD error = 0;
    for (const RefusalJump& j : kProneAimRefusals) {
        if (!write_game_code(g_game + j.rva, kSixNops, sizeof kSixNops)) {
            error = GetLastError(); // before the rollback writes overwrite it
            break;
        }
        ++done;
    }
    if (done == std::size(kProneAimRefusals))
        return true;
    for (size_t i = 0; i < done; ++i)
        write_game_code(g_game + kProneAimRefusals[i].rva, kProneAimRefusals[i].code, sizeof kProneAimRefusals[i].code);
    log("native aim: could not write +0x%llX (error %lu); the others were put back",
        static_cast<unsigned long long>(kProneAimRefusals[done].rva), error);
    return false;
}

void unhook_prone_aim_refusal()
{
    if (g_gate_on)
        for (const RefusalJump& j : kProneAimRefusals)
            restore_game_code(g_game + j.rva, kSixNops, j.code, sizeof j.code, "native aim");
    g_gate_on = false;
}

void step_gate()
{
    if (g_native_tried)
        return;
    g_native_tried = true;
    g_gate_on = hook_prone_aim_refusal();
    log("native aim in prone: %s", g_gate_on ? "on" : "could not be switched on");
}

void on_key(int vk)
{
    if (vk == g_keys[0].vk)
        g_handgun_style_key = true;
}

// ---- controls ----
float g_moving_speed = 0.4f; // m/s: above this a moving transition is used ([Advanced] WalkTransitionAbove)
float g_fast_speed = 3.0f;   // m/s on foot: a run; prone: a fast crawl ([Advanced] RunTransitionAbove)
bool g_duck_was_down = false;

// While prone the engine may not report crouch, so the physical key or pad button behind it is learned from taps the
// engine does see, and read directly while prone. Works with any binding, keyboard or controller.
struct XState {
    DWORD packet;
    WORD buttons;
    BYTE lt, rt;
    SHORT lx, ly, rx, ry;
};
using XInputGetStateFn = DWORD(WINAPI*)(DWORD, XState*);
XInputGetStateFn g_xinput = nullptr;
bool g_xinput_tried = false;
uint8_t g_key_age[256];   // ticks since each key went down (255 = not down)
uint8_t g_pad_age[4][16]; // same for each XInput button
bool g_ages_ready = false;
int g_crouch_vk = 0;                      // learned keyboard key
int g_crouch_pad = -1, g_crouch_bit = -1; // learned pad button
bool g_raw_was_down = false;

// The pads are read the way the game gets them: through vodka's own SDL3 (any controller vodka opened, Xbox or
// PlayStation, however it is connected), with XInput as the fallback when SDL3 has no pad. The state is given in
// XInput's layout either way.
using SdlGetGamepadsFn = uint32_t* (*)(int*);
using SdlGetGamepadFromIdFn = void* (*)(uint32_t);
using SdlGetGamepadButtonFn = bool (*)(void*, int);
using SdlGetGamepadAxisFn = int16_t (*)(void*, int);
using SdlFreeFn = void (*)(void*);
SdlGetGamepadsFn g_sdl_gamepads = nullptr;
SdlGetGamepadFromIdFn g_sdl_from_id = nullptr;
SdlGetGamepadButtonFn g_sdl_button = nullptr;
SdlGetGamepadAxisFn g_sdl_axis = nullptr;
SdlFreeFn g_sdl_free = nullptr;
uint32_t g_sdl_ids[4] = {};
int g_sdl_count = 0;
DWORD g_sdl_listed_at = 0;
uint32_t g_virtual_id = 0; // our own virtual controller (the shot on a controller), never read as a real pad

void load_pad_readers()
{
    if (g_xinput_tried)
        return;
    g_xinput_tried = true;
    if (HMODULE sdl = GetModuleHandleA("SDL3.dll")) {
        auto get = [sdl](const char* name) { return reinterpret_cast<void*>(GetProcAddress(sdl, name)); };
        g_sdl_gamepads = reinterpret_cast<SdlGetGamepadsFn>(get("SDL_GetGamepads"));
        g_sdl_from_id = reinterpret_cast<SdlGetGamepadFromIdFn>(get("SDL_GetGamepadFromID"));
        g_sdl_button = reinterpret_cast<SdlGetGamepadButtonFn>(get("SDL_GetGamepadButton"));
        g_sdl_axis = reinterpret_cast<SdlGetGamepadAxisFn>(get("SDL_GetGamepadAxis"));
        g_sdl_free = reinterpret_cast<SdlFreeFn>(get("SDL_free"));
        if (!g_sdl_gamepads || !g_sdl_from_id || !g_sdl_button || !g_sdl_axis || !g_sdl_free)
            g_sdl_gamepads = nullptr;
    }
    HMODULE m = LoadLibraryA("xinput1_4.dll");
    if (!m)
        m = LoadLibraryA("xinput1_3.dll");
    if (m)
        g_xinput = reinterpret_cast<XInputGetStateFn>(reinterpret_cast<void*>(GetProcAddress(m, "XInputGetState")));
    log("raw input: vodka's SDL3 %s, xinput %s", g_sdl_gamepads ? "found" : "not found",
        g_xinput ? "found" : "not found");
}

// The pads SDL3 has, listed again once a second (a pad can come and go); a pad is looked up by its id on every
// read, so a pad that went away is simply not found.
void list_sdl_pads()
{
    const DWORD now = GetTickCount();
    if (!g_sdl_gamepads || (g_sdl_listed_at && now - g_sdl_listed_at < 1000))
        return;
    g_sdl_listed_at = now;
    int count = 0;
    uint32_t* ids = g_sdl_gamepads(&count);
    g_sdl_count = 0;
    for (int i = 0; ids && i < count && g_sdl_count < 4; ++i)
        if (ids[i] != g_virtual_id)
            g_sdl_ids[g_sdl_count++] = ids[i];
    if (ids)
        g_sdl_free(ids);
}

bool read_sdl_pad(int pad, XState& out)
{
    if (pad >= g_sdl_count)
        return false;
    void* gamepad = g_sdl_from_id(g_sdl_ids[pad]);
    if (!gamepad)
        return false;
    // SDL_GamepadButton order: south, east, west, north, back, guide, start, left stick, right stick, left shoulder,
    // right shoulder, d-pad up, down, left, right
    static constexpr WORD kBits[15] = {0x1000, 0x2000, 0x4000, 0x8000, 0x0020, 0, 0x0010, 0x0040,
                                       0x0080, 0x0100, 0x0200, 0x0001, 0x0002, 0x0004, 0x0008};
    out = {};
    for (int button = 0; button < 15; ++button)
        if (kBits[button] && g_sdl_button(gamepad, button))
            out.buttons |= kBits[button];
    auto trigger = [&](int axis) { return static_cast<BYTE>(std::max<int>(0, g_sdl_axis(gamepad, axis)) * 255 / 32767); };
    out.lt = trigger(4); // SDL_GAMEPAD_AXIS_LEFT_TRIGGER
    out.rt = trigger(5); // SDL_GAMEPAD_AXIS_RIGHT_TRIGGER
    return true;
}

// Pad 0 to 3 in XInput's layout; false when there is no such pad.
bool read_pad(int pad, XState& out)
{
    load_pad_readers();
    list_sdl_pads();
    if (g_sdl_count > 0)
        return read_sdl_pad(pad, out);
    out = {};
    return g_xinput && g_xinput(static_cast<DWORD>(pad), &out) == 0;
}

WORD pad_buttons(int pad)
{
    XState x{};
    return read_pad(pad, x) ? x.buttons : 0;
}

uint8_t next_age(uint8_t age, bool down)
{
    if (!down)
        return 255;
    if (age == 255)
        return 0;
    return age < 254 ? static_cast<uint8_t>(age + 1) : 254;
}

void age_raw_inputs()
{
    if (!g_ages_ready) {
        std::memset(g_key_age, 255, sizeof g_key_age);
        std::memset(g_pad_age, 255, sizeof g_pad_age);
        g_ages_ready = true;
    }
    for (int vk = 1; vk < 256; ++vk) {
        if (vk == VK_SHIFT || vk == VK_CONTROL || vk == VK_MENU)
            continue; // the left/right versions are tracked instead
        g_key_age[vk] = next_age(g_key_age[vk], (GetAsyncKeyState(vk) & 0x8000) != 0);
    }
    for (int pad = 0; pad < 4; ++pad) {
        const WORD btn = pad_buttons(pad);
        for (int bit = 0; bit < 16; ++bit)
            g_pad_age[pad][bit] = next_age(g_pad_age[pad][bit], ((btn >> bit) & 1) != 0);
    }
}

// Called on a crouch tap the game saw: the key or button that went down in the last few ticks is crouch.
void learn_crouch_key()
{
    constexpr uint8_t kFresh = 4;
    int vk = 0, pad = -1, bit = -1, best = 255;
    for (int k = 1; k < 256; ++k)
        if (g_key_age[k] <= kFresh && g_key_age[k] < best && k != VK_LBUTTON && k != VK_RBUTTON)
            vk = k, best = g_key_age[k];
    for (int p = 0; p < 4; ++p)
        for (int b = 0; b < 16; ++b)
            if (g_pad_age[p][b] <= kFresh && g_pad_age[p][b] < best)
                vk = 0, pad = p, bit = b, best = g_pad_age[p][b];
    if (vk && vk != g_crouch_vk) {
        g_crouch_vk = vk;
        log_event("raw input: crouch is keyboard key 0x%02X", vk);
    } else if (pad >= 0 && (pad != g_crouch_pad || bit != g_crouch_bit)) {
        g_crouch_pad = pad;
        g_crouch_bit = bit;
        log_event("raw input: crouch is pad %d button bit %d", pad, bit);
    } else if (!vk && pad < 0) {
        static bool said = false; // the game can see the tap well after the key went down; harmless
        if (!std::exchange(said, true))
            log_event("raw input: crouch tap seen but no fresh key or pad button found (said once)");
    }
}

bool raw_crouch_down()
{
    bool down = false;
    if (g_crouch_vk)
        down |= g_key_age[g_crouch_vk] != 255;
    if (g_crouch_pad >= 0)
        down |= g_pad_age[g_crouch_pad][g_crouch_bit] != 255;
    return down;
}

bool ped_flag2(uint64_t native, uint64_t a, uint64_t b)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    return call(native, c) && c.return_bool();
}

bool control(uint64_t native, uint32_t input)
{
    vise::NativeCall c{};
    c.push_i32(0);
    c.push_u32(input);
    return call(native, c) && c.return_bool();
}

void disable_control(uint32_t input)
{
    vise::NativeCall c{};
    c.push_i32(0);
    c.push_u32(input);
    c.push_bool(true);
    call(kDisableControl, c);
}

// ---- around the engine's prone aim ----
constexpr uint32_t kInputAttack = 0x07CE1E61; // joaat("INPUT_ATTACK")
// No melee while prone: on keyboard R is also melee, and with a full magazine a reload press became a kick that stood
// him up.
constexpr uint32_t kMeleeInputs[] = {0xB2F377E8,  // INPUT_MELEE_ATTACK
                                     0x215BD5F2,  // INPUT_MELEE_ATTACK_LIGHT
                                     0x72C288E6,  // INPUT_MELEE_ATTACK_HEAVY
                                     0xB5EEEFB7,  // INPUT_MELEE_BLOCK
                                     0x2277FAE9,  // INPUT_MELEE_GRAPPLE
                                     0xADEAF48C,  // INPUT_MELEE_GRAPPLE_ATTACK
                                     0xFEDBB790}; // INPUT_SHOVE
constexpr uint64_t kIsPedShooting = 0x32F80E5ECB9E97D7ull;   // ped(2) -> bool

bool ped_flag(uint64_t native, uint64_t a, uint64_t b)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    return call(native, c) && c.return_bool();
}

// Fire without aim uses weapon state 685AA5CD, which has no prone poses (he looks like he stands up), so in prone
// every shot goes through the aim.
constexpr uint64_t kSetControlNextFrame = 0x045C4FA1175DA798ull; // i32 pad, u32 control joaat, f32 value -> bool

void press_control_next_frame(uint32_t input)
{
    vise::NativeCall c{};
    c.push_i32(0);
    c.push_u32(input);
    c.push_f32(1.0f);
    call(kSetControlNextFrame, c);
}

// Settle the stance record once the get-down is over. Until then one slot still holds the stance he came from, and a
// reload in that window picks the standing reload.
void step_prone_settle(uint64_t a, uint64_t b)
{
    if (!g_prone || g_job.on)
        return;
    uint8_t* obj = player_motion_object(a, b);
    if (!obj)
        return;
    auto* slots = reinterpret_cast<uint32_t*>(obj + 0x14);
    // the engine's own settled record is 2, 2, slot byte 0; leaving the byte at 1 ("being entered") raises the camera
    if (slots[0] == 2 && slots[1] == 2 && obj[0x40] == 0)
        return;
    if (slots[0] != 2 && slots[1] != 2)
        return;
    slots[0] = 2;
    slots[1] = 2;
    obj[0x40] = 0;
}

// Click without aim in prone. The engine must never see that click: it enters 685AA5CD at once (handgun body pose
// DE15344B flashes) and the real aim state B01E2F36 only comes 0.3-0.6 s later. So attack stays disabled; the click is
// read from the mouse or the pad's right trigger directly, aim is pressed for him, and the shot is given once the aim
// state has been on for g_shot_delay_ms. Injected attack (SET_CONTROL_VALUE_NEXT_FRAME) registers but never fires the weapon;
// only a real button press does, so on mouse the press is a SendInput click.
bool g_mouse_held_by_us = false; // our SendInput left button is down
DWORD g_mouse_up_at = 0;

void mouse_button(bool down)
{
    INPUT in{};
    in.type = INPUT_MOUSE;
    in.mi.dwFlags = down ? MOUSEEVENTF_LEFTDOWN : MOUSEEVENTF_LEFTUP;
    SendInput(1, &in, sizeof in);
    g_mouse_held_by_us = down;
}

bool game_in_front()
{
    DWORD owner = 0;
    GetWindowThreadProcessId(GetForegroundWindow(), &owner);
    return owner == GetCurrentProcessId();
}

// On a controller the shot is a short right-trigger press on a small virtual controller attached to vodka's SDL3, the
// way VISE's vise-mnk feeds the game (SDL_AttachVirtualJoystick); vodka reads it beside the real pad, so the game stays
// on the controller. A mouse click there would switch the game to mouse and keyboard and be used up by the switch.
// The layout of SDL_VirtualJoystickDesc follows VISE's sdl3_bridge.hpp (MIT).
struct SdlVirtualJoystickDesc {
    uint32_t version = sizeof(SdlVirtualJoystickDesc);
    uint16_t type = 1; // SDL_JOYSTICK_TYPE_GAMEPAD
    uint16_t padding = 0;
    uint16_t vendor_id = 0x045E, product_id = 0x028E;
    uint16_t naxes = 6, nbuttons = 15, nballs = 0, nhats = 0, ntouchpads = 0, nsensors = 0;
    uint16_t padding2[2] = {};
    uint32_t button_mask = 0, axis_mask = 0;
    const char* name = "Prone Restored shot";
    const void* touchpads = nullptr;
    const void* sensors = nullptr;
    void* userdata = nullptr;
    void* callbacks[8] = {}; // update, set_player_index, rumble, rumble_triggers, set_led, send_effect, sensors, cleanup
};
static_assert(sizeof(SdlVirtualJoystickDesc) == 136, "SDL_VirtualJoystickDesc, SDL3 x64");

constexpr int kSdlRightTrigger = 5;           // SDL_GAMEPAD_AXIS_RIGHT_TRIGGER
constexpr int16_t kVirtualTriggerUp = -32768; // a virtual trigger runs -32768..32767, read as 0..32767
constexpr int16_t kVirtualTriggerDown = 32767;
void* g_virtual_pad = nullptr;
bool g_virtual_failed = false; // attaching failed once: controller shots fall back to the mouse click
bool g_virtual_trigger_down = false;
DWORD g_virtual_up_at = 0;

using SdlWasInitFn = uint32_t (*)(uint32_t);
using SdlAttachVirtualFn = uint32_t (*)(const SdlVirtualJoystickDesc*);
using SdlDetachVirtualFn = bool (*)(uint32_t);
using SdlOpenJoystickFn = void* (*)(uint32_t);
using SdlCloseJoystickFn = void (*)(void*);
using SdlSetVirtualAxisFn = bool (*)(void*, int, int16_t);

template <typename Fn>
Fn sdl_function(const char* name)
{
    HMODULE sdl = GetModuleHandleA("SDL3.dll");
    return sdl ? reinterpret_cast<Fn>(reinterpret_cast<void*>(GetProcAddress(sdl, name))) : nullptr;
}

bool virtual_pad_ready()
{
    if (g_virtual_pad || g_virtual_failed)
        return g_virtual_pad != nullptr;
    g_virtual_failed = true;
    const auto was_init = sdl_function<SdlWasInitFn>("SDL_WasInit");
    const auto attach = sdl_function<SdlAttachVirtualFn>("SDL_AttachVirtualJoystick");
    const auto open = sdl_function<SdlOpenJoystickFn>("SDL_OpenJoystick");
    const auto detach = sdl_function<SdlDetachVirtualFn>("SDL_DetachVirtualJoystick");
    if (!was_init || !attach || !open || !detach || !(was_init(0x2000) & 0x2000)) { // SDL_INIT_GAMEPAD
        log("controller shot: vodka's SDL3 has no virtual controllers here, a controller shot is a mouse click");
        return false;
    }
    const SdlVirtualJoystickDesc desc{};
    const uint32_t id = attach(&desc);
    void* pad = id ? open(id) : nullptr;
    if (!pad) {
        if (id)
            detach(id);
        log("controller shot: the virtual controller could not be attached, a controller shot is a mouse click");
        return false;
    }
    g_virtual_id = id;
    g_virtual_pad = pad;
    g_virtual_failed = false;
    // a new virtual trigger sits at 0, which reads as half pressed: both triggers start released
    if (const auto set_axis = sdl_function<SdlSetVirtualAxisFn>("SDL_SetJoystickVirtualAxis")) {
        set_axis(pad, kSdlRightTrigger - 1, kVirtualTriggerUp); // SDL_GAMEPAD_AXIS_LEFT_TRIGGER
        set_axis(pad, kSdlRightTrigger, kVirtualTriggerUp);
    }
    g_sdl_listed_at = 0; // list the real pads again without ours
    log_event("controller shot: virtual controller attached for shots");
    return true;
}

void virtual_trigger(bool down)
{
    if (const auto set_axis = sdl_function<SdlSetVirtualAxisFn>("SDL_SetJoystickVirtualAxis"); g_virtual_pad && set_axis)
        set_axis(g_virtual_pad, kSdlRightTrigger, down ? kVirtualTriggerDown : kVirtualTriggerUp);
    g_virtual_trigger_down = down;
}

void detach_virtual_pad()
{
    if (!g_virtual_pad)
        return;
    if (g_virtual_trigger_down)
        virtual_trigger(false);
    if (const auto close = sdl_function<SdlCloseJoystickFn>("SDL_CloseJoystick"))
        close(g_virtual_pad);
    if (const auto detach = sdl_function<SdlDetachVirtualFn>("SDL_DetachVirtualJoystick"))
        detach(g_virtual_id);
    g_virtual_pad = nullptr;
    g_virtual_id = 0;
}

enum class FireSource { kNone, kMouse, kPad };

// The mouse counts only while the game window is in front (a click elsewhere is no shot); the pad counts always, as the
// game reads it even when its window is not in front.
FireSource raw_fire_down()
{
    if (game_in_front() && !g_mouse_held_by_us && GetTickCount() - g_mouse_up_at > 60 &&
        (GetAsyncKeyState(VK_LBUTTON) & 0x8000))
        return FireSource::kMouse;
    for (int pad = 0; pad < 4; ++pad) {
        XState x{};
        if (read_pad(pad, x) && x.rt > 40)
            return FireSource::kPad;
    }
    return FireSource::kNone;
}

DWORD g_shot_delay_ms = 150; // [Advanced] ShotDelay: wait after the aim state is on before the shot

void step_prone_fire_aims(uint64_t a, uint64_t b)
{
    // the shot lands ~0.3 s after the click: aim state ~50 ms, this wait, then the press
    static DWORD keep_until = 0, aim_since = 0;
    static bool pending = false, was_on = false;
    if (g_mouse_held_by_us && (GetTickCount() >= g_mouse_up_at || !game_in_front()))
        mouse_button(false);
    if (g_virtual_trigger_down && GetTickCount() >= g_virtual_up_at)
        virtual_trigger(false);
    if (!g_prone || g_job.on) {
        keep_until = 0;
        aim_since = 0;
        pending = false;
        return;
    }
    const bool aim_held = control(kIsControlPressed, kInputAim);
    const DWORD now = GetTickCount();
    if (aim_held && now >= keep_until) { // aiming himself
        pending = false;
        was_on = false;
        aim_since = 0;
        return;
    }
    const uint32_t state = weapon_state(aim_request(player_motion_object(a, b)));
    if (state == 0xB01E2F36) {
        if (!aim_since)
            aim_since = now;
    } else {
        aim_since = 0;
    }
    const bool ready = aim_since && now - aim_since >= g_shot_delay_ms;
    if (!ready)
        disable_control(kInputAttack);
    const FireSource source = raw_fire_down();
    const bool fire_down = source != FireSource::kNone;
    // A click is owed one shot until IS_PED_SHOOTING (or kClickKeptMs): the engine refuses a shot while the gun is
    // still swinging onto the crosshair, so one early press is not enough when he aims behind him.
    constexpr DWORD kClickKeptMs = 2500;
    static DWORD pending_since = 0;
    static bool fire_was_down = false, pending_from_pad = false;
    if (fire_down && !fire_was_down) {
        pending = true;
        pending_since = now;
        pending_from_pad = source == FireSource::kPad;
    }
    fire_was_down = fire_down;
    if (pending && (ped_flag(kIsPedShooting, a, b) || now - pending_since > kClickKeptMs))
        pending = false;
    if (fire_down || pending)
        keep_until = now + 900;
    if (now >= keep_until) {
        if (was_on)
            log_event("fire aims: aim let go");
        pending = false;
        was_on = false;
        return;
    }
    if (!was_on)
        log_event("fire aims: fire without aim in prone, aiming for the player");
    was_on = true;
    press_control_next_frame(kInputAim);
    // a short press that ended while the aim came up: a real press (70 ms) every 160 ms until the shot goes, on the
    // device it came from
    constexpr DWORD kMouseDownMs = 70, kMouseEveryMs = 160;
    static DWORD pulse_at = 0;
    if (!pending || !ready || fire_down || now < pulse_at)
        return;
    if (pending_from_pad && virtual_pad_ready()) {
        if (!g_virtual_trigger_down) {
            virtual_trigger(true);
            g_virtual_up_at = now + kMouseDownMs;
            pulse_at = now + kMouseEveryMs;
        }
        return;
    }
    if (!g_mouse_held_by_us && game_in_front()) { // never a click into another window
        mouse_button(true);
        g_mouse_up_at = now + kMouseDownMs;
        pulse_at = now + kMouseEveryMs;
    }
}

constexpr uint32_t kInputSprint = 0x8FFC75D6;                     // joaat("INPUT_SPRINT")
constexpr uint64_t kSetPedMaxMoveBlendRatio = 0xBD882D146BFE0D2Dull;   // ped(2), f32; stays until cleared
constexpr uint64_t kClearPedMaxMoveBlendRatio = 0x213B0A1D34B279B2ull; // ped(2)
bool g_speed_capped = true; // true at load: a cap left by an earlier copy of the mod is cleared once

void cap_player_speed(uint64_t a, uint64_t b, float blend_ratio)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    c.push_f32(blend_ratio);
    call(kSetPedMaxMoveBlendRatio, c);
    g_speed_capped = true;
}

void clear_player_speed_cap(uint64_t a, uint64_t b)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    call(kClearPedMaxMoveBlendRatio, c);
    g_speed_capped = false;
}

// Max move blend ratio while a transition clip plays (0 still, 1 walk, 2 run): the speed the clip ends in. Without it
// he keeps his run or sprint speed under the clip and slides.
float speed_for_state(uint32_t state)
{
    // crouch get-ups still slid at the full limits; scaled by the clip's own rate
    if (state == kCrouchRun)
        return 2.0f * g_job.rate;
    if (state == kCrouchWalk)
        return 1.0f * g_job.rate;
    if (state == kRun || state == kProneRun)
        return 2.0f;
    if (state == kWalk || state == kProneWalk)
        return 1.0f;
    return 0.0f;
}

void step_prone_guard(uint64_t a, uint64_t b)
{
    const bool in_clip = g_job.on && g_job.after == After::kState;
    // Run button: one press runs (in prone the fast crawl), a second sprints, which in prone only slides him; so the
    // ratio is held at 2 while prone. The cap persists until cleared, so it is cleared as soon as neither applies.
    if (in_clip) {
        disable_control(kInputSprint);
        cap_player_speed(a, b, speed_for_state(g_job.state));
    } else if (g_prone) {
        cap_player_speed(a, b, 2.0f);
    } else if (g_speed_capped) {
        clear_player_speed_cap(a, b);
    }
    if (!g_prone)
        return;
    for (uint32_t input : kMeleeInputs)
        disable_control(input);
}

float speed_of(uint64_t a, uint64_t b)
{
    vise::NativeCall c{};
    c.push_u64(a);
    c.push_u64(b);
    return call(kEntitySpeed, c) ? c.return_f32() : 0.0f;
}

bool can_go_prone(uint64_t a, uint64_t b)
{
    vise::NativeCall v{};
    v.push_u64(a);
    v.push_u64(b);
    v.push_bool(false);
    const bool in_vehicle = call(kInVehicle, v) && v.return_bool();
    return !in_vehicle && !ped_flag2(kIsSwimming, a, b) && !ped_flag2(kIsFalling, a, b) &&
           !ped_flag2(kIsRagdoll, a, b);
}

void start_to_state(const Clip& clip, uint32_t state, float blend_in, float rate)
{
    start_job(clip, kHoldLastFrame, After::kState, kAtStart, blend_in, rate);
    g_job.state = state;
}

void go_prone(uint64_t a, uint64_t b, bool ducking)
{
    const float v = speed_of(a, b);
    log_event("controls: going prone, speed %.2f, from crouch %d", v, ducking ? 1 : 0);
    if (v >= g_fast_speed)
        start_to_state(kRunToProne, kProneRun, 0.0f, g_speeds.down_running);
    else if (v >= g_moving_speed)
        start_to_state(ducking ? kCrouchWalkToProne : kWalkToProne, kProneWalk, 0.0f, g_speeds.down_walking);
    else
        start_to_state(ducking ? kCrouchToProne : kOnFootToProne, kProneIdle, 0.0f, g_speeds.down_still);
    g_prone = true;
}

constexpr float kUpBlend = 0.0f; // any blend-in lets the target pose show for a frame first

// Crouch gets up into a crouch, jump onto the feet. The clip follows how he moves, so a crawl comes
// up into a walk without stopping.
constexpr uint64_t kIsPedRunning = 0xE890D75D3AD79003ull;   // ped(2) -> bool
constexpr uint64_t kIsPedSprinting = 0xD3F03E97A81BA832ull; // ped(2) -> bool

void come_up(uint64_t a, uint64_t b, bool to_standing)
{
    const float v = speed_of(a, b);
    // crawl and fast crawl both move at ~1 m/s; IS_PED_RUNNING tells them apart
    const bool running = ped_flag(kIsPedRunning, a, b), sprinting = ped_flag(kIsPedSprinting, a, b);
    const bool fast = running || sprinting || v >= 1.2f;
    log_event("controls: getting up from prone to %s, speed %.2f, running %d, sprinting %d", to_standing ? "standing" : "crouch", v,
        running ? 1 : 0, sprinting ? 1 : 0);
    dict_loaded(joaat(to_standing ? kProneToOnFoot.dict : kProneToCrouch.dict)); // ready in case movement is let go
    if (to_standing) {
        if (fast)
            start_to_state(kProneRunToRun, kRun, kUpBlend, g_speeds.up_running);
        else if (v >= g_moving_speed * 0.5f)
            start_to_state(kProneWalkToWalk, kWalk, kUpBlend, g_speeds.up_walking);
        else
            start_to_state(kProneToOnFoot, kIdle, kUpBlend, g_speeds.up_still);
    } else if (fast) {
        start_to_state(kProneRunToCrouch, kCrouchRun, kUpBlend, g_speeds.up_running);
    } else if (v >= g_moving_speed * 0.5f) {
        start_to_state(kProneWalkToCrouch, kCrouchWalk, kUpBlend, g_speeds.up_walking);
    } else {
        start_to_state(kProneToCrouch, kCrouchIdle, kUpBlend, g_speeds.up_still);
    }
    g_prone = false;
}

uint32_t g_prev_stance = 0; // stance one tick ago (going prone from a crouch picks the crouch clip)

uint32_t player_stance(uint64_t a, uint64_t b)
{
    const uint8_t* obj = player_motion_object(a, b);
    return obj ? live_stance(obj) : 0;
}

void step_controls()
{
    uint64_t a = 0, b = 0;
    if (!player_ped(a, b)) {
        if (g_rest_prompt)
            g_rest_prompt->allow = 0;
        return;
    }
    const uint32_t stance_before = g_prev_stance;
    g_prev_stance = player_stance(a, b);
    age_raw_inputs();
    const bool duck_down = control(kIsControlPressed, kInputDuck);
    const bool game_tap = duck_down && !g_duck_was_down; // our own edge, in case JUST_PRESSED does not fire
    g_duck_was_down = duck_down;
    if (game_tap && !g_prone)
        learn_crouch_key();
    // while prone the game may not see crouch, so the learned key is read directly
    const bool raw_down = raw_crouch_down();
    const bool raw_tap = raw_down && !g_raw_was_down;
    g_raw_was_down = raw_down;
    const bool tap = game_tap || (g_prone && raw_tap);
    if (g_rest_prompt)
        g_rest_prompt->allow = !g_prone && !g_job.on && can_go_prone(a, b);
    if (crouch_hold_completed() && !g_prone && !g_job.on && can_go_prone(a, b)) {
        log_event("controls: crouch held, going prone");
        go_prone(a, b, stance_before == 1);
    }
    if (g_prone && !g_job.on) {
        // our get-up inputs first; only then is a stance change taken as the engine ending prone (ragdoll, fall, water)
        if (control(kIsControlJustPressed, kInputJump)) {
            come_up(a, b, true);
            return;
        }
        if (tap) {
            come_up(a, b, false);
            return;
        }
        if (!can_go_prone(a, b) || g_prev_stance != 2) {
            g_prone = false;
            log_event("controls: the game ended prone (ragdoll, fall, water, vehicle or its own stance change)");
        }
    }
}

void VISE_CALL on_tick(void*, double)
{
    if (!g_build_ok)
        return;
    try {
        const bool in_front = game_in_front();
        for (auto& k : g_keys) {
            const bool down = k.vk && in_front && (GetAsyncKeyState(k.vk) & 0x8000) != 0;
            if (down && !k.was_down)
                on_key(k.vk);
            k.was_down = down;
        }
        // loaded (or hot-reloaded) while already prone: take over from the engine's stance once
        static bool taken_over = false;
        if (uint64_t a = 0, b = 0; !taken_over && player_ped(a, b)) {
            taken_over = true;
            if (!g_prone && player_stance(a, b) == 2) {
                g_prone = true;
                log_event("load: the player already lies prone, carrying on from there");
            }
        }
        step_controls();
        step_job();
        if (uint64_t a = 0, b = 0; player_ped(a, b)) {
            step_hold(a, b);
            step_gate();
            step_tree_probe(a, b);
            step_prone_settle(a, b);
            step_prone_fire_aims(a, b);
            step_prone_guard(a, b);
        }
    } catch (...) {
        if (g_mouse_held_by_us)
            mouse_button(false);
        if (g_virtual_trigger_down)
            virtual_trigger(false);
        static bool said = false;
        if (!said) {
            said = true;
            log("tick: an exception was thrown and skipped (said once; the mod keeps running)");
        }
    }
}

std::string plugin_folder()
{
    static int anchor = 0;
    HMODULE self = nullptr;
    GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                       reinterpret_cast<LPCSTR>(&anchor), &self);
    char p[MAX_PATH]{};
    GetModuleFileNameA(self, p, MAX_PATH);
    std::string s(p);
    // under hot reload VISE runs a copy in plugins\.vise-hot\; the files belong beside the real plugin
    const auto hot = s.find("\\.vise-hot\\");
    if (hot != std::string::npos)
        s.erase(hot, 10);
    const auto slash = s.find_last_of("\\/");
    return slash == std::string::npos ? std::string() : s.substr(0, slash + 1);
}

// A key as written in the ini: a letter or digit, F1-F24, Numpad0-Numpad9, NumpadPlus, NumpadMinus, NumpadStar,
// NumpadSlash, NumpadDot, or a Windows key code (0x5A). Empty or unknown = no key.
int key_from_name(std::string name)
{
    while (!name.empty() && (name.back() == ' ' || name.back() == '\t'))
        name.pop_back();
    while (!name.empty() && (name.front() == ' ' || name.front() == '\t'))
        name.erase(0, 1);
    for (auto& c : name)
        c = static_cast<char>(c >= 'a' && c <= 'z' ? c - 'a' + 'A' : c);
    if (name.size() == 1 && ((name[0] >= 'A' && name[0] <= 'Z') || (name[0] >= '0' && name[0] <= '9')))
        return name[0];
    if (name.size() >= 2 && name[0] == 'F' && name.find_first_not_of("0123456789", 1) == std::string::npos) {
        const int n = std::atoi(name.c_str() + 1);
        return n >= 1 && n <= 24 ? VK_F1 + n - 1 : 0;
    }
    if (name.size() == 7 && name.rfind("NUMPAD", 0) == 0 && name[6] >= '0' && name[6] <= '9')
        return VK_NUMPAD0 + (name[6] - '0');
    struct Named {
        const char* name;
        int vk;
    };
    static constexpr Named kNamed[] = {{"NUMPADPLUS", VK_ADD},       {"NUMPADMINUS", VK_SUBTRACT}, {"NUMPADSTAR", VK_MULTIPLY},
                                       {"NUMPADSLASH", VK_DIVIDE},   {"NUMPADDOT", VK_DECIMAL}};
    for (const auto& k : kNamed)
        if (name == k.name)
            return k.vk;
    if (name.rfind("0X", 0) == 0)
        return static_cast<int>(std::strtol(name.c_str() + 2, nullptr, 16)) & 0xFF;
    return 0;
}

constexpr char kDefaultSettings[] = R"(; =============================================================================
; Prone Restored
; Configuration
; =============================================================================
; Plugin version: 0.1.3
; Game build: 1.0.2.1
;
; Changes take effect after restarting the game.
; Key names and more details are in the README.
; =============================================================================

[Controls]

; Holding crouch goes prone. Tapping it still crouches.
; While prone, Crouch and Jump get you up. Pressing Crouch makes you crouch, Jump gets you up standing.
; The game's own Rest (hold crouch while standing still) is not available while this is on. The Rest function will be brought back in future updates.
; With 0 the mod does nothing: holding crouch rests as in the game, and there is no prone.
; Setting type: Boolean (0 or 1)
; Default value: 1
HoldCrouch = 1


[Experimental]

; Key that switches the prone aim style for pistols between two handed and one handed.
; The raised style looks best behind low cover.
; Setting type: Key or Keyboard Code https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes, or empty for off
; Default value: empty
HandgunStyle =


[Advanced]

; Animation speed of each get-down and get-up. 1.0 is the game's own speed.
; Setting type: Number, 0.5 to 1.5
; Default value: 0.8

; Getting down from standing or crouching still, walking, and running.
GetDownStillSpeed = 0.8
GetDownWalkingSpeed = 0.8
GetDownRunningSpeed = 0.8

; Getting up from lying still, crawling, and fast crawling.
GetUpStillSpeed = 0.8
GetUpWalkingSpeed = 0.8
GetUpRunningSpeed = 0.8

; Above this speed (m/s), getting down plays the walking animation instead of the standing one.
; Setting type: Number, 0.1 to 3.0
; Default value: 0.4
WalkTransitionAbove = 0.4

; Above this speed (m/s), getting down plays the running animation.
; Setting type: Number, 1.0 to 8.0
; Default value: 3.0
RunTransitionAbove = 3.0

; Firing without aiming while prone: wait (ms) after the aim is up before the shot.
; Lower fires sooner but may show a standing pose for a moment.
; Setting type: Whole number, 0 to 1000
; Default value: 150
ShotDelay = 150


[Debug]

; Write every get-down, get-up and prone aim to ProneRestored.log, for bug reports.
; Setting type: Boolean (0 or 1)
; Default value: 0
Detailed = 0
)";

// An [Advanced] number, kept inside its range; an empty or unreadable value keeps the default.
float setting_number(const std::string& path, const char* name, float fallback, float low, float high)
{
    char v[32]{};
    GetPrivateProfileStringA("Advanced", name, "", v, sizeof v, path.c_str());
    char* end = nullptr;
    const float f = std::strtof(v, &end);
    if (!v[0] || end == v)
        return fallback;
    return f < low ? low : f > high ? high : f;
}

std::string trimmed(const std::string& text)
{
    const size_t first = text.find_first_not_of(" \t");
    if (first == std::string::npos)
        return {};
    return text.substr(first, text.find_last_not_of(" \t") - first + 1);
}

// This version's settings text, with the values the player already has in the file at `path` (where it has them).
std::string settings_text_with_values_from(const std::string& path)
{
    std::string out, section, line;
    for (const char* p = kDefaultSettings; *p;) {
        const char* end = std::strchr(p, '\n');
        line.assign(p, end ? end : p + std::strlen(p));
        p = end ? end + 1 : p + line.size();
        const size_t eq = line.find('=');
        if (!line.empty() && line[0] == '[')
            section = line.substr(1, line.find(']') - 1);
        else if (!line.empty() && line[0] != ';' && eq != std::string::npos) {
            const std::string name = trimmed(line.substr(0, eq));
            char value[256]{};
            GetPrivateProfileStringA(section.c_str(), name.c_str(), "\x01", value, sizeof value, path.c_str());
            if (value[0] != '\x01')
                line = name + " = " + value;
            if (line.back() == ' ')
                line.pop_back(); // "Name =" for an empty value, as the template writes it
        }
        out += line;
        out += '\n';
    }
    return out;
}

std::string file_text(const std::string& path)
{
    std::string text;
    if (FILE* f = std::fopen(path.c_str(), "r")) {
        char buffer[4096];
        for (size_t n; (n = std::fread(buffer, 1, sizeof buffer, f)) > 0;)
            text.append(buffer, n);
        std::fclose(f);
    }
    return text;
}

bool write_file(const std::string& path, const std::string& text)
{
    FILE* f = std::fopen(path.c_str(), "w");
    if (!f)
        return false;
    const bool ok = std::fputs(text.c_str(), f) >= 0;
    return std::fclose(f) == 0 && ok;
}

// A missing ini is written with the defaults. An ini from an older version is brought up to date: this version's
// text with the player's own values, so a setting added later shows up with its comment and default and nothing the
// player chose is lost. A setting this version no longer has is dropped. The old file is kept as ProneRestored.ini.bak.
void bring_settings_file_up_to_date(const std::string& path)
{
    if (GetFileAttributesA(path.c_str()) == INVALID_FILE_ATTRIBUTES) {
        write_file(path, kDefaultSettings);
        return;
    }
    const std::string updated = settings_text_with_values_from(path);
    if (updated == file_text(path))
        return;
    const std::string temp = path + ".tmp", backup = path + ".bak";
    if (!write_file(temp, updated) || !CopyFileA(path.c_str(), backup.c_str(), FALSE) ||
        !MoveFileExA(temp.c_str(), path.c_str(), MOVEFILE_REPLACE_EXISTING)) {
        DeleteFileA(temp.c_str());
        log("settings: could not bring ProneRestored.ini up to date (error %lu); it is read as it is",
            GetLastError());
        return;
    }
    log("settings: ProneRestored.ini brought up to date with this version, your values kept (old file: "
        "ProneRestored.ini.bak)");
}

void load_settings()
{
    const std::string path = plugin_folder() + "ProneRestored.ini";
    bring_settings_file_up_to_date(path);
    char w[64]{};
    GetPrivateProfileStringA("Experimental", "HandgunStyle", "", w, sizeof w, path.c_str());
    g_keys[0].vk = key_from_name(w);
    g_hold_crouch = GetPrivateProfileIntA("Controls", "HoldCrouch", 1, path.c_str()) != 0;
    g_detailed_log = GetPrivateProfileIntA("Debug", "Detailed", 0, path.c_str()) != 0;
    const std::pair<const char*, float*> speeds[] = {{"GetDownStillSpeed", &g_speeds.down_still},
        {"GetDownWalkingSpeed", &g_speeds.down_walking}, {"GetDownRunningSpeed", &g_speeds.down_running},
        {"GetUpStillSpeed", &g_speeds.up_still}, {"GetUpWalkingSpeed", &g_speeds.up_walking},
        {"GetUpRunningSpeed", &g_speeds.up_running}};
    for (const auto& [name, value] : speeds)
        *value = setting_number(path, name, *value, 0.5f, 1.5f);
    g_moving_speed = setting_number(path, "WalkTransitionAbove", g_moving_speed, 0.1f, 3.0f);
    g_fast_speed = setting_number(path, "RunTransitionAbove", g_fast_speed, 1.0f, 8.0f);
    g_shot_delay_ms = static_cast<DWORD>(setting_number(path, "ShotDelay", static_cast<float>(g_shot_delay_ms), 0.0f, 1000.0f));
    log("settings: animation speeds, get down %.2f %.2f %.2f, get up %.2f %.2f %.2f (still, walking, running)",
        g_speeds.down_still, g_speeds.down_walking, g_speeds.down_running, g_speeds.up_still, g_speeds.up_walking,
        g_speeds.up_running);
    log("settings: detailed log %s, walking get-down above %.2f m/s, running get-down above %.2f m/s, shot delay %lu ms",
        g_detailed_log ? "on" : "off", g_moving_speed, g_fast_speed, g_shot_delay_ms);
    log("settings: hold crouch to go prone %s, handgun style key %s (%s)", g_hold_crouch ? "on" : "OFF, prone is off",
        w[0] ? w : "none", g_keys[0].vk ? "on" : "off, chest-down");
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    try {
        const vise::Host api(host);
        if (const auto s = api.check(); s != VISE_OK)
            return s;
        if (const auto s = vise::fill_info(info, "Prone Restored", "0.1.3", "ItsReaperGirl"); s != VISE_OK)
            return s;
        g_host = api;
        g_log = _fsopen((plugin_folder() + "ProneRestored.log").c_str(), "w", _SH_DENYNO); // readable while the game runs, and by the next copy under hot reload
        if (const auto s = api.register_tick(&on_tick, nullptr, &g_tick); s != VISE_OK)
            return s;
        find_game(api);
        g_build_ok = game_is_expected_build();
        if (!g_build_ok) {
            log("Prone Restored 0.1.3: this is not game build 1.0.2.1 (or the game was not found). The mod is switched "
                "off and changes nothing. Look for a newer version of Prone Restored.");
            return VISE_OK;
        }
        hook_set_stance();
        log("Prone Restored 0.1.3 loaded");
        load_settings();
        if (g_hold_crouch)
            hook_rest_prompt();
        else
            log("hold crouch: off in the ini. Holding crouch rests as in the game, and there is no prone");
        return VISE_OK;
    } catch (...) {
        return VISE_ERR_INTERNAL;
    }
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host)
{
    if (g_host && g_host.get() == host && vise_handle_valid(g_tick))
        g_host.unregister_tick(g_tick);
    if (g_mouse_held_by_us)
        mouse_button(false);
    detach_virtual_pad();
    unhook_tree_probe();
    unhook_prone_aim_refusal();
    unhook_set_stance();
    unhook_rest_prompt();
    if (g_log)
        std::fclose(g_log);
}
