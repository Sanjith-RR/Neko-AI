# Neko AI Project Planning

## Current Status
- **Architecture**: Strict Modular Registry implemented.
- **Core Plugins**:
  - `AlarmPlugin`: Functional with custom time-dial overlay.
  - `FlashlightPlugin`: Instant hardware toggle.
  - `NotificationPlugin`: Hub for monitoring notifications with continuous read-aloud and keyword filters.
  - `TaskPlugin`: Local task management with read-aloud and persistent storage.
  - `WebPlugin`: Hub for web shortcuts (YouTube, Brave) and search integration.

## Immediate Tasks
- [x] Implement `WebPlugin` for opening URLs (YouTube, Brave).
- [x] Register `NotificationPlugin` and `TaskPlugin` in `PluginManager`.
- [x] Update Navigation Drawer with new services.
- [ ] Test Native Bridge for all new modules.

## Future Features
- [ ] Screenshot & Screen Record Plugin.
- [ ] Calendar mini-agenda overlay.
- [ ] Gemma 4-e2b-it LLM integration (Semantic Routing).
- [ ] Wake-word detection.

## Design Principles
- **Steve Jobs Level**: Frictionless, aesthetically pleasing, minimal cognitive load.
- **Enterprise Architect Level**: Decoupled, scalable, robust error handling.
