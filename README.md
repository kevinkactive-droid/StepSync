# StepSync 🦶

A Flutter-based walk tracker app that tracks your steps, routes, and walking history using Mapbox for map rendering.

## Features
- 📍 Real-time walk tracking with GPS
- 🗺️ Interactive map powered by Mapbox
- 📊 Walking history and statistics
- 📅 Calendar view of past walks
- 👤 User profile management
- 📸 Photo sync gallery
- 🔔 Walk reminders

## Getting Started

### Requirements
- Flutter SDK
- Android Studio or VS Code
- A Mapbox account

### Mapbox Setup
This project requires a **Mapbox API token** to display the map.

1. Go to [mapbox.com](https://mapbox.com) and create a free account
2. Copy your **Public Token** (starts with `pk.`) and **Secret Token** (starts with `sk.`)
3. Open `lib/main.dart` and find line 21:
```dart
   MapboxOptions.setAccessToken('YOUR_MAPBOX_TOKEN_HERE');
```
   Replace with your public token.

4. Open `android/app/src/main/AndroidManifest.xml` and find:
```xml
   android:value="YOUR_MAPBOX_TOKEN_HERE"
```
   Replace with your public token.

5. Open `android/gradle.properties` and find:
```
   MAPBOX_DOWNLOADS_TOKEN=YOUR_MAPBOX_DOWNLOADS_TOKEN_HERE
```
   Replace with your secret token.

### Run the app
```bash
flutter pub get
flutter run
```
