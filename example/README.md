# Spring UI example

The example app for the `spring_ui` package: every widget demo in its
strict per-type category (Navigation Bars, Tabs, Toggles, and so on),
with search, 36 colour palettes, and a pull-cord bulb for day/night.

## Run

```sh
cd example
flutter pub get
flutter run --release
```

If the platform folders are missing (fresh checkout), generate them
first — back up `lib/main.dart`, then:

```sh
flutter create --platforms=ios,android .
```

## App icon and name

The app shows on the home screen as **Spring UI** with a premium icon:
a white spring coil and bouncing accent ball inside a liquid-glass
rounded square on the Spring Blue navy gradient. Vector source:
[`assets/icon/spring_ui_icon.svg`](assets/icon/spring_ui_icon.svg).

The `ios/` and `android/` folders are local to each machine and the
icon PNGs are binary, so they are not committed. One dependency-free
script renders every icon size into the local platform folders and
sets the display name (`CFBundleDisplayName` on iOS, `android:label`
on Android) to "Spring UI":

```sh
cd example
dart tool/generate_app_icon.dart
flutter run --release
```

Run it once after pulling, and again whenever the platform folders
are regenerated.
