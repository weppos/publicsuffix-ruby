# Contributing to PublicSuffix for Ruby

Thank you for your interest in contributing to PublicSuffix for Ruby!

## Development Workflow

1. Fork and clone the repository
2. Install dependencies: `bundle install`
3. Create a branch: `git checkout -b feature/your-feature`
4. Make your changes
5. Run tests: `rake test`
6. Commit your changes
7. Push and create a pull request

## Commit Messages

- Write the subject line in the imperative and capitalize it. Do not add a trailing period.
- Keep the subject line short. About 50 characters is a good target.
- Add a body when the change needs context. Explain why you make the change.
- Reference a related issue in the body.

## Changelog

We follow the [Common Changelog](https://common-changelog.org/) format for changelog entries.

## Testing

### Running Tests

```bash
rake test                        # Run all tests
rake test TEST=test/domain_test.rb  # Run specific test file
```

### Writing Tests

- Tests use Minitest framework
- Place tests in `test/` directory
- Use descriptive test names
- Test both happy paths and error cases
- Include tests for edge cases (empty strings, unicode, etc.)

## Pull Request Process

1. Update documentation for API changes
2. Add tests for new features or bug fixes
3. Ensure all tests pass: `rake test`
4. Provide clear PR description with context
5. Reference related issues if applicable

## Code Style

- Follow [Ruby Style Guide](https://rubystyle.guide/)
- Use RuboCop configuration if present
- Add YARD documentation for public methods
- Keep methods focused and small

### Ruby-Specific Guidelines

- Follow idiomatic Ruby patterns
- Use meaningful variable and method names
- Prefer `raise` over `fail`
- Use blocks and iterators effectively
- Follow the principle of least surprise
- Prefer methods that return values over side effects

### Documentation

- Add YARD comments for public methods
- Include usage examples in documentation
- Update README.md for user-facing changes
- Keep inline comments minimal - prefer self-documenting code

## Questions?

Open an issue for questions, feature discussions, or bug reports.

Thank you for contributing!
