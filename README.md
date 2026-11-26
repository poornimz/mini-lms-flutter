# 📱 Mini LMS (Flutter Edition) — Offline-First Mobile Learning & Certificate Platform

A standalone, full-featured **Learning Management System (LMS)** Android application built from scratch with **Flutter & Dart**. Students can enroll in courses, stream or watch local video lessons, track completion progress automatically, and earn dynamically generated **PDF Certificates**—all running smoothly on-device without requiring an external server.

---

## ✨ Key Features

- **Role-Based Authentication (`Student` & `Instructor`)**
  - Secure user registration and login backed by **SQLite (`sqflite`)** and **SHA-256** password hashing (`crypto`).
  - Persistent login sessions across app restarts using `shared_preferences`.
- **Course & Video Lesson Creation (Instructor Mode)**
  - Instructors can create courses and add ordered video lessons.
  - Supports **both** picking local `.mp4` videos from phone storage (`file_picker` + safe copy into app documents directory) and pasting remote `.mp4` streaming URLs.
- **Interactive Video Player (`video_player` + `chewie`)**
  - Native mobile video playback with fullscreen, scrubbing, and playback controls.
  - **Auto-Completion:** Automatically marks a lesson complete when the video finishes playing, or manually via the **Mark Complete** button.
- **Automated Progress Tracking Logic**
  - Tracks completed lessons per student per course with duplicate-safe storage and unique `(studentId, courseId)` enrollment constraints.
  - Calculates `progressPercentage = Math.round((completed / total) * 100)` and automatically recalculates existing student progress if an instructor adds new lessons later.
- **On-Device PDF Certificate Generation (`pdf` + `open_filex`)**
  - Unlocks at **100% course completion**.
  - Dynamically renders a landscape **Certificate of Completion (PDF)** with the student's name, course title, instructor name, issue date, and unique certificate ID (`LMS-<id>`), then opens it directly on the device.

---

## 🛠️ Tech Stack

| Layer | Technology / Package | Purpose |
| :--- | :--- | :--- |
| **Framework** | Flutter & Dart | Cross-platform native mobile UI |
| **Local Database** | `sqflite`, `path` | Relational SQLite storage (`users`, `courses`, `lessons`, `enrollments`) |
| **Security & Session** | `crypto`, `shared_preferences` | SHA-256 password hashing & persistent user session |
| **Video Playback** | `video_player`, `chewie` | Local file & network MP4 video player |
| **File Management** | `file_picker`, `path_provider` | Picking & persisting lesson videos and PDFs |
| **PDF Certificates** | `pdf`, `open_filex` | On-device PDF certificate rendering & viewing |

> **Companion Web Stack:** While this mobile edition runs completely standalone using SQLite for instant offline usability, **MERN (MongoDB, Express.js, React, Node.js)** remains my go-to stack for cloud-hosted web applications—and this Flutter app's modular service layer (`lib/services/`) can easily swap `LocalDb` for a MERN REST API when multi-device cloud sync is needed.

---

## 📁 Project Structure

```text
mini_lms_flutter/
├── android/
│   ├── app/src/main/AndroidManifest.xml   # Includes INTERNET permission for video URLs
│   └── gradle.properties                  # Includes kotlin.incremental=false for Windows builds
├── lib/
│   ├── services/
│   │   ├── local_db.dart                  # SQLite schema, auth, courses & progress logic
│   │   └── certificate_service.dart       # Landscape PDF certificate generator
│   ├── screens/
│   │   ├── login_screen.dart              # User login screen
│   │   ├── register_screen.dart           # Student/Instructor registration
│   │   ├── dashboard_screen.dart          # Course catalog & progress bars
│   │   ├── create_course_screen.dart      # Instructor course & video uploader
│   │   └── course_player_screen.dart      # Chewie video player, checklist & certificate
│   └── main.dart                          # App entry point & session routing
├── pubspec.yaml
└── README.md
```

---

## 🗄️ SQLite Database Schema

1. **`users`**: `id`, `name`, `email` (unique), `passwordHash`, `role` (`student` | `instructor`)
2. **`courses`**: `id`, `title`, `description`, `instructorId`, `instructorName`
3. **`lessons`**: `id`, `courseId`, `title`, `description`, `videoPath`, `orderIndex`
4. **`enrollments`**: `id`, `studentId`, `courseId`, `completedLessonIds` (JSON array), `progressPercentage` (`0–100`), `isCompleted` (`0` | `1`), `completedAt` *(unique constraint on `(studentId, courseId)`)*

---

## 🚀 Setup, Run & Build Release APK

### Prerequisites
- Flutter SDK (3.x+)
- Android Studio / Android SDK (for building `.apk` or running an Android Emulator)
- VS Code with the **Flutter** & **Dart** extensions

### 1. Install Dependencies
```powershell
flutter pub get
```

### 2. Run in Debug Mode (VS Code)
1. Connect an Android phone (with **USB Debugging** enabled) or launch an Android Emulator (`Ctrl + Shift + P` → **Flutter: Launch Emulator**).
2. Open `lib/main.dart` and press **`F5`** (or run `flutter run`).

### 3. Build Installable Release `.apk`
```powershell
flutter clean
flutter pub get
flutter build apk --release
```
The compiled Android APK will be generated at:
```text
build/app/outputs/flutter-apk/app-release.apk
```

> **Windows Build Tip:** If building from a secondary drive (e.g., `D:\`) while Flutter SDK is on `C:\`, ensure `kotlin.incremental=false` is present in `android/gradle.properties` to prevent Kotlin incremental cache lock errors.

---

## 📱 How to Use the App

1. **Register an Instructor:** Open the app → tap **Register** → select role **Instructor**.
2. **Create a Course:** Tap **`+`** in the top-right bar → enter course title & description → pick `.mp4` videos from your phone (or paste a video URL) → tap **Done**.
3. **Learn as a Student:** Log out → register a **Student** account → tap **Enroll Now** on a course.
4. **Track Progress & Earn Certificate:** Watch lessons to completion (or tap **Mark Complete**). At **100%**, tap **Download Certificate (PDF)** to generate and open your certificate.

---

## 🔮 Future Improvements

- Cloud sync via **MERN REST API** or **Firebase** so students across different devices share courses in real time.
- Lesson quizzes & minimum passing score requirements before certificate unlock.
- QR code verification embedded inside generated PDF certificates.
