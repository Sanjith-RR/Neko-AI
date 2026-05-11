# Neko AI - The Sharp Companion 🐾

Neko is an experimental, JARVIS-style mobile AI assistant built with Flutter. It focuses on speed, privacy, and frictionless hardware interaction. 

## 🚀 Vision
Neko isn't just a chatbot; it's a **Deeply Integrated Assistant** that lives on your device. It prioritizes local execution where possible and uses LLMs (Groq/Gemini) as its "cognitive core" for intent routing.

## ✨ Key Features
- **Voice-First Interaction:** Built-in speech-to-text and text-to-speech.
- **Shake-to-Wake:** Physically shake your device to invoke the assistant.
- **Hardware Control:** Instantly toggle flashlight, set alarms, and read notifications.
- **Privacy Guardrails:** 
    - **Human-in-the-Loop (HIL):** Destructive actions (like deleting tasks) require manual confirmation.
    - **Secure Storage:** Your API keys are encrypted at rest using `flutter_secure_storage`.
- **Modular Plugin System:** Easily extend Neko's capabilities with new hardware or web plugins.

## 🛠 Setup & Installation

### Prerequisites
- Flutter SDK (Stable)
- Android Studio / VS Code
- An Android Device (Physical device recommended for Shake & Flashlight)

### Getting Started
1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/neko.git
   cd neko
   ```
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Run the app:**
   ```bash
   flutter run
   ```
4. **Configure API Keys:**
   On first launch, Neko will ask for your **Groq** or **Gemini** API keys. These are stored locally on your device in secure storage and never shared.

## 🔒 Security & Privacy Notice
- **Developer Tool:** This is an experimental project. Use it at your own risk.
- **Sensitive Permissions:** Neko requests Notification Access to read your messages aloud. All processing is done locally, but the text is sent to your chosen LLM provider (Groq/Google) for intent analysis.
- **No Backend:** This app has no server. All data stays on your phone.

## 📜 License
Open sourced under the MIT License. Feel free to fork and build your own JARVIS!
