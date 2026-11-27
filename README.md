# 🔎 Back2Me 

<p align="center">
  <img src="assets/icon/icon.png" alt="Back2Me icon" width="120" height="120"/>
</p>

<p align="center">
  A Flutter app that helps university students report, search, and recover lost & found items on campus, with real-time chat between students.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-blue?logo=flutter" />
  <img src="https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-orange?logo=firebase" />
  <img src="https://img.shields.io/badge/Images-Cloudinary-3448C5?logo=cloudinary" />
  <img src="https://img.shields.io/badge/Platform-Android-green" />
</p>

---

## 💡 The Idea

Every day students lose things on campus: phones, wallets, keys, ID cards, laptops. There is no single place to look for them, so people end up asking around in group chats and the item often never returns.

**Back2Me is a campus-wide board for lost and found items.**

- Lost something? Post it with a photo, color, and the last place you saw it.
- Found something? Post it with a photo and where you found it.
- Anyone can search and filter the feed, and message the post owner directly in the app.
- When the item is back with its owner, the post is closed and disappears from the feed.

---

## 🎬 Demo & Download

| | Link |
|---|---|
| ▶️ **Demo video** | [Watch the demo](https://drive.google.com/file/d/1ekEEq-Idzq5bd9-CWPX_euf8zYcJ4Dui/view?usp=sharing) |
| 📥 **Download APK** | [Download Back2Me.apk](https://drive.google.com/file/d/1HGI9kaXU_cV1bEixYEUnVNO3Hl2KsJiW/view?usp=sharing) |

> To install the APK on Android, allow **Install unknown apps** for your browser or file manager when prompted.

---

## ✨ Features

| Feature | Description |
|---|---|
| 🚀 **Splash & Onboarding** | Animated splash screen; onboarding is shown only the first time |
| 🔐 **Auth** | Email/password sign up and login with Firebase Auth |
| 👤 **Student Profile** | Name, department, semester, phone, profile photo |
| 🏠 **Home Feed** | All active posts as image cards with a Lost/Found badge and "time ago" |
| 🔍 **Search & Filters** | Search by name/description, filter by type (Lost/Found), category chips, and campus area |
| 📦 **Post an Item** | Lost or found, with photo, color, area, and category |
| 📋 **My Posts** | Manage your posts and update status: Active → Claimed → Resolved |
| 💬 **Real-time Chat** | 1-on-1 messaging about a post, with an unread indicator |
| 🖼️ **Image Upload** | Post and profile photos hosted on Cloudinary (free tier) |
| ✏️ **Edit Profile** | Update your info anytime from the My Posts tab |

---

## 🛠️ Tech Stack

| Part | Technology |
|---|---|
| App | Flutter / Dart |
| Authentication | Firebase Authentication |
| Database & real-time chat | Cloud Firestore |
| Image hosting | Cloudinary (unsigned upload, no credit card needed) |

> Firebase Storage is **not** used, because it requires the paid Blaze plan.

---

## 🏗️ Project Structure

```
lib/
├── main.dart                      # App entry, theme, routes
├── models/
│   ├── user_model.dart
│   └── post_model.dart
├── services/
│   ├── firebase_service.dart      # Auth, Firestore CRUD, chat
│   ├── cloudinary_service.dart    # Image upload to Cloudinary
│   └── storage_service.dart       # Local SharedPreferences helpers
└── screens/
    ├── splash_screen.dart         # Splash + session check + redirect
    ├── on boarding.dart           # Shown once for new users
    ├── login_screen.dart
    ├── signup_screen.dart
    ├── profile_setup_screen.dart  # First-time setup + edit mode
    ├── home_screen.dart           # Feed, post card, bottom navigation
    ├── create_post_screen.dart    # Create & edit posts
    ├── post_detail_screen.dart    # Full post view + chat entry
    ├── my_posts_screen.dart       # Your posts + status
    ├── chat_screen.dart           # 1-on-1 chat
    └── chats_screen.dart          # Conversations list
```

---

## 🗺️ App Flow

```
Splash Screen
    │
    ├── Not logged in
    │       ├── First launch ──→ Onboarding ──→ Login / Sign up ──→ Profile Setup ──→ Home
    │       └── Returning ─────→ Login
    │
    ├── Logged in, profile incomplete ──→ Profile Setup ──→ Home
    │
    └── Logged in ──→ Home
                        │
          ┌─────────────┼─────────────┐
          │             │             │
        Feed         My Posts       Chats
          │             │             │
     Post Detail    Edit Profile   Chat Screen
          │
     Chat Screen
```

---

## 🗄️ Data Model (Firestore)

| Path | Content |
|---|---|
| `users/{uid}` | Student profile |
| `posts/{postId}` | Lost/found posts (type, status, category, area, color, image URLs, owner info) |
| `chats/{chatId}` | Conversation info: participants, last message, unread flags |
| `chats/{chatId}/messages/{id}` | The messages |

- **Post status:** `active` → `claimed` → `resolved` (resolved posts are hidden from the feed).
- **Chat ID:** the two user IDs sorted alphabetically and joined with `_`, so each pair of users has exactly one conversation.
- When you open a post and start a chat, the message is pre-filled: *"Can I get more info about your {item name}?"*

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK 3.x
- Android Studio or VS Code
- A Firebase project (free Spark plan is enough)
- A Cloudinary account (free)

### 1. Clone and install

```bash
git clone https://github.com/maialielslik-cloud/Back2Me.git
cd Back2Me
flutter pub get
```

### 2. Set up Firebase

1. Create a project in the [Firebase Console](https://console.firebase.google.com).
2. Add an **Android app** with the package name `com.mai.back2me` (or your own, see the note below).
3. Download `google-services.json` and place it at `android/app/google-services.json`.
4. Generate the Firebase options file (it is not committed to the repo):

```bash
dart pub global activate flutterfire_cli
flutterfire configure --out=lib/services/firebase_options.dart
```

5. Enable these services:

| Service | Where |
|---|---|
| **Authentication** | Build → Authentication → Sign-in method → **Email/Password** |
| **Firestore Database** | Build → Firestore Database → Create database |

> If you change the package name, update `namespace` and `applicationId` in `android/app/build.gradle.kts`, move `MainActivity.kt` to the matching folder, and download a new `google-services.json`.

### 3. Firestore index

Go to **Firestore → Indexes → Composite → Add index**:

```
Collection: posts
Fields:     userId (Ascending)  +  timestamp (Descending)
```

If a query needs an index, Firebase prints a direct link in the terminal that creates it for you.

### 4. Set up Cloudinary (free image hosting)

1. Sign up at [cloudinary.com](https://cloudinary.com) (no credit card).
2. Copy your **Cloud name** from the dashboard.
3. Go to **Settings → Upload → Upload presets → Add upload preset** and set **Signing mode** to **Unsigned**. Copy the preset name.
4. Open `lib/services/cloudinary_service.dart` and fill in:

```dart
static const String _cloudName = 'YOUR_CLOUD_NAME';
static const String _uploadPreset = 'YOUR_UNSIGNED_PRESET';
```

### 5. Run

```bash
flutter run
```

---

## 📦 Main Dependencies

```yaml
firebase_core
firebase_auth
cloud_firestore
http                  # Cloudinary upload
google_fonts
image_picker
shared_preferences
uuid
intl
timeago
```

---

## 🔒 Security Notes

> ⚠️ **Do not push these files to a public repo:**
> - `android/app/google-services.json`
> - `lib/services/firebase_options.dart`
> - `ios/Runner/GoogleService-Info.plist`
> - `android/key.properties`
> - any `.env` files

Make sure they are listed in `.gitignore`.

The Cloudinary upload preset is **unsigned**, so anyone who knows the cloud name and preset name can upload to your account. That is fine for a learning/demo project; for production, upload through a backend that signs requests. You can also limit allowed formats and file size in the preset settings.

### Suggested Firestore rules

Start from these instead of test mode, and test sign up, posting, and chat after publishing:

```js
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    match /users/{userId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
    }

    match /posts/{postId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if request.auth != null
                            && request.auth.uid == resource.data.userId;
    }

    match /chats/{chatId} {
      allow read, update: if request.auth != null
                          && request.auth.uid in resource.data.participants;
      allow create: if request.auth != null
                    && request.auth.uid in request.resource.data.participants;

      match /messages/{msgId} {
        allow read, create: if request.auth != null
          && request.auth.uid in
             get(/databases/$(database)/documents/chats/$(chatId)).data.participants;
      }
    }
  }
}
```

---

## 🧰 Troubleshooting

| Problem | Fix |
|---|---|
| `google-services.json is missing` | Download it from Firebase and place it in `android/app/` |
| `No matching client found for package name` | The package name in Firebase must match `applicationId` |
| Posts don't load in My Posts | Create the composite index from step 3 |
| `Cloudinary upload failed` | Check the cloud name, and that the preset is **Unsigned** |
| Build runs out of memory | Lower `org.gradle.jvmargs` in `android/gradle.properties` (e.g. `-Xmx1536m`) |

---

## 🙏 Acknowledgements

Back2Me started from the open-source **Campus Lost & Found** app by **Ali Hassan** (MIT License). This version adds a redesigned UI (splash, onboarding, new home feed and post cards), Cloudinary image hosting instead of Firebase Storage, and a new package name and branding.

---

## 👩‍💻 Developer

**Mai**
Flutter Developer · Computer Science student

---

## 📄 License

This project is based on the open-source **Campus Lost & Found** app by Ali Hassan, whose README states that it is released under the **MIT License**.

---

<p align="center">Made with ❤️ for university students</p>
