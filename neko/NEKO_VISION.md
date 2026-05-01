# Neko AI - The Vision & Feature Roadmap

Neko is designed to be a **Deeply Integrated Personal Assistant** that lives locally on your device, prioritizing speed, privacy, and seamless interaction with your existing apps.

## 1. Core Architecture Pivot
- **Revert to Local Persistence:** Cloud APIs (Google Tasks/Calendar) are proving slow or fragile. We will move back to a high-performance local SQLite database for Tasks and Alarms to ensure "instant-on" responsiveness.
- **Background Orchestration:** Neko should be able to process notifications and triggers even when the UI is closed.

## 2. Deep App Integration (The "Money Manager" & Others)
- **Problem:** Many apps don't have open APIs.
- **Solution:** 
    - **Notification-Based Scraping:** If "Money Manager" sends a notification about a transaction, Neko can intercept it, parse the amount, and update its own internal ledger or provide a summary.
    - **Intent-Based Interaction:** Use Android Intents to jump directly to "Add Expense" screens in the Money Manager app when the user says "Neko, I spent 50 bucks."
    - **Accessibility Service (Advanced):** Use Android Accessibility services to programmatically "read" or "click" within other apps (like Money Manager) if they don't support intents.

## 3. Recommended Feature Set
### A. The "Ghost" Notification Reader
- Instead of just reading everything, Neko should use **LLM Filtering**.
- *Example:* "Neko, only tell me if I get a message from Mom or anything mentioning 'urgent'."

### B. Intelligent Money Assistant
- **Expense Logging:** "Neko, log 20 dollars for lunch."
- **Monthly Summary:** Scrape data from your bank/money manager notifications to tell you "Boss, you've spent 20% more on food this week, desu!"

### C. Contextual Automation
- **Location Triggers:** "When I get to the gym, turn on my workout playlist and set my phone to DND."
- **Voice Discovery:** Enhance the existing voice discovery to "learn" your voice better over time.

### D. Advanced Calendar (Fixed)
- Instead of fetching all calendars, fetch only the **primary** calendar and cache it locally for instant viewing.

## 4. UI/UX Evolution
- **Lottie Animations:** Add a moving "Neko" avatar that reacts to voice levels.
- **Dynamic Theming:** Change the app's accent color based on the time of day (Morning: Soft Blue, Night: Deep Purple).

## 5. Immediate Technical Next Steps
1.  **Re-implement NekoTaskService** using `sqflite` with better indexing.
2.  **Optimize Calendar Service** with local caching and a 1-day look-ahead default.
3.  **Implement Intent-Discovery** for the Money Manager app (Identify its package name and available activities).
4.  **Add Notification Parsing** logic for financial keywords.
