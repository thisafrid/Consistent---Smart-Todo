# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-02-09

### Initial Release

#### ✨ Features
- **Smart Natural Language Processing**: Parse tasks from natural language input ("Buy milk tomorrow at 5pm")
- **Hybrid AI System**: Local regex-based parsing with optional Gemini AI enhancement for complex inputs
- **Voice Input**: Add tasks using speech-to-text
- **Multiple Calendar Views**: Month, Week, and Day views with color-coded tasks
- **Project Management**: Organize tasks with custom emoji icons and colors
- **Priority System**: High, Medium, Low priority levels with visual indicators
- **Recurring Tasks**: Support for daily, weekly, monthly, and custom recurrence patterns
- **Smart Notifications**: Sticky notifications for urgent tasks with customizable reminders
- **Advanced Filters**: Filter by status, priority, projects, tags, dates
- **Powerful Search**: Fuzzy search across all tasks
- **Dark Mode**: Beautiful dark theme with glassmorphism effects
- **Smooth Animations**: Material Design 3 compliant transitions throughout
- **Accessibility**: WCAG 2.1 AA compliant with screen reader support
- **Local-First**: All data stored locally in SQLite database
- **Privacy Focused**: No cloud sync, your data stays on your device

#### 🛠️ Technical Highlights
- MVVM architecture with Riverpod state management
- SQLite database for robust local storage
- Flutter Local Notifications with Android 13+ compatibility
- Responsive design for mobile devices
- Comprehensive unit and widget tests
- Material Design 3 theming system

#### 📱 Platform Support
- Android (API 21+)
- iOS (iOS 12.0+)
- Web (experimental)
- macOS (experimental)
- Linux (experimental)
- Windows (experimental)

---

### Future Releases

See [README.md](README.md#-roadmap--missing-features) for planned features and roadmap.
