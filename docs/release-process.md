# Release Process

## Automated Release Scripts

Use `set_version.sh` to update all package versions, inter-dependencies, and create git commit/tags. Then push changes and use `publish.sh` to publish to pub.dev:

```bash
./scripts/set_version.sh 0.12.0
git push origin main && git push origin --tags
./scripts/publish.sh
```

`set_version.sh` runs the tests, bumps versions with melos, regenerates the integration clients, and tags the release. Add `--dry-run` to see what it would do without committing or tagging.

`publish.sh` warns about uncommitted changes or a branch other than `main`, runs a publish dry-run, and asks before publishing the packages in dependency order.

## Package Dependency Chain

```
tonik_util (leaf)
  ↑
tonik_core
  ↑
tonik_parse    tonik_generate
  ↑                 ↑
  └────── tonik ────┘
```

## Quick Reference

```bash
# List packages
fvm dart run melos list

# Bootstrap workspace
fvm dart run melos bootstrap

# Test all packages
melos run test
```