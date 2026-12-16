#pragma once
#include <QtGlobal>
#include <cstring>

using SDL_JoystickID = quint32;
using SDL_PropertiesID = quint32;
struct SDL_Gamepad;
struct SDL_Joystick;
struct SDL_hid_device;

struct SDL_GUID { quint8 data[16]; };

enum SDL_JoystickType { SDL_JOYSTICK_TYPE_GAMEPAD = 1 };
struct SDL_VirtualJoystickDesc {
    const char *name = nullptr;
    quint32 version;
    quint16 type;
    quint16 nbuttons;
};
#define SDL_INIT_INTERFACE(desc) do { std::memset((desc), 0, sizeof(*(desc))); } while (0)

enum SDL_GamepadButton {
    SDL_GAMEPAD_BUTTON_INVALID = -1,
    SDL_GAMEPAD_BUTTON_SOUTH = 0,
    SDL_GAMEPAD_BUTTON_EAST,
    SDL_GAMEPAD_BUTTON_WEST,
    SDL_GAMEPAD_BUTTON_NORTH,
    SDL_GAMEPAD_BUTTON_BACK,
    SDL_GAMEPAD_BUTTON_GUIDE,
    SDL_GAMEPAD_BUTTON_START,
    SDL_GAMEPAD_BUTTON_LEFT_STICK,
    SDL_GAMEPAD_BUTTON_RIGHT_STICK,
    SDL_GAMEPAD_BUTTON_LEFT_SHOULDER,
    SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER,
    SDL_GAMEPAD_BUTTON_DPAD_UP,
    SDL_GAMEPAD_BUTTON_DPAD_DOWN,
    SDL_GAMEPAD_BUTTON_DPAD_LEFT,
    SDL_GAMEPAD_BUTTON_DPAD_RIGHT,
    SDL_GAMEPAD_BUTTON_TOUCHPAD = 20,
    SDL_GAMEPAD_BUTTON_COUNT = 26
};

enum SDL_GamepadAxis {
    SDL_GAMEPAD_AXIS_INVALID = -1,
    SDL_GAMEPAD_AXIS_LEFTX = 0,
    SDL_GAMEPAD_AXIS_LEFTY,
    SDL_GAMEPAD_AXIS_RIGHTX,
    SDL_GAMEPAD_AXIS_RIGHTY,
    SDL_GAMEPAD_AXIS_LEFT_TRIGGER,
    SDL_GAMEPAD_AXIS_RIGHT_TRIGGER,
    SDL_GAMEPAD_AXIS_COUNT = 6
};

enum SDL_GamepadType {
    SDL_GAMEPAD_TYPE_UNKNOWN = 0,
    SDL_GAMEPAD_TYPE_STANDARD,
    SDL_GAMEPAD_TYPE_XBOX360,
    SDL_GAMEPAD_TYPE_XBOXONE,
    SDL_GAMEPAD_TYPE_PS3,
    SDL_GAMEPAD_TYPE_PS4,
    SDL_GAMEPAD_TYPE_PS5
};

enum SDL_PowerState {
    SDL_POWERSTATE_ERROR = -1,
    SDL_POWERSTATE_UNKNOWN = 0,
    SDL_POWERSTATE_ON_BATTERY,
    SDL_POWERSTATE_NO_BATTERY,
    SDL_POWERSTATE_CHARGING,
    SDL_POWERSTATE_CHARGED
};

enum {
    SDL_INIT_GAMEPAD = 0x00002000u,
    SDL_EVENT_JOYSTICK_ADDED = 0x605,
    SDL_EVENT_JOYSTICK_REMOVED = 0x606,
    SDL_EVENT_GAMEPAD_AXIS_MOTION = 0x650,
    SDL_EVENT_GAMEPAD_BUTTON_DOWN = 0x651,
    SDL_EVENT_GAMEPAD_BUTTON_UP = 0x652,
    SDL_EVENT_GAMEPAD_ADDED = 0x653,
    SDL_EVENT_GAMEPAD_REMOVED = 0x654,
    SDL_EVENT_GAMEPAD_TOUCHPAD_DOWN = 0x656,
    SDL_EVENT_GAMEPAD_TOUCHPAD_MOTION = 0x657,
    SDL_EVENT_GAMEPAD_TOUCHPAD_UP = 0x658
};

#define SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS "SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS"
#define SDL_HINT_HIDAPI_ENUMERATE_ONLY_CONTROLLERS "SDL_HIDAPI_ENUMERATE_ONLY_CONTROLLERS"
#define SDL_PROP_GAMEPAD_CAP_RUMBLE_BOOLEAN "SDL.gamepad.cap.rumble"

struct SDL_CommonEvent { quint32 type; quint32 reserved; quint64 timestamp; };
struct SDL_JoystickDeviceEvent { quint32 type; quint32 reserved; quint64 timestamp; SDL_JoystickID which; };
struct SDL_GamepadDeviceEvent { quint32 type; quint32 reserved; quint64 timestamp; SDL_JoystickID which; };
struct SDL_GamepadButtonEvent { quint32 type; quint32 reserved; quint64 timestamp; SDL_JoystickID which; quint8 button; bool down; };
struct SDL_GamepadAxisEvent { quint32 type; quint32 reserved; quint64 timestamp; SDL_JoystickID which; quint8 axis; qint16 value; };
struct SDL_GamepadTouchpadEvent { quint32 type; quint32 reserved; quint64 timestamp; SDL_JoystickID which; qint32 touchpad; qint32 finger; float x; float y; float pressure; };

union SDL_Event {
    quint32 type;
    SDL_CommonEvent common;
    SDL_JoystickDeviceEvent jdevice;
    SDL_GamepadDeviceEvent gdevice;
    SDL_GamepadButtonEvent gbutton;
    SDL_GamepadAxisEvent gaxis;
    SDL_GamepadTouchpadEvent gtouchpad;
    quint8 padding[128];
};

struct SDL_hid_device_info {
    char *path;
    unsigned short vendor_id;
    unsigned short product_id;
    wchar_t *serial_number;
    unsigned short release_number;
    wchar_t *manufacturer_string;
    wchar_t *product_string;
    unsigned short usage_page;
    unsigned short usage;
    int interface_number;
    SDL_hid_device_info *next;
};

inline bool SDL_SetHint(const char *, const char *) { return true; }
inline bool SDL_InitSubSystem(quint32) { return false; }
inline void SDL_QuitSubSystem(quint32) {}
inline const char *SDL_GetError() { return "SDL disabled on Android"; }
inline void SDL_free(void *) {}
inline SDL_JoystickID *SDL_GetGamepads(int *count) { if (count) *count = 0; return nullptr; }
inline SDL_JoystickID *SDL_GetJoysticks(int *count) { if (count) *count = 0; return nullptr; }
inline SDL_Joystick *SDL_GetJoystickFromID(SDL_JoystickID) { return nullptr; }
inline quint16 SDL_GetJoystickVendorForID(SDL_JoystickID) { return 0; }
inline quint16 SDL_GetJoystickProductForID(SDL_JoystickID) { return 0; }
inline const char *SDL_GetJoystickPathForID(SDL_JoystickID) { return nullptr; }
inline const char *SDL_GetJoystickSerial(SDL_Joystick *) { return nullptr; }
inline SDL_Gamepad *SDL_OpenGamepad(SDL_JoystickID) { return nullptr; }
inline void SDL_CloseGamepad(SDL_Gamepad *) {}
inline quint16 SDL_GetGamepadVendor(SDL_Gamepad *) { return 0; }
inline quint16 SDL_GetGamepadProduct(SDL_Gamepad *) { return 0; }
inline quint16 SDL_GetGamepadVendorForID(SDL_JoystickID) { return 0; }
inline quint16 SDL_GetGamepadProductForID(SDL_JoystickID) { return 0; }
inline const char *SDL_GetGamepadSerial(SDL_Gamepad *) { return nullptr; }
inline SDL_GUID SDL_GetGamepadGUIDForID(SDL_JoystickID) { return SDL_GUID{}; }
inline void SDL_GUIDToString(SDL_GUID, char *buf, int len) { if (buf && len > 0) buf[0] = '\0'; }
inline const char *SDL_GetGamepadName(SDL_Gamepad *) { return ""; }
inline SDL_GamepadType SDL_GetRealGamepadType(SDL_Gamepad *) { return SDL_GAMEPAD_TYPE_UNKNOWN; }
inline SDL_PowerState SDL_GetGamepadPowerInfo(SDL_Gamepad *, int *pct) { if (pct) *pct = -1; return SDL_POWERSTATE_UNKNOWN; }
inline bool SDL_GetGamepadButton(SDL_Gamepad *, SDL_GamepadButton) { return false; }
inline qint16 SDL_GetGamepadAxis(SDL_Gamepad *, SDL_GamepadAxis) { return 0; }
inline SDL_PropertiesID SDL_GetGamepadProperties(SDL_Gamepad *) { return 0; }
inline bool SDL_GetBooleanProperty(SDL_PropertiesID, const char *, bool def) { return def; }
inline bool SDL_RumbleGamepad(SDL_Gamepad *, quint16, quint16, quint32) { return false; }
inline bool SDL_GetGamepadTouchpadFinger(SDL_Gamepad *, int, int, bool *, float *, float *, float *) { return false; }
inline quint64 SDL_GetTicksNS() { return 0; }
inline void SDL_UpdateGamepads() {}
inline void SDL_UpdateJoysticks() {}
inline bool SDL_PollEvent(SDL_Event *) { return false; }
inline SDL_JoystickID SDL_AttachVirtualJoystick(const SDL_VirtualJoystickDesc *) { return 0; }
inline bool SDL_DetachVirtualJoystick(SDL_JoystickID) { return false; }
inline bool SDL_SetJoystickVirtualButton(SDL_Joystick *, int, bool) { return false; }

inline int SDL_hid_init() { return -1; }
inline int SDL_hid_exit() { return 0; }
inline SDL_hid_device_info *SDL_hid_enumerate(unsigned short, unsigned short) { return nullptr; }
inline void SDL_hid_free_enumeration(SDL_hid_device_info *) {}
inline SDL_hid_device *SDL_hid_open_path(const char *) { return nullptr; }
inline int SDL_hid_set_nonblocking(SDL_hid_device *, int) { return -1; }
inline void SDL_hid_close(SDL_hid_device *) {}
inline SDL_hid_device_info *SDL_hid_get_device_info(SDL_hid_device *) { return nullptr; }
inline int SDL_hid_get_report_descriptor(SDL_hid_device *, unsigned char *, size_t) { return -1; }
inline int SDL_hid_read_timeout(SDL_hid_device *, unsigned char *, size_t, int) { return -1; }
inline int SDL_hid_write(SDL_hid_device *, const unsigned char *, size_t) { return -1; }
inline int SDL_hid_get_input_report(SDL_hid_device *, unsigned char *, size_t) { return -1; }
inline int SDL_hid_get_feature_report(SDL_hid_device *, unsigned char *, size_t) { return -1; }
inline int SDL_hid_send_feature_report(SDL_hid_device *, const unsigned char *, size_t) { return -1; }
