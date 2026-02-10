# Contributing to Consistent

First off, thank you for considering contributing to Consistent! 🎉

## 🤝 How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check the existing issues to avoid duplicates. When creating a bug report, include:

- **Clear title and description**
- **Steps to reproduce** the behavior
- **Expected vs actual behavior**
- **Screenshots** if applicable
- **Device information** (OS version, Flutter version, device model)
- **Logs** if available

### Suggesting Features

Feature suggestions are welcome! Please provide:

- **Clear use case** - Why is this feature needed?
- **Detailed description** - How should it work?
- **Mockups** if applicable
- **Consideration of existing features** - How does it fit with current functionality?

### Pull Requests

1. **Fork the repo** and create your branch from `main`
2. **Make your changes** following the code style guidelines below
3. **Test your changes** thoroughly
4. **Update documentation** if needed (README, comments, etc.)
5. **Commit with clear messages** following conventional commits format
6. **Submit a pull request**

## 🎨 Code Style Guidelines

This project follows standard Flutter/Dart conventions:

- Use `flutter analyze` to check for issues
- Follow the [Effective Dart](https://dart.dev/guides/language/effective-dart) guidelines
- Keep functions small and focused
- Add comments for complex logic
- Use meaningful variable names
- Maintain consistent formatting (use `dart format`)

### Project Structure

```
lib/
├── models/         # Data models and entities
├── providers/      # Riverpod providers (state management)
├── screens/        # UI screens and their components
├── services/       # Business logic and services
├── utils/          # Utility functions and helpers
└── main.dart       # App entry point
```

## 🧪 Testing

- Write tests for new features
- Ensure existing tests pass: `flutter test`
- Manually test on both Android and iOS if possible
- Check accessibility with screen readers

## 📝 Commit Messages

Follow the [Conventional Commits](https://www.conventionalcommits.org/) format:

- `feat:` New feature
- `fix:` Bug fix
- `docs:` Documentation changes
- `style:` Code style changes (formatting, etc.)
- `refactor:` Code refactoring
- `test:` Adding or updating tests
- `chore:` Maintenance tasks

Examples:
```
feat: add location-based reminders
fix: resolve notification not showing on Android 13+
docs: update README with setup instructions
```

## 🔧 Development Setup

1. **Install Flutter**: Follow [official installation guide](https://flutter.dev/docs/get-started/install)
2. **Clone the repository**:
   ```bash
   git clone https://github.com/thisafrid/consistent.git
   cd consistent
   ```
3. **Get dependencies**:
   ```bash
   flutter pub get
   ```
4. **Run the app**:
   ```bash
   flutter run
   ```

## 📱 Optional: Gemini AI Integration

The app includes optional Gemini AI for enhanced NLP. To use it:

1. Get a Gemini API key from [Google AI Studio](https://makersuite.google.com/app/apikey)
2. Add it in the app's settings
3. Enable "AI-Powered Parsing"

**Note**: The API key is stored securely on-device and never shared.

## 🌟 Recognition

Contributors will be recognized in the README and release notes!

## 📄 License

By contributing, you agree that your contributions will be licensed under the MIT License.

---

**Questions?** Feel free to open an issue or reach out to the maintainers.

Thank you for making Consistent better! 🚀
