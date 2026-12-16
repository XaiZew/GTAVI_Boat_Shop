// Boat Dealer helper: deletes boats the game will not let a script delete.
//
// VISE::_CREATE_VEHICLE makes vehicles that are mission entities with no owning
// script. In GTA VI 1.0.2.1 every delete checks that the running script owns the
// vehicle, and ENTITY::SET_ENTITY_AS_MISSION_ENTITY skips one that is already a
// mission entity, so such a vehicle can never be claimed or deleted by natives.
// This calls the step SET_ENTITY_AS_MISSION_ENTITY itself uses to register an
// entity with the running script, then the game's own delete native.
//
// The script asks with the event "boat_dealer:delete", its payload the entity's
// 16-byte handle as 32 hex digits. Nothing is called unless the game build is
// 1.0.2.1 and the two functions' code is byte for byte what is expected.

#include <vise.hpp>

#include <array>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string_view>

namespace {

constexpr uint64_t delete_vehicle_native = 0x73B58F071DF56F62ull;
constexpr uint64_t delete_entity_native = 0x42E65B68B32C7387ull;

// The entity a handle refers to, or null.
constexpr uint64_t resolve_rva = 0x00350170u;
constexpr std::array<uint8_t, 18> resolve_code{0x56, 0x48, 0x83, 0xEC, 0x20, 0xE8, 0x56, 0x71, 0x0E,
                                               0x00, 0x48, 0x85, 0xC0, 0x74, 0x1E, 0x48, 0x89, 0xC6};
using ResolveFn = void* (*)(const void* handle);

// Registers an entity without an owner with the running script; does nothing to
// one that has an owner.
constexpr uint64_t register_rva = 0x00CB5900u;
constexpr std::array<uint8_t, 15> register_code{0x41, 0x57, 0x41, 0x56, 0x56, 0x57, 0x55, 0x53,
                                                0x48, 0x83, 0xEC, 0x38, 0x48, 0x85, 0xC9};
using RegisterFn = void (*)(void* entity, uint32_t, uint32_t, uint64_t, void* handler, uint8_t);

constexpr std::size_t entity_type_offset = 0x30u;
constexpr uint8_t type_vehicle = 2u;
constexpr uint8_t type_object = 4u;

struct State {
    vise::Host host{nullptr};
    vise_handle_t on_delete{};
    vise_handle_t on_hello{};
    ResolveFn resolve = nullptr;
    RegisterFn reg = nullptr;
    bool looked = false;
};
State g{};

void log(vise_log_level_t level, const char* text) noexcept
{
    g.host.log(level, std::string_view(text));
}

template <std::size_t N>
bool code_is(uint64_t address, const std::array<uint8_t, N>& code) noexcept
{
    return std::memcmp(reinterpret_cast<const void*>(static_cast<uintptr_t>(address)), code.data(), N) == 0;
}

// Finds the two functions once. False when this is not the game they are for.
bool ready() noexcept
{
    if (g.looked)
        return g.reg != nullptr;
    vise_target_image_info_v1 image{};
    if (g.host.target_image(&image) != VISE_OK || image.base_address == 0u)
        return false; // not matched yet: asked again next time
    g.looked = true;
    if (vise::view(image.build) != "1.0.2.1" || image.image_size <= register_rva + 0x200u ||
        !code_is(image.base_address + resolve_rva, resolve_code) ||
        !code_is(image.base_address + register_rva, register_code)) {
        log(VISE_LOG_WARN, "boat-dealer-helper: not the game build this is for; staying off");
        return false;
    }
    g.resolve = reinterpret_cast<ResolveFn>(static_cast<uintptr_t>(image.base_address + resolve_rva));
    g.reg = reinterpret_cast<RegisterFn>(static_cast<uintptr_t>(image.base_address + register_rva));
    log(VISE_LOG_INFO, "boat-dealer-helper: ready");
    return true;
}

// "0123..." (32 hex digits, quoted as JSON has it) to the handle's 16 bytes.
bool read_handle(std::string_view json, std::array<uint8_t, 16>& out) noexcept
{
    if (json.size() != 34u || json.front() != '"' || json.back() != '"')
        return false;
    const auto digit = [](char c) -> int {
        if (c >= '0' && c <= '9')
            return c - '0';
        if (c >= 'a' && c <= 'f')
            return c - 'a' + 10;
        if (c >= 'A' && c <= 'F')
            return c - 'A' + 10;
        return -1;
    };
    for (std::size_t i = 0; i < 16u; ++i) {
        const int hi = digit(json[1u + i * 2u]);
        const int lo = digit(json[2u + i * 2u]);
        if (hi < 0 || lo < 0)
            return false;
        out[i] = static_cast<uint8_t>(hi * 16 + lo);
    }
    return true;
}

// Runs on the script tick with a game script current, inside VISE's fault guard.
void VISE_CALL on_delete(void*, vise_str_view_t, vise_str_view_t payload)
{
    alignas(16) std::array<uint8_t, 16> handle{};
    if (!read_handle(vise::view(payload), handle) || !ready())
        return;
    auto* const entity = static_cast<uint8_t*>(g.resolve(handle.data()));
    if (!entity)
        return;
    const uint8_t type = entity[entity_type_offset];
    if (type != type_vehicle && type != type_object)
        return; // never a person
    g.reg(entity, 0u, 0u, 0u, nullptr, 0u);
    vise::NativeCall call{};
    call.push_u64(reinterpret_cast<uintptr_t>(handle.data()));
    (void)g.host.invoke_native(type == type_vehicle ? delete_vehicle_native : delete_entity_native, call);
}

void VISE_CALL on_hello(void*, vise_str_view_t, vise_str_view_t)
{
    (void)g.host.emit_event("boat_dealer:helper", ready() ? "true" : "false");
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    const vise::Host api(host);
    if (const auto status = api.check(); status != VISE_OK)
        return status;
    if (g.host)
        return VISE_ERR_ALREADY_REGISTERED;
    if (const auto status = vise::fill_info(info, "boat-dealer-helper", "1.0.0", "Boat Dealer"); status != VISE_OK)
        return status;
    g = State{};
    g.host = api;
    auto status = api.subscribe_event("boat_dealer:delete", &on_delete, nullptr, &g.on_delete);
    if (status == VISE_OK)
        status = api.subscribe_event("boat_dealer:hello", &on_hello, nullptr, &g.on_hello);
    if (status != VISE_OK) {
        if (vise_handle_valid(g.on_delete))
            (void)api.unsubscribe_event(g.on_delete);
        g = State{};
    }
    return status;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host)
{
    if (!g.host || g.host.get() != host)
        return;
    (void)g.host.unsubscribe_event(g.on_delete);
    (void)g.host.unsubscribe_event(g.on_hello);
    g = State{};
}
