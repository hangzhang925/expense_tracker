# Expense Tracker

## Development

- Install and bootstrap with `bin/setup`.
- Run the architecture generator with `bundle exec rake architecture:generate`.
- Check whether the generated architecture index is current with `bundle exec rake architecture:check`.
- Create pull requests through `bin/create-pr` or `bin/create-pr.cmd` so the architecture index is regenerated before `gh pr create`.

## Architecture Index

The repository keeps a generated index at `docs/architecture_index.md` so humans and AI tools can understand the system layout without re-reading the full repo.

- Source of truth generator: `script/generate_architecture_index.rb`
- Generated file: `docs/architecture_index.md`
- Local push guard: `.githooks/pre-push`
- CI guard: `.github/workflows/ci.yml`
