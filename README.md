# My Event Planner - Flutter

A simple Flutter application for managing events (assignment implementation).

## Features implemented
- Tab navigation with 3 tabs: Daftar Event, Tambah Event, Media.
- Add/Edit/Delete events using a form (TextField, DatePicker, TimePicker, Dropdown).
- Camera photo and video capture via image_picker (camera).
- Persistent storage with path_provider saving events to `events.json`.
- ListView.builder for event listing.
- PopupMenuButton for edit/delete.
- SnackBar and Dialog confirmations.
- Animated transitions use standard Material navigation; AnimatedSwitcher can be added.

## How to run
1. Install Flutter SDK: https://flutter.dev
2. Create a new project or extract this folder.
3. Run `flutter pub get`.
4. Run on device/emulator: `flutter run`.

Notes:
- You need permissions set for camera/storage on Android/iOS. See `image_picker` docs.
- This repo is prepared as example code for the assignment. I cannot push to GitHub from this environment; please copy the project into your machine or extract the zip.

