# Future Gate

Future Gate is a training and internship platform: students follow courses, sit timed assessments, build a CV and apply to internships, while companies post opportunities and review applicants and admins manage the content.

This repository is the Flutter client.

## What is in the app

- Splash screen and five onboarding screens
- Sign up, sign in with email, Google or Facebook, and password reset
- Student area: home, courses and roadmaps, an assessment list with timed quizzes and results, CV builder and CV upload, internship details with an apply flow, profile, feedback screen, assistant chat
- Company area: post a job, applicant list, CV viewer, analysis page, history
- Admin area: add courses, internships and admins, overview with charts, manage students and companies

## Stack

- Flutter and Dart
- Firebase Auth, Cloud Firestore, Firebase Storage, App Check
- Supabase Storage for uploaded files
- OneSignal push notifications
- Dialogflow for the assistant (`dialog_flowtter`)
- Provider and Riverpod for state, `fl_chart` for the admin charts

## Layout

```
lib/
  main.dart                 entry point: Firebase, Supabase, OneSignal, providers
  firebase_options.dart     Firebase project configuration
  Student Screens/          auth, onboarding, courses, assessments, CV and apply flow, profile, chatbot
  Company Screens/          job posting, applicants, CV viewer, analysis
  Adminscreens/             courses, internships, users, charts
  services/                 shared helpers
```

## Running it

```bash
flutter pub get
flutterfire configure        # writes lib/firebase_options.dart for your own Firebase project
flutter run
```

Two things are needed before the app builds:

- Your own Firebase project. The `firebase_options.dart` here points at the original project, so replace it.
- The asset folders listed in `pubspec.yaml` (`assets/images/`, `assets/icons/`, `assets/videos/`, `assets/dialog_flow_auth.json`). They are not in this repository, so the build fails until you add them.

The app also initialises OneSignal at startup; use your own OneSignal app id and key.

## Data

Content lives in Cloud Firestore, uploads in Firebase Storage and Supabase Storage. There is no separate server in this repository.
