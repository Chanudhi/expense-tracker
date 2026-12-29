# Pennyfox

A cute, private, offline expense tracker built with Flutter, with a fox who keeps an eye on your money.
All data stays on your device (`shared_preferences`). No account, no server.

- Income, expenses and savings, with calendar week / month / year views
- Monthly budgets, a month-end forecast and personalised tips
- A 3D-style animated fox that reacts to how your month is going
- Floating tab bar, custom popups and toasts, animated splash and paw loader
- Dark and light themes, currency picker, CSV export

```
flutter pub get
flutter run
flutter test
```

Fonts (Fredoka, Nunito) are bundled under `assets/fonts` (SIL Open Font License).
The app name lives in `lib/theme.dart` (`kAppName`).
