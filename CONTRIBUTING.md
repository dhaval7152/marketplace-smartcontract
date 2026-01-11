# Contributing to Marketplace Smart Contract

First off, thanks for taking the time to contribute! 🎉

The following is a set of guidelines for contributing to this project. These are mostly guidelines, not rules. Use your best judgment, and feel free to propose changes to this document in a pull request.

## 🛠 Code Standards

- **Solidity Version**: We use Solidity `^0.8.20`.
- **Style Guide**: Follow the official [Solidity Style Guide](https://docs.soliditylang.org/en/latest/style-guide.html).
- **Linting**: Run `npm run lint` before committing to ensure code quality.
  - We use `solhint` for Solidity.
  - We use `prettier` for formatting.

## 🧪 Testing

- **Coverage**: All new features must include unit tests.
- **Passing Tests**: Ensure `npx hardhat test` passes before pushing.

## 🔏 Security

- **Safe Math**: Solidity 0.8+ handles overflows, but use `Unchecked` blocks wisely for gas optimization.
- **External Calls**: Always follow the "Checks-Effects-Interactions" pattern.
- **Access Control**: Clearly define who can call what function.

## 📨 Pull Request Process

1. Fork the repo and create your branch from `main`.
2. If you've added code that should be tested, add tests.
3. Update the documentation if you've changed APIs.
4. Issue that pull request!

Thank you for building with us! 🚀
