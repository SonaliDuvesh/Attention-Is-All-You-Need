<div align="center">

# Attention - Is All You Need
### *Your Intelligent Companion for Everything Cooking*

[![Flutter](https://img.shields.io/badge/Flutter-3.27%2B-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Android](https://img.shields.io/badge/Android-APK%20Ready-3DDC84?style=for-the-badge&logo=android&logoColor=white)](build/app/outputs/flutter-apk/app-release.apk)
[![Offline--First](https://img.shields.io/badge/Offline--First-Built--In%20AI-D99035?style=for-the-badge)](#how-the-intelligence-works)
[![License](https://img.shields.io/badge/License-MIT-382719?style=for-the-badge)](#)

**Stop calculating cooking times. Stop setting 4 separate phone timers. Stop burning dinner.**  
Just tell **Attention** what's on your stove in plain English - put your phone down - and let it guide every stage until your food is ready.

</div>

---

## Why You Need Attention in Your Kitchen

Every kitchen timer app forces *you* to do the mental math: *"How long for 2 bowls of rice? When do I turn down the heat? How many minutes for dal in a pressure cooker vs. an open pot?"*

**Attention** replaces manual timers with an **AI-powered culinary co-pilot**:

- **Speak or Type Naturally:** Say *"I'm boiling two bowls of rice"* or *"Making dal in a pressure cooker"* - Attention understands dish, quantity, cooking method, and heat level.
- **Asks Only When It Matters:** Missing a key detail (like *soaked vs. dry dal* or *soft vs. hard-boiled eggs*)? It asks one quick question before starting.
- **Stage-by-Stage Awareness:** Breaks dishes into real culinary stages (e.g., *Water Heating → Rice Boiling → Simmering → Ready*) and pops up a brief **2.5-second status notification** at each transition.
- **Multi-Dish Command Center:** Run **Rice**, **Dal**, **Aloo Sabji**, and **Masala Chai** simultaneously - each with its own independent countdown, progress ring, and stage alerts.
- **Hands-Free Voice Control & Natural Spoken Alerts:** Speaks updates at normal human pace (`TTS`), and listens to hands-free commands like *"check timers"*, *"pause rice"*, *"resume dal"*, or *"stop"*.
- **Persistent Escalating Alarms:** When a dish is ready, the alarm **stays on your screen** with direct **Stop Alarm** and **Snooze +2m** buttons right in the notification shade - no need to unlock or open the app - and repeats every **8 seconds** until you acknowledge it.
- **Works Out of the Box (Zero API Key Needed):** Ships with a fast, offline **Built-in Smart Engine**, with optional **Google Gemini** or **OpenAI-compatible** LLM upgrades in Settings.

---

## Screenshots

<div align="center">

| Home Dashboard | Live Cooking Session |
| :---: | :---: |
| <img src="docs/screenshots/home_dashboard.jpg" alt="Attention Home Dashboard" width="280"/> | <img src="docs/screenshots/cooking_session.jpg" alt="Attention Cooking Session" width="280"/> |
| *Natural-language input, voice mic, & multi-dish overview* | *Circular stage countdown, manual adjustments, & safety guidance* |

</div>

---

## The Experience: Describe → Understand → Cook → Get Notified

```mermaid
sequenceDiagram
    autonumber
    actor Chef as You (In the Kitchen)
    participant UI as Attention App
    participant AI as AI Engine (Built-in / LLM)
    participant Timer as Local Timer & SQLite
    participant Alert as Android Notifications & TTS

    Chef->>UI: "I'm boiling two bowls of rice" (Voice or Text)
    UI->>AI: Interpret dish, quantity, method & stove prefs
    AI-->>UI: Structured JSON (20 min • 3 stages • Safety warnings)
    UI->>Timer: Persist targetEndTimeMs & schedule local alarms
    Note over Timer,Alert: Zero AI dependency from this point on!
    Timer->>Alert: Stage transition → 2.5s brief popup + spoken cue
    Timer->>Alert: Dish ready → Persistent alarm + "Your rice is ready!"
    loop Every 8s until acknowledged
        Alert-->>Chef: Spoken reminder + Stop Alarm / Snooze +2m actions
    end
    Chef->>Alert: Tap "Stop Alarm" directly from notification shade
    Alert->>Timer: Mark completed & move to Cooking History
```

---

## Architecture & Offline-First Reliability

**Critical design rule:** *The AI never runs the clock.* AI is only called once to structure the cooking plan. Every countdown is anchored to wall-clock timestamps (`targetEndTimeMs`) in SQLite and scheduled natively with Android local notifications (`exactAllowWhileIdle`), surviving screen locks, app backgrounding, and restarts.

```mermaid
flowchart LR
    subgraph Presentation["UI Layer (MVVM + Stitch Design System)"]
        H["Home Dashboard"]
        K["My Kitchen"]
        S["Session Detail"]
        HI["Cooking History"]
        SE["Settings"]
    end

    subgraph Domain["Domain & Repository Layer"]
        CR["CookingRepository<br/>(1s Ticker + Escalation)"]
        SR["SettingsRepository"]
    end

    subgraph Services["Data & Platform Services"]
        AI["AiCookingService<br/>(Built-in / Gemini / OpenAI)"]
        DB["DatabaseService<br/>(SQLite / Web Store)"]
        NOTIF["NotificationService<br/>(2.5s Stage + Persistent Alarm)"]
        TTS["TtsService & VoiceService"]
    end

    H --> CR
    K --> CR
    S --> CR
    HI --> CR
    SE --> SR
    H --> AI
    CR --> DB
    CR --> NOTIF
    CR --> TTS
    CR --> SR
```

---

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter (Android & Web) |
| **Architecture** | Layered MVVM + Repository Pattern |
| **Design System** | Warm Ivory (`#FAF8F3`), Caramel Orange (`#D99035`), Dark Brown (`#382719`), Gelasio + Lato + Spline Sans Mono |
| **AI Intelligence** | Built-in Smart Engine (Offline) + Optional Gemini / OpenAI-Compatible REST API |
| **Local Persistence** | SQLite (`sqflite`) & `shared_preferences` |
| **Notifications** | `flutter_local_notifications` + `timezone` (Background `Stop Alarm` / `Snooze +2m`) |
| **Voice I/O** | `speech_to_text` + `flutter_tts` |

---

## Getting Started

### Prerequisites
- Flutter `3.27+`
- Android SDK (API 24+ target, `compileSdk 36`)
- Java 21 (for Android Gradle builds)

### Run Locally
```bash
# Install dependencies
flutter pub get

# Run static analysis & unit tests
flutter analyze && flutter test

# Build release Android APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Optional: Connect Your Own LLM
Attention works immediately without any API key. To use **Google Gemini** or an **OpenAI-compatible** endpoint:
1. Open the **Settings** tab.
2. Under **AI Intelligence Configuration**, choose your provider and paste your API key.
3. If you ever go offline, Attention automatically falls back to the Built-in Smart Engine.

---

<div align="center">

**Attention - Is All You Need**  
*Built so you can focus on cooking, not watching the clock.*

</div>
