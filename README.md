# ARZU AI Studio 🎨

> A cross-platform AI workspace — chat with Gemini, render answers with highlighted code, work with files, and export results. One Flutter codebase, every platform.

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Gemini](https://img.shields.io/badge/Gemini-Vertex_AI-8E75B2?logo=googlegemini&logoColor=white)
![Go](https://img.shields.io/badge/Go-00ADD8?logo=go&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)
![License](https://img.shields.io/badge/License-MIT-green)

Generic chatbots have weak code rendering and no file workflow. ARZU AI Studio is a polished, ChatGPT-style workspace: rich AI conversations with Markdown and syntax-highlighted code blocks, drag-and-drop file input, synced history, and archive export — running on phone, desktop, and web, backed by a small Go service.

## ✨ Features
- 💬 **Gemini-powered chat** via Firebase Vertex AI
- 🎨 Markdown answers with `flutter_highlighter` code blocks
- 📎 Drag-and-drop **file input** and archive export
- 🔐 Firebase Auth + Firestore synced history
- 🖥️ Runs on Android, iOS, web, macOS, Windows, Linux

## 🛠️ Tech Stack
- **Languages:** Dart (app), Go (backend)
- **Framework:** Flutter (all platforms)
- **State:** Riverpod
- **AI:** firebase_vertexai (Gemini)
- **Auth / Data:** firebase_auth, google_sign_in, cloud_firestore, Remote Config
- **Files:** file_picker, desktop_drop, pasteboard, archive

## 📁 Project Structure
```
lib/
├── models/      # chat / message / user models
├── providers/   # Riverpod state (chat, auth, settings)
├── services/    # Vertex AI client, Firestore, auth, export
├── ui/          # chat screens, editors, widgets
├── utils/
└── main.dart
backend/         # Go service (main.go, go.mod)
```

## 🚀 Getting Started
```bash
flutter pub get
flutter run                          # development (any platform)
flutter build web --release          # then: firebase deploy --only hosting
flutter build macos --release        # / windows / linux / apk / ipa

cd backend && go build               # run the backend service
```

---

<div align="center">

**Powered by [ARZUCODER](https://arzucoder.uz)** ⚡

</div>
