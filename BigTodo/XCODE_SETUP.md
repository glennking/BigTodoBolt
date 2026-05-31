# BigTodo — Xcode Project Setup Guide

## Prerequisites
- Xcode 15 or later
- macOS 14 (Sonoma) or later
- An Apple Developer account (free works for device testing)

---

## Step 1: Create the Xcode Project

1. Open Xcode → **File → New → Project**
2. Choose **iOS → App**
3. Fill in:
   - **Product Name:** `BigTodo`
   - **Team:** Select your Apple Developer team
   - **Organization Identifier:** `com.bigtodo`
   - **Bundle Identifier:** `com.bigtodo.app`
   - **Interface:** SwiftUI
   - **Language:** Swift
   - **Storage:** None (we add SwiftData manually)
4. Click **Next**, choose your save location, click **Create**

---

## Step 2: Set Minimum Deployment Target

1. Click the **BigTodo** project in the Navigator
2. Select the **BigTodo** target
3. Under **General → Deployment Info**, set **Minimum Deployments** to **iOS 17.0**

---

## Step 3: Add the Source Files

Delete the auto-generated `ContentView.swift` and `BigTodoApp.swift` files, then add all the files from this repository maintaining the folder structure:

```
BigTodo/
├── App/
│   ├── BigTodoApp.swift
│   └── AppDelegate.swift
├── Models/
│   ├── TodoItem.swift
│   ├── AudioSession.swift
│   └── Transcription.swift
├── Services/
│   ├── AudioRecorderService.swift
│   ├── SpeechRecognizerService.swift
│   ├── TodoExtractorService.swift
│   ├── TranscriptionPipelineService.swift
│   └── SupabaseSyncService.swift
├── Views/
│   ├── ContentView.swift
│   ├── Tasks/
│   │   ├── TasksView.swift
│   │   ├── TodoRowView.swift
│   │   └── AddTodoView.swift
│   ├── Recording/
│   │   ├── RecordingView.swift
│   │   └── SessionRowView.swift
│   └── Settings/
│       └── SettingsView.swift
├── Utilities/
│   └── FilterChip.swift
└── Resources/
    ├── Info.plist
    └── BigTodo.entitlements
```

To add files: **File → Add Files to "BigTodo"** (or drag into the Navigator).
Create **Groups** (folder icons) matching the structure above for cleanliness.

---

## Step 4: Configure Info.plist

1. Select the **BigTodo** target → **Info** tab
2. Make sure the following keys exist (copy from `Resources/Info.plist` if not):
   - `NSMicrophoneUsageDescription`
   - `NSSpeechRecognitionUsageDescription`

**OR** replace the auto-generated `Info.plist` with the one from `Resources/Info.plist`.

---

## Step 5: Configure Entitlements

1. In the **BigTodo** target → **Signing & Capabilities** tab
2. Click **+ Capability**
3. Add **Background Modes**
4. Check **Audio, AirPlay, and Picture in Picture**
5. Also add the `BigTodo.entitlements` file:
   - **File → Add Files to "BigTodo"** → select `BigTodo.entitlements`
   - In target settings → **Build Settings** → search `Code Signing Entitlements`
   - Set the value to `BigTodo/BigTodo.entitlements`

---

## Step 6: Add SwiftData Framework

SwiftData is included with iOS 17+ SDK automatically. No manual linking needed.
Just ensure `import SwiftData` compiles — it should with iOS 17 deployment target.

---

## Step 7: Add Speech Framework

1. Select the **BigTodo** target → **General** tab
2. Scroll to **Frameworks, Libraries, and Embedded Content**
3. Click **+**
4. Search for `Speech.framework` → **Add**

NaturalLanguage.framework is also needed for `TodoExtractorService`:
5. Click **+** again, search `NaturalLanguage.framework` → **Add**

---

## Step 8: Build Settings — Combine Import

`ContentView.swift` uses `Combine` via `Set<AnyCancellable>`. Make sure Combine is importable (it is by default in iOS 17 SDK).

---

## Step 9: Build and Run

1. Select a **Simulator** or connected device running iOS 17+
2. Press **Cmd+B** to build
3. Press **Cmd+R** to run

On first launch, the app will request:
- Microphone permission
- Speech recognition permission

---

## Architecture Overview

```
BigTodoApp
  └── AppDelegate (manages AudioRecorderService + SpeechRecognizerService lifecycle)
  └── ContentView (TabView: Tasks | Recording | Settings)
        ├── TasksView — SwiftData @Query for TodoItems, add/complete/delete
        ├── RecordingView — start/stop recording, live transcript, session history
        └── SettingsView — permissions status, Supabase sync trigger, clear data

Data Flow:
  AudioRecorderService → records .m4a chunks
      ↓ newSessionPublisher (Combine)
  TranscriptionPipelineService
      ↓ SpeechRecognizerService.transcribeFile()
      ↓ TodoExtractorService.extract()
      ↓ Inserts TodoItem + Transcription into SwiftData ModelContext
      ↓ (background) SupabaseSyncService syncs unsynced rows to Supabase
```

---

## Supabase Database

The Supabase schema has already been applied with:
- `audio_sessions` table
- `transcriptions` table
- `todos` table

All tables have Row Level Security enabled. To use authenticated sync, wire in
Supabase Auth — currently the sync service uses the anon key which will be blocked
by RLS until a user row is present. Add auth to `SupabaseSyncService` or set a
service-role key for development testing.
