### Lint Pipeline

After **all** code changes, run the project's lint pipeline on every modified file:

```bash
npx prettier --write <files>   # Format first
npx eslint <files>             # Then lint
```

Fix any errors before considering the task complete.

- Always run Prettier **before** ESLint.
- Common lint rules: no `for...of`, no `continue`, no `let`, no useless fragments.
