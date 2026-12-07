<div align="center">

# 📚 Readora

### A bilingual (English / বাংলা) EPUB reading app with a subscription model, built with Flutter & Supabase

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Backend-Supabase-3ECF8E?logo=supabase&logoColor=white)
![Material 3](https://img.shields.io/badge/UI-Material%203-6254B3)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)
![i18n](https://img.shields.io/badge/i18n-EN%20%7C%20BN-4CAF7A)

</div>

---

## Table of Contents

1. [Overview](#overview)
2. [Feature Highlights](#feature-highlights)
3. [Screens & User Flow](#screens--user-flow)
4. [Tech Stack](#tech-stack)
5. [Architecture](#architecture)
6. [Project Structure](#project-structure)
7. [Frontend Deep Dive](#frontend-deep-dive)
8. [The EPUB Reader Engine](#the-epub-reader-engine)
9. [Backend Deep Dive (Supabase)](#backend-deep-dive-supabase)
10. [State Management](#state-management)
11. [Offline-First Strategy](#offline-first-strategy)
12. [Security Model](#security-model)
13. [Error Handling](#error-handling)
14. [Internationalization](#internationalization)
15. [Theming & Design System](#theming--design-system)
16. [Getting Started](#getting-started)
17. [Roadmap](#roadmap)
18. [Engineering Decisions](#engineering-decisions)
19. [Author](#author)

---

## Overview

**Readora** is a full-featured mobile reading platform. Users browse a catalogue of
100 public-domain classics, read them in a custom-built EPUB reader, track daily reading
goals and streaks, and can unlock premium titles through a subscription.

The app was designed with a Bangla-speaking audience in mind: the entire interface is
available in **English and Bangla**, the reader includes **English → Bangla translation**
and a **dictionary look-up**, and pricing is shown in **Bangladeshi Taka (৳)**.

It is a complete vertical slice of a real product: authentication, remote catalogue,
private file delivery, entitlement checks, offline downloads, reading analytics,
legal pages and account deletion.

| | |
|---|---|
| **Codebase** | ~10,000 lines of Dart across 39 files |
| **Catalogue** | 100 books (novels, poetry, children, philosophy, science, history, self-help) |
| **Languages** | English, Bangla (UI + fonts) |
| **Backend** | Supabase (Auth, Postgres + RLS, Storage, RPC) |
| **Plans** | Monthly ৳99 · Yearly ৳799 |

---

## Feature Highlights

### 📖 Reading experience
- **Custom EPUB reader** – parses EPUB files on-device (in a background isolate) and renders them natively as Flutter widgets, no WebView.
- **Continuous scroll reading** with virtual page numbers and resume-where-you-left-off.
- **Typography controls** – font size, serif / sans-serif, line height, side margins, justified text, one-tap reset.
- **Three reading themes** – Light, Dark and Sepia, independent from the app theme.
- **Table of contents, bookmarks and in-book full-text search.**
- **Paragraph highlights and personal notes** (long-press any paragraph).
- **Translate to Bangla** (paragraph level) and **word definitions** from inside the reader.
- **"Minutes left" estimate** based on characters remaining.
- **Screen wake-lock** while reading.

### 🎯 Engagement
- **Daily reading goal** (minutes) with progress card and **reading streak**.
- **Idle-aware reading timer** – time only counts when the app is in the foreground *and* the user has interacted in the last 90 seconds.
- **Continue Reading** shelf, reading history, books started / finished / pages read stats.
- **Wishlist**, **ratings & reviews**.

### 💎 Monetisation
- **Free / Premium catalogue** with lock screens.
- **Server-verified entitlement** – premium status is read from the database, never trusted from the client.
- **Pricing page** with monthly and yearly plans and subscription status (active / cancelled with grace until period end).

### 🔐 Accounts
- Email + password sign-up / sign-in.
- **Google Sign-In** through OAuth and a deep link.
- **Password reset through an emailed one-time code** (OTP) – no fragile deep-link dependency.
- **In-app account deletion** backed by a server-side RPC that removes the account and all associated rows (GDPR / Play Store compliant).

### 📴 Offline & resilience
- **Download books** for offline reading.
- Catalogue is cached locally and refreshed in the background.
- Human-readable network errors (offline, timeout, server, corrupt file, premium required).

---

## Screens & User Flow

```mermaid
flowchart LR
    A[Splash] --> B{First launch?}
    B -- yes --> C[Onboarding]
    B -- no --> D
    C --> D[Main Shell]
    D --> E[Home]
    D --> F[Explore]
    D --> G[Library]
    D --> H[Profile]
    E --> I[Book Details]
    F --> I
    G --> I
    I --> J{Premium book?}
    J -- no --> K[EPUB Reader]
    J -- yes --> L{Subscribed?}
    L -- yes --> K
    L -- no --> M[Pricing]
    H --> N[Settings]
    H --> O[Login / Sign-up]
    O --> P[Forgot password - OTP]
    N --> Q[Privacy / Terms / About]
```

| Screen | Responsibility |
|---|---|
| **Splash** | Lottie logo animation, routes to onboarding or home |
| **Onboarding** | Three illustrated slides (SVG) with page indicator, shown once |
| **Home** | Greeting, search, daily-goal card, continue reading, categories, recommended / free / premium shelves |
| **Explore** | Category filtering and search across the catalogue |
| **Library** | Tabbed view of the user's books (downloads, wishlist, progress) |
| **Book Details** | Cover, description, author, rating & reviews, download, wishlist, open |
| **EPUB Reader** | The core reading experience (see below) |
| **Pricing** | Plan comparison, purchase flow, subscription status |
| **Profile** | Account info, reading stats, history, subscription, logout / cancel |
| **Settings** | Theme, language, reading mode, daily goal, legal links |
| **Login / Forgot password** | Email, Google, OTP-based reset |
| **Legal** | Privacy Policy, Terms of Service and About, rendered from structured content |

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter (Material 3), Dart |
| **Backend-as-a-Service** | `supabase_flutter` – Auth, Postgres, Storage, RPC |
| **Local persistence** | `shared_preferences`, `path_provider` (file storage for downloads) |
| **EPUB processing** | `archive` (unzip), `html` (DOM parsing) |
| **Reader scrolling** | `scrollable_positioned_list` (jump to any paragraph) |
| **Networking** | `http` |
| **Images** | `cached_network_image`, `flutter_svg` |
| **Animation** | `lottie`, `smooth_page_indicator`, custom animated gradients |
| **Typography** | `google_fonts` – Poppins (EN) and Hind Siliguri (BN) |
| **Device** | `wakelock_plus` |
| **i18n** | `flutter_localizations` + custom string tables |

### External APIs
- **MyMemory** – English → Bangla machine translation (planned migration to a Supabase Edge Function to hide keys and enforce limits).
- **dictionaryapi.dev** – English word definitions.
- **Project Gutenberg** – source of the public-domain EPUBs and covers.

---

## Architecture

Readora follows a **layered, feature-first architecture** with a clear separation between
UI, state, and data access.

```mermaid
flowchart TB
    subgraph Presentation
        F[features/* pages]
        W[shared/widgets]
    end
    subgraph State
        S[core/state - ChangeNotifier controllers]
    end
    subgraph Data
        R[BookRepository]
        SV[Services: BookFile, Payment, Translate]
        M[Models]
    end
    subgraph External
        SB[(Supabase)]
        LS[(Local storage)]
        API[Dictionary / Translate APIs]
    end

    F --> W
    F --> S
    F --> R
    F --> SV
    S --> LS
    S --> SB
    R --> SB
    R --> LS
    SV --> SB
    SV --> API
    R --> M
```

**Principles applied**

- **Feature-first folders** – each feature owns its screens; shared UI lives in `shared/`.
- **Repository pattern** – screens ask `BookRepository` for books and never care whether the source is Supabase, the offline cache or the built-in list.
- **Service layer** – file delivery, payments and translation are isolated behind small service classes, so each can be swapped without touching UI.
- **Single source of truth for payments and access** – `PaymentService` and `BookFileService` are the only places that touch purchasing and entitlement.
- **Graceful degradation** – every network dependency has a fallback.

---

## Project Structure

```
lib/
├── main.dart                         # Bootstrap: state init, Supabase init, catalogue load, app root
│
├── core/
│   ├── constants/
│   │   ├── app_assets.dart           # Asset paths (Lottie, SVG)
│   │   └── app_colors.dart           # Named colour palette + gradients
│   ├── l10n/
│   │   └── strings.dart              # English & Bangla string tables, context.tr()
│   ├── state/
│   │   └── app_state.dart            # Settings, auth, progress, bookmarks, highlights,
│   │                                 #   wishlist, reviews, goals/streak, downloads
│   ├── theme/
│   │   └── app_theme.dart            # Light / dark Material 3 themes, per-language fonts
│   └── network_error.dart            # Error classification → user-friendly messages
│
├── data/
│   ├── models/
│   │   └── book.dart                 # Book entity
│   ├── repositories/
│   │   └── book_repository.dart      # Catalogue: cache → Supabase → built-in fallback
│   └── services/
│       ├── book_file_service.dart    # Access check, signed URLs, memory cache, downloads
│       ├── payment_service.dart      # Purchase entry point (demo / server-verified)
│       └── translate_service.dart    # Chunked EN→BN translation with rate-limit handling
│
├── features/
│   ├── splash/                       # Animated splash
│   ├── onboarding/                   # First-run walkthrough
│   ├── shell/                        # Bottom navigation (Home / Explore / Library / Profile)
│   ├── home/                         # Dashboard
│   ├── explore/                      # Browse & search
│   ├── library/                      # Personal shelves
│   ├── book/                         # Details, author page, open-book routing
│   ├── reader/                       # EPUB parser + reader UI
│   ├── subscription/                 # Pricing & plans
│   ├── profile/                      # Stats, history, account actions
│   ├── settings/                     # Preferences + legal pages
│   └── auth/                         # Login, sign-up, forgot password, account section
│
└── shared/widgets/                   # Reusable UI: BookCard, BookCover, BookGrid,
                                      #   GoalCard, GradientProgressBar, AnimatedGradientBox, common
```

---

## Frontend Deep Dive

### App bootstrap (`main.dart`)
1. Initialises Flutter bindings.
2. In release mode, replaces the red error screen with a calm fallback widget.
3. Loads persisted app state (theme, language, login, progress) **before** the first frame.
4. Initialises Supabase using `--dart-define` values (with defaults) and attaches the auth listener.
5. Loads the catalogue (cache → network → built-in).
6. Registers an `AppLifecycleListener` so the subscription is re-checked every time the app returns to the foreground.
7. Builds `MaterialApp` inside a `ListenableBuilder`, so **theme and language switch instantly** without restarting.

The root also **clamps the system text scale to 0.9×–1.2×**, keeping layouts intact for users with very large accessibility fonts.

### Navigation
- `MainShell` uses an `IndexedStack` + Material 3 `NavigationBar`, so every tab **keeps its scroll position and state**.
- Android back button returns to the Home tab before exiting (`PopScope`).
- Home can deep-link into Explore with a pre-selected category via an `ExploreRequest` object.
- Haptic feedback on tab changes; platform-appropriate page transitions (Zoom on Android, Cupertino on iOS).

### Reusable component library (`shared/widgets`)
| Widget | Purpose |
|---|---|
| `BookCard` / `BookGrid` | Consistent book tiles and grids |
| `BookCover` | Network cover with cached image and a **gradient fallback** cover |
| `GoalCard` | Daily goal ring/progress and weekly streak dots |
| `GradientProgressBar` | Branded progress indicator |
| `AnimatedGradientBox` | Animated brand gradient backgrounds |
| `SectionTitle`, `AppChip`, `GoldBadge`, `EmptyState`, `MenuTile` | Common building blocks |

### UX details
- Premium titles show a **gold badge**; locked titles route to the pricing page.
- Empty states for empty library / history.
- Confirmation dialogs for destructive actions.
- Snackbars for feedback; digits are **localised to Bangla numerals** (`context.digits()`).

---

## The EPUB Reader Engine

The reader is the technical centrepiece of the project.

### Parsing pipeline (`epub_parser.dart`)
```
EPUB bytes ──► unzip (archive) ──► read container.xml ──► OPF manifest + spine
          ──► parse nav / NCX table of contents
          ──► parse each XHTML chapter (html package)
          ──► flatten DOM into typed blocks (paragraph, heading, quote …)
          ──► each block = list of styled TextRuns (bold / italic)
          ──► group blocks into virtual pages
```
- Runs inside Flutter's **`compute()` isolate**, so parsing a large book never janks the UI.
- Supports both **EPUB 3 `nav`** and **EPUB 2 `NCX`** tables of contents.
- Resolves chapter anchors so contents entries jump to the exact location.
- Produces strongly-typed models: `TextRun`, `EpubBlock`, `EpubPage`, `TocEntry`, `ParsedEpub`.

### Reader UI (`epub_reader_page.dart`)
- Renders blocks as native `RichText` – full control over font, spacing and colours, and consistent behaviour across devices.
- Uses `ScrollablePositionedList` for **instant jumps** to a chapter, bookmark, search result or saved position.
- **Debounced progress saving** (800 ms) so position is stored without hammering storage.
- Tap the centre of the screen to hide / show the toolbars (immersive mode).
- **Long-press a paragraph** → highlight, add / edit note, translate to Bangla, define a word.
- **In-book search** across all text with tap-to-jump results.
- **Reading-time tracker** – a 10-second timer that only credits time when the app is foregrounded and the user has interacted within 90 seconds; this feeds the daily goal and streak.
- Lifecycle-aware (`WidgetsBindingObserver`): saves progress and pauses tracking when the app is backgrounded.

---

## Backend Deep Dive (Supabase)

### Services used
| Supabase feature | Usage |
|---|---|
| **Auth** | Email/password, Google OAuth, OTP password recovery, persistent sessions |
| **Postgres** | `books`, `book_files`, `subscriptions` tables |
| **Row Level Security** | Enforces who can read premium file rows and subscription data |
| **Storage** | Private `epubs` bucket, accessed through **1-hour signed URLs** |
| **RPC** | `delete_my_account()` – server-side account and data erasure |

### Data model (as used by the client)

```
books
  id, title, author, language, category, description,
  cover_url, is_premium, source, sort_order, published

book_files                      -- RLS: premium rows only returned to subscribers
  book_id, epub_url, epub_path

subscriptions
  user_id, status ('active' | 'canceled' | …), current_period_end
```

### Authentication flow
- On launch `AuthController.attachBackend()` restores any existing session and subscribes to `onAuthStateChange`, so UI state always mirrors the real session.
- User display name is read from `display_name` (email sign-up) or `full_name` / `name` (Google).
- **Google OAuth** redirects to `io.supabase.readora://login-callback`; the session returns through a deep link.
- **Password reset** uses `resetPasswordForEmail` + `verifyOTP(type: recovery)` + `updateUser`, so the user types a code instead of relying on email-link deep links.

### Premium content delivery
```
User taps "Read"
     │
     ▼
BookFileService._checkAccess()      ← fast client-side gate
     │
     ▼
Local download exists? ── yes ──► read from disk (offline)
     │ no
     ▼
Query book_files (RLS filters out premium rows for non-subscribers)
     │
     ▼
Private storage path? ──► createSignedUrl(path, 3600 s)
     │
     ▼
HTTP GET (60 s timeout) ──► in-memory cache ──► reader
```
The client check is only a UX convenience – **the real enforcement is server-side** (RLS + private bucket). Premium books never fall back to a URL embedded in the app.

### Subscription state
- `refreshSubscription()` reads the `subscriptions` row and computes `premiumUntil`.
- `active` and `canceled` both grant access until `current_period_end`, matching real-world "cancel but keep access until the period ends" behaviour.
- The last known answer is cached locally so a paying user can still read **offline**.
- Re-checked automatically whenever the app resumes.

### Payments
`PaymentService` is the single purchase entry point:
- **Demo mode** (no backend keys): simulates a purchase locally so every screen can be tested.
- **Server mode**: intentionally refuses to grant premium client-side. The design expects the subscription row to be written by a **server (Edge Function) after verifying a real receipt** (Google Play Billing / bKash / Nagad). Until that integration lands, it throws `PaymentNotReadyException`, so premium can never be obtained for free.

---

## State Management

State is implemented with Flutter's built-in **`ChangeNotifier` + `ListenableBuilder`**, with no third-party state library, keeping the dependency surface small and the data flow easy to trace.

| Controller | Responsibility | Persistence |
|---|---|---|
| `SettingsController` | Theme mode, language, reader mode, font size / family, line height, margin, justify, onboarding flag | `shared_preferences` |
| `AuthController` | Session, user, premium status, sign-up / login / Google / reset / delete | Supabase + cached copy |
| `ProgressController` | Per-book current page and total, percentage, finished flag | `shared_preferences` (JSON) |
| `BookmarkController` | Page bookmarks per book | `shared_preferences` |
| `HighlightController` | Highlights and notes, keyed by `page:block` | `shared_preferences` (JSON) |
| `WishlistController` | Wishlisted books | `shared_preferences` |
| `ReviewController` | Star ratings and review text | `shared_preferences` |
| `GoalController` | Seconds read per day, daily goal, streak calculation | `shared_preferences` |
| `DownloadController` | Offline EPUB files and "busy" flags | App documents directory |

All controllers are initialised once at start-up (`initAppState()`), and each screen listens only to the controllers it needs via `ListenableBuilder` / `Listenable.merge`, which minimises rebuilds.

**Streak logic:** a day counts when at least one minute is read; today never breaks the streak until the day is over.

---

## Offline-First Strategy

| Concern | Strategy |
|---|---|
| **Catalogue** | 1) show cached copy → 2) refresh from Supabase (10 s timeout) → 3) fall back to the built-in 100-book list. The app never opens empty. |
| **Books** | Downloaded EPUBs are read straight from disk. |
| **Subscription** | Last known server answer cached per account. |
| **Settings, progress, notes** | Stored on-device and available instantly. |
| **Slow network** | Every remote call has an explicit timeout so start-up can never hang. |

---

## Security Model

- **No secrets in the client.** The Supabase *publishable* key is public by design; data is protected by Row Level Security. The code explicitly documents that a `service_role` / secret key must never be shipped in the app.
- **Configurable keys** – URL and key can be overridden at build time with `--dart-define`.
- **Premium enforcement on the server** – RLS on `book_files` plus a private storage bucket with short-lived signed URLs.
- **Purchases cannot be faked** against a real backend (see `PaymentService`).
- **Cache cleared on logout** – in-memory book cache is wiped.
- **Full account deletion** through a server RPC, including offline-failure handling (it throws rather than silently pretending it succeeded).
- Legal pages (Privacy Policy, Terms) are built into the app.

---

## Error Handling

`network_error.dart` converts raw exceptions into a small, meaningful enum:

| `NetIssue` | Triggered by | User sees |
|---|---|---|
| `offline` | `SocketException`, `HandshakeException`, DNS failures | "You're offline" |
| `timeout` | `TimeoutException` | "Taking too long" |
| `server` | Non-200 HTTP | "Server problem" |
| `badFile` | `FormatException` (corrupt EPUB) | "This file can't be opened" |
| `premium` | `PremiumRequiredException` | Upgrade prompt |
| `other` | Anything else | Generic message |

Every issue maps to **localised** title and message keys, so errors are friendly in both languages. Additional safeguards:
- Custom `ErrorWidget` in release builds.
- Dedicated exceptions: `PremiumRequiredException`, `PaymentNotReadyException`, `TranslateLimitException`.
- Defensive `try/catch` around every storage and network call, with sensible fallbacks.

---

## Internationalization

- Two full string tables (**English** and **Bangla**) in `core/l10n/strings.dart` (~500 keys each).
- Access via a `context.tr('key')` extension – concise and type-safe at the call site.
- **Bangla numerals** via `context.digits()` for pages, dates and percentages.
- Language-specific typography: **Poppins** for English, **Hind Siliguri** for Bangla.
- Flutter's Material, Widgets and Cupertino localisation delegates registered for `en` and `bn`.
- Language switch is instant and persisted.

---

## Theming & Design System

- **Material 3** with a seed-based `ColorScheme`, customised for both light and dark.
- Named palette in `AppColors` (brand indigo / violet / lavender, premium gold, success green, dark-mode surfaces, sepia reader colours) – **no hard-coded colours in screens**.
- Brand gradients: indigo-violet for the app, gold for premium.
- Separate **reader palette** (Light / Dark / Sepia) independent of the app theme.
- Consistent component themes: `AppBar`, `NavigationBar`, `ElevatedButton`, etc.

---

## Getting Started

### Prerequisites
- Flutter SDK 3.x and Dart 3.x
- Android Studio / Xcode, or a connected device / emulator
- (Optional) A Supabase project

### 1. Clone and install
```bash
git clone https://github.com/<your-username>/readora.git
cd readora
flutter pub get
```

### 2. Required dependencies (`pubspec.yaml`)
```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  supabase_flutter:
  shared_preferences:
  path_provider:
  http:
  archive:
  html:
  google_fonts:
  cached_network_image:
  flutter_svg:
  lottie:
  smooth_page_indicator:
  scrollable_positioned_list:
  wakelock_plus:
```

Assets expected by the app:
```
assets/animation/logo.json
assets/animation/login.json
assets/images/read1.svg
assets/images/read2.svg
assets/images/read3.svg
```

### 3. Run

**Demo mode** (no backend – built-in catalogue and local demo login):
```bash
flutter run
```

**With your own Supabase project:**
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://<project>.supabase.co \
  --dart-define=SUPABASE_KEY=<your-publishable-key>
```

### 4. Supabase setup checklist
- [ ] Create tables `books`, `book_files`, `subscriptions`
- [ ] Enable Row Level Security; restrict `book_files` premium rows to active subscribers
- [ ] Create a private storage bucket named `epubs`
- [ ] Add the SQL function `delete_my_account()`
- [ ] Enable Email and Google auth providers
- [ ] Add redirect URL `io.supabase.readora://login-callback` and the matching Android intent-filter
- [ ] Configure the recovery email template to include the one-time code

### 5. Build
```bash
flutter build apk --release
flutter build appbundle --release
```

---

## Roadmap

- [ ] Real payment integration (Google Play Billing, bKash / Nagad) with receipt verification in a Supabase Edge Function
- [ ] Move translation to an Edge Function with a production-grade model
- [ ] Cloud sync for reading progress, bookmarks, highlights and reviews across devices
- [ ] Bangla-language book catalogue
- [ ] Text-to-speech / audiobook mode
- [ ] Automated tests (unit tests for the EPUB parser and goal/streak logic, widget tests for key screens)
- [ ] CI pipeline (analyze + test + build)

---

## Engineering Decisions

| Decision | Why |
|---|---|
| **Custom EPUB renderer instead of a WebView** | Native text gives full typography control, smoother scrolling, consistent theming, and paragraph-level features (highlights, notes, translation). |
| **Parse in an isolate** | Large books are CPU-heavy to parse; `compute()` keeps the UI at 60 fps. |
| **`ChangeNotifier` instead of a state library** | Minimal dependencies, easy to reason about, sufficient for the app's scope. |
| **Repository + service layers** | Swapping the data source (built-in → Supabase) required **no screen changes**. |
| **Server-side entitlement** | A client can be modified; RLS and signed URLs cannot be bypassed from the app. |
| **OTP password reset** | Avoids deep-link configuration issues and works reliably across devices and mail apps. |
| **Cache-first catalogue with timeouts** | Instant start-up, offline support, and no hangs on poor networks – important for the target market. |
| **Idle-aware reading timer** | Makes goals and streaks honest rather than inflated by a phone left open. |

---



---

<div align="center">

⭐ If you found this project interesting, consider giving it a star!

</div>