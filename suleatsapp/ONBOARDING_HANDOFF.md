# SulEats onboarding handoff

## Run the standalone preview

Run these commands from `suleatsapp`.

```sh
flutter pub get
flutter run -d chrome -t lib/dev/onboarding_preview.dart
```

The preview starts at Splash, then shows the three onboarding pages and Welcome. It uses in-memory completion and labeled mock destinations, so refreshing resets the first-run scenario. Use `--dart-define=SULEATS_ONBOARDING_PREVIEW=returning` to open Welcome, or `--dart-define=SULEATS_ONBOARDING_PREVIEW=authenticated` to open the mock Home destination. The preview has no Firebase initialization.

## Integrate with Clarissa’s startup and authentication flow

1. Bring the `lib/onboarding/` directory, `assets/onboarding/`, and the onboarding declarations in `pubspec.yaml` into Clarissa’s branch. If that branch already registers the same Plus Jakarta Sans family, keep one font declaration and one copy of the assets. Run `flutter pub get` to resolve `shared_preferences` and regenerate the applicable plugin registration.
2. In the existing startup gate, keep the current authentication stream and session handling. Import `onboarding/onboarding_startup.dart` and put this widget at the root after application initialization. Pass `null` until the initial session is known so the splash remains visible. Once resolved, pass the actual signed-in state. Keep the widget at the same position in the tree when the session changes.

   ```dart
   return OnboardingStartup(
     isAuthenticated: sessionIsLoading ? null : currentUser != null,
     homeBuilder: (_) => const HomeScreen(),
     onCreateAccount: openRegistration,
     onLogin: openLogin,
     onExplore: openGuestExperience,
   );
   ```

3. Supply Clarissa’s existing handlers as `void Function(BuildContext)` callbacks. Wire `openRegistration` to her registration entry point, `openLogin` to her login entry point, and `openGuestExperience` to her guest Explore entry point. Use the existing guest mode or guest route semantics. Where authentication is opened above the root, use the existing success handling to dismiss the authentication route and reveal Home after the auth stream changes. Verify Back from login, registration, and guest exploration returns to Welcome. The onboarding module creates no production routes.
4. The default `OnboardingPreferences` reads and writes the device-local boolean `suleats.onboarding.completed` using `SharedPreferencesAsync`. Skip and Get started both await the write before moving to Welcome. Returning logged-out users with completion go to Welcome. An authenticated session takes precedence and goes straight to Home. If Clarissa already has her own splash or gate, she can instead use `OnboardingScreen(onComplete: ...)` and `WelcomeScreen(onCreateAccount: ..., onLogin: ..., onExplore: ...)` directly with the same store and ordering.
5. Smoke-test a clean installation, a second launch after Skip, a second launch after Get started, a returning authenticated session, and all three Welcome destinations. Confirm the latest auth flow clears any login/registration overlay when transitioning to Home.

```sh
flutter test test/onboarding_test.dart
flutter analyze
```

## Assets and attribution

- `assets/logo/logo_name.png` is the repository’s official SulEats logo.
- `assets/fonts/plus_jakarta_sans/` contains the existing SulEats font assets and the upstream SIL Open Font License.
- `assets/onboarding/` contains original images generated with built-in ImageGen for this preview. The photos depict illustrative food. The map, pins, cards, labels, and controls are drawn as Flutter widgets rather than embedded in imagery.

### ImageGen prompts

- `inasal.jpg` — A single asset for a SulEats onboarding Flutter interface: wide landscape editorial Filipino chicken inasal photo, overhead slightly angled close-up, glazed charred grilled chicken and rice, wooden plate, bowl of reddish dipping sauce at left, warm restaurant lighting, natural real-food texture, amber and espresso palette. Fill the frame, crop-safe in a 3:1 wide banner, no text, people, graphic overlays or logos. The attached UI mockup is a style reference only; generate only the standalone food photo.
- `siomai.jpg` — A single square editorial food photo for the SulEats onboarding eatery-card preview. Three golden Filipino siomai dumplings in a rustic dark bowl, photographed close up with warm ambient light, isolated by framing, muted espresso and burnt-orange highlights, natural realistic food, no words, hands, logos or overlay. Crop-safe central subject.
- `budget-bowl.png` — Single transparent-background app illustration for SulEats. Only a compact orange bowl of Filipino rice, glazed meat, half egg and greens, a few peach steam curls above. Friendly polished warm flat illustration with subtle shading, matching the clean orange bowl in the supplied UI mockup. Centered standalone object, full silhouette with alpha, no text, frame, UI or shadow backdrop.
- `eatery-stall.png` — Single transparent-background app illustration for SulEats. Only a compact Filipino food stall with a warm orange and peach striped awning, cream counter, small green plants on both sides, and a simple fork and spoon emblem. Clean warm flat illustration with subtle shading, like the supplied mockup. Centered standalone object, full silhouette with alpha, no lettering, UI or scene backdrop.
- `community-bubbles.png` — Single transparent-background app illustration for SulEats. Only a compact pair of overlapping rounded orange and peach chat bubbles with five small white stars and white fork and spoon marks, a few small orange sparkle strokes above. Clean playful warm flat illustration with subtle shading, like the supplied mockup. Centered standalone object, full silhouette with alpha, no words or UI.
