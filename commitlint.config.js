// Conventional Commits, in English, with a trailing Shortcut story reference,
// e.g. `feat(auth): create user on first google login [sc-81]`.
// Allowed types come from @commitlint/config-conventional: feat, fix, docs,
// style, refactor, perf, test, build, ci, chore, revert.
// Full workflow docs land in CONTRIBUTING.md (sc-33).
module.exports = {
  extends: ["@commitlint/config-conventional"],
};
