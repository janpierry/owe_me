<p align="center">
  <img src="screenshots/app-icon.png" alt="OweMe app icon" width="104"/>
</p>

<h1 align="center">OweMe</h1>

<p align="center"><strong>A Flutter app to track personal debts, credits, and payments.</strong></p>

---

## 📋 Table of Contents

- [About the Project](#-about-the-project)
- [Key Features](#-key-features)
- [Screenshots](#%EF%B8%8F-screenshots)
- [Architecture & Technologies Used](#%EF%B8%8F-architecture--technologies-used)
- [Getting Started](#-getting-started)
- [Challenges & Learning Journey](#-challenges--learning-journey)
- [Current Status & Roadmap](#%EF%B8%8F-current-status--roadmap)
- [Contact](#-contact)
- [License](#-license)

---

## 🧭 About the Project

**OweMe** is a personal project I built to practice my Flutter development skills. While I often find myself manually tracking small debts and credits between friends or family, I thought it would be a nice bonus to automate that process with an app.

The main goal of this project, though, was to explore mobile app architecture, state management, and local data persistence in a more structured and hands-on way.

Today I use it every day on my own phone. Version 2.0.0 is a full redesign, planned in a written [design proposal](docs/design/proposta.md) before any code changed. The app is in Brazilian Portuguese.

---

## ✨ Key Features

- **Manage People**  
  Keep a list of people who owe you or whom you owe, added and edited in quick sheets.

- **Log Records in Three Steps**  
  "Me deve", "Eu devo" and "Me pagou": amount and person, a description picked from
  your favorites, then a review that shows the balance before and after.

- **Undo**  
  Saving, editing or deleting a record can be undone from the snackbar.

- **Monthly Recurring Records**  
  Repeat a debt every month, with or without an end, such as a subscription or an
  installment purchase.

- **View Balances**  
  See the current balance for each person and the totals on the home screen.

- **History by Month**  
  Each person's records grouped by month, with a copyable balance.

- **Light and Dark Mode**  
  Follows the system's setting. The app is in Brazilian Portuguese.

---

## 🖼️ Screenshots

<details open>
  <summary><strong>Home & Person Page</strong></summary>
  <img src="screenshots/2.0.0/home.jpg" alt="Home: what people owe you and what you owe, and the list of people" width="200"/>
  <img src="screenshots/2.0.0/person.jpg" alt="Person page: the balance and the history by month, with a monthly recurrence" width="200"/>
</details>

<details open>
  <summary><strong>New Record, in Three Steps</strong></summary>
  <img src="screenshots/2.0.0/step-1-value.jpg" alt="Step 1: type, amount and person" width="160"/>
  <img src="screenshots/2.0.0/step-2-description.jpg" alt="Step 2: description and favorites" width="160"/>
  <img src="screenshots/2.0.0/step-3-review.jpg" alt="Step 3: review, with the balance before and after" width="160"/>
  <img src="screenshots/2.0.0/repeat.jpg" alt="Repeating a record every month" width="160"/>
</details>

<details open>
  <summary><strong>Dark Mode</strong></summary>
  <img src="screenshots/2.0.0/home-dark.jpg" alt="Home in dark mode" width="200"/>
  <img src="screenshots/2.0.0/person-dark.jpg" alt="Person page in dark mode" width="200"/>
</details>

<details>
  <summary><strong>1.0.0 (MVP), for comparison</strong></summary>
  <img src="screenshots/1.0.0/home-page-screenshot.jpeg" alt="MVP Home Page" width="150"/>
  <img src="screenshots/1.0.0/debtor-page-screenshot.jpeg" alt="MVP Debtor Page" width="150"/>
  <img src="screenshots/1.0.0/new_debt_record/new-debt-debtor-selection.jpeg" alt="MVP New Debt Debtor Selection" width="150"/>
  <img src="screenshots/1.0.0/new_debt_record/new-debt-amount-step.jpeg" alt="MVP New Debt Amount Step" width="150"/>
  <img src="screenshots/1.0.0/new_debt_record/new-debt-description-step.jpeg" alt="MVP New Debt Description Step" width="150"/>
  <img src="screenshots/1.0.0/new_debt_record/new-debt-date-step.jpeg" alt="MVP New Debt Date Step" width="150"/>
  <img src="screenshots/1.0.0/new_debt_record/new-debt-info-review.jpeg" alt="MVP New Debt Info Review" width="150"/>
  <img src="screenshots/1.0.0/new_payment_record/new-payment-debtor-selection.jpeg" alt="MVP New Payment Debtor Selection" width="150"/>
  <img src="screenshots/1.0.0/new_payment_record/new-payment.jpeg" alt="MVP New Payment" width="150"/>
  <img src="screenshots/1.0.0/new_payment_record/new-payment-info-review.jpeg" alt="MVP New Payment Info Review" width="150"/>
</details>

---

## 🏗️ Architecture & Technologies Used

OweMe follows **Clean Architecture** combined with the **BLoC pattern** to ensure separation of concerns and maintainability.

### Layers Overview
- **Presentation**: UI components (pages, widgets), BLoCs for state management, drafts, and mappers.
- **Domain**: Core business logic with use cases, entities, value objects, validation rules, and repository interfaces.
- **Data**: Repositories, data sources, models, and adapters that handle persistence.
- **Core**: What the layers share, such as the failure types and the design system (light and dark themes).

### Application Flow
User interaction begins in the **presentation layer**, where widgets communicate with BLoCs through events and states.  
BLoCs handle business logic by invoking **use cases** in the **domain layer**.  
The **domain** remains independent, defining repository interfaces that the **data layer** implements to keep dependencies pointing inward, following the Dependency Inversion principle.  
Errors travel as values (`Either<Failure, T>`), never as exceptions past the data layer.  
Finally, the **data layer** interacts with the local database using `sqflite`, and in the future, will integrate with remote APIs.

### Architecture Diagram
<p align="center">
  <img src="screenshots/owe-me-clean-architecture.png" alt="OweMe Clean Architecture Diagram" width="700"/>
</p>

### Tech Stack
- **Architecture**: Clean Architecture (presentation, domain, data)
- **State Management**: `flutter_bloc`
- **Local Database**: `sqflite`, with versioned schema upgrades
- **Dependency Injection**: `get_it`
- **Functional Errors & Value Objects**: `dartz` (`Either`), `equatable`
- **Formatting**: `intl` (Brazilian currency and dates)
- **Testing**: `flutter_test`, `mocktail`: 1,200+ unit, BLoC, and widget tests across every layer
- **App Icon**: drawn in code, platform icons generated with `flutter_launcher_icons`
- **Framework**: Flutter
- **Language**: Dart

### Project Structure

```bash
lib/
│
├── src/                          # Source code directory
│   ├── app/                      # Application setup
│   │   ├── di/                   # Dependency injection, one file per feature
│   │   ├── app.dart              # Main application widget
│   │   ├── bootstrap.dart        # Application bootstrapping logic
│   │   └── recurring_records_scheduler.dart  # Creates due monthly records on start and resume
│   ├── core/                     # Shared by every layer
│   │   ├── error/                # Failures
│   │   └── presentation/         # Design system, formatters, extensions
│   ├── data/                     # Data layer
│   │   ├── adapters/             # Entity <-> Model conversion
│   │   ├── data_sources/         # The database and its versioned schema
│   │   ├── models/               # Data models
│   │   └── repositories/         # Concrete repository implementations
│   ├── domain/                   # Domain layer
│   │   ├── entities/             # Core business entities
│   │   ├── enums/                # Enums for the domain
│   │   ├── failures/             # Domain failures
│   │   ├── repositories/         # Repository interfaces
│   │   ├── use_cases/            # Business logic use cases
│   │   ├── validation/           # Validation rules and their failures
│   │   └── value_objects/        # Money, amounts, recurrence rules
│   └── presentation/             # Presentation layer (UI)
│       ├── blocs/                # BLoC (Business Logic Component) classes
│       ├── containers/           # Provide each page its BLoC
│       ├── models/               # Drafts and other UI models
│       ├── navigation/           # The record flow's routes
│       ├── notifiers/            # Tells open screens about records created in the background
│       ├── pages/                # Application pages/screens
│       ├── validation_mappers/   # Failure -> Portuguese message
│       └── widgets/              # UI widgets
└── main.dart                     # Application's entry point
```

The tests mirror this layout under `test/src/`. The design proposal and the app icon's source live in [`docs/design/`](docs/design/).

---

## 🚀 Getting Started

> If you’d like to try it out locally, here’s how:

### Prerequisites

- Flutter 3.47 or newer (Dart 3.13)
- Android Studio or VSCode
- A connected device or emulator

### Installation

```bash
git clone https://github.com/janpierry/owe_me.git
cd owe_me
flutter pub get
```

### Run the App

```bash
flutter run
```

### Run the Tests

```bash
flutter test
flutter analyze
```

### Upgrading from 1.0.0

Install 2.0.0 over 1.0.0 without uninstalling it: on first launch the app upgrades
the database in place (it adds what monthly recurrences need) and keeps every
person, record, payment and favorite. Uninstalling first would delete the data.

### Regenerating the App Icon

```bash
python3 docs/design/icone/gen_icon.py   # draws the icon and its 1024 px masters (needs Google Chrome)
dart run flutter_launcher_icons         # turns them into the iOS and Android icons
```

---

## 📚 Challenges & Learning Journey

Although I was already familiar with Clean Architecture and BLoC, this was my first time working with `sqflite` for local data persistence. I learned how to:

- Set up a local database
- Create and manage tables
- Perform CRUD operations

It was a great learning experience and gave me more confidence working with local storage in Flutter.

Version 2.0.0 brought new challenges:

- **Changing a database that already holds real data.** The redesign added monthly recurrences, which needed new tables and columns. Each schema change is now a versioned, additive upgrade step, checked by installing the previous version, adding data, and installing the new one over it.
- **Keeping entities always valid.** Entities with validated fields are only built through factories that return `Either<Failure, T>`, and the same validation rules power the live validation in the forms.
- **Designing before coding.** The redesign started as a written proposal with its own design tokens, turned into a light and dark design system, and was delivered as a series of small issues and pull requests.
- **Testing every layer**, presentation included: BLoCs through their streams, and pages and widgets with widget tests.

---

## 🛠️ Current Status & Roadmap

### ✅ What Works (2.0.0):
- The redesign: a new visual system, light and dark, in Brazilian Portuguese
- Adding, editing and deleting people, with duplicate nicknames blocked
- Adding, editing and deleting debts, credits and payments in a three-step flow,
  with favorite descriptions and undo
- Monthly recurring records
- Balances, totals and each person's history by month
- Its own app icon, with the dark and tinted variants of iOS 18

Each version is listed in the [releases](https://github.com/janpierry/owe_me/releases).

---

### 🔧 Next Steps:
- [ ] Add error handling: map database errors to specific failures
- [ ] Add an "Eu paguei" record type, for paying back what I owe ([#53](https://github.com/janpierry/owe_me/issues/53))
- [ ] Validate text length live as you type ([#20](https://github.com/janpierry/owe_me/issues/20))
- [ ] Support more languages ([#36](https://github.com/janpierry/owe_me/issues/36))

---

### 🚀 Future Ideas:
- [ ] Add visual charts for balance trends
- [ ] Add user authentication
- [ ] Add integration with Firebase Crashlytics
- [ ] Implement filters for the record list
- [ ] Add remote storage

---

## 👤 Contact

If you're a recruiter, developer, or just curious—thanks for checking out this project! Feel free to reach out:

**Jan Pierry**  
📧 janpierrycoelho@gmail.com
🌐 [LinkedIn](https://www.linkedin.com/in/jan-pierry/)
📂 [GitHub Profile](https://github.com/janpierry)

---

## 📝 License

This project is open source and available under the [MIT License](LICENSE).
