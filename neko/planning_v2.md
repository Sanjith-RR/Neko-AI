# Neko AI App - Enhancement Plan v2

## 1. Bug Fixes
### A. Browser & Search (WebPlugin)
- **Problem:** Brave/Search functionality is non-functional.
- **Root Cause:** Investigate `neko/lib/core/web_plugin.dart` to check URL schemes and how search is triggered.
- **Fix:** Ensure correct package intent for Brave or fallback to default browser. Implement a proper search query handler.

### B. Notification Reader
- **Problem:** Not reading notifications.
- **Root Cause:** Likely missing Android permissions (`NotificationListenerService`) or the `NekoNotificationListener` platform side isn't fully implemented.
- **Fix:** Verify `AndroidManifest.xml` for `BIND_NOTIFICATION_LISTENER_SERVICE`. Check native side (Kotlin/Java) implementation.

## 2. Feature Enhancements
### A. Google Tasks Integration
- **Current State:** Local task manager.
- **New Goal:** Connect to Google Tasks API.
- **Steps:**
    - Integrate `googleapis` and `google_sign_in` packages.
    - Implement OAuth2 flow.
    - Refactor `TaskPlugin` to fetch/sync with Google Tasks.

### B. Calendar Manager
- **Goal:** New plugin to view/add calendar events.
- **Steps:**
    - Create `CalendarPlugin` and `CalendarService`.
    - Use `device_calendar` or Google Calendar API.
    - Add UI to "System Hub" (Drawer).

### C. UI/UX Polish
- **Goal:** Modernize the "Neko" aesthetic.
- **Steps:**
    - Use Glassmorphism/Frosted glass more consistently.
    - Improve chat bubble designs.
    - Add Lottie animations or better visual feedback for Neko's state (listening, thinking, speaking).
    - Ensure Material 3 is fully utilized.

## 3. Technical Roadmap
1.  **Phase 1: Research & Native Verification** (Fixing Browser & Notifications).
2.  **Phase 2: Authentication & Services** (Google Tasks & Calendar).
3.  **Phase 3: Frontend Refactor** (UI Overhaul).
4.  **Phase 4: Validation** (Integration testing).
