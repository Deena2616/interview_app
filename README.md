# Reminder Notifications App

A Flutter app with 5 repeating reminders — **Water, Tablet, Lunch, Work, Home**
— that pop up as Android heads-up notifications on a repeating interval
(default 30 seconds, adjustable up to 5 minutes), and keep firing even after
the app is closed.

## What You Can Do With This App

- **Set 5 different reminders**: Water, Tablet, Lunch, Work, and Home
- **Adjust notification interval**: From 30 seconds to 5 minutes
- **Toggle reminders on/off**: Enable or disable each reminder individually
- **Start/Stop all reminders**: Control all reminders at once
- **Notifications work in background**: Reminders continue even when app is closed
- **Survives device reboot**: Reminders are restored after phone restart

## How to Use

1. Open the app on your Android device
2. Grant notification permission when prompted
3. For precise 30-second intervals, grant "Alarms & reminders" permission (app will guide you)
4. Adjust the repeat interval using the slider
5. Toggle individual reminders on/off, or use "Start All" / "Stop All" buttons
6. Notifications will appear as pop-ups even when the app is closed

## Requirements

- Android 6.0 or higher
- Notification permission (requested on first launch)
- For best results: Disable battery optimization for this app in Settings

## Customizing Reminders

To add or change reminders, edit the `_reminders` list in `lib/main.dart`. Each reminder needs:
- A unique `id` (number)
- A `key` (string identifier)
- A `title` (displayed in notification)
- A `body` (notification message)
- An `icon` (from Flutter Icons)

## Technical Details

This app uses native Android AlarmManager and NotificationManager via Flutter MethodChannel. No third-party notification packages are used.
