# Contributing

Thanks for helping with Coverchy! There are three ways, from lightest to heaviest.

## 1. Tell us (no code needed)

Open an issue at <https://github.com/ccasti10/coverchy/issues/new/choose>:

- **Bug report**: paste the output of the **Informar issue** button (right-click
  the widget) or `tools/diagnose.sh`. It has no track titles, and your home
  folder is written as `~`; read it before you post it (README, *Reporting a
  problem*, lists what it contains).
- **Feature request**: an idea, an option, or a new theme. For a theme, attach a
  reference image.

## 2. Send a change (pull request)

Nobody pushes directly to this repository; changes arrive through pull
requests from your own copy (fork):

```sh
gh repo fork ccasti10/coverchy --clone      # or use the Fork button on GitHub
cd coverchy
git switch -c my-idea
# ... edit ...
node test/mpris-player-model.test.js
git commit -am "Describe what changed and why"
git push -u origin my-idea
gh pr create                                # or open the PR from GitHub
```

To try your copy in the shell, install it as the plugin folder:
`~/.config/omarchy/plugins/io.github.ccasti10.coverchy/` (clone or symlink there, or keep your clone elsewhere and run
`tools/deploy.sh`), then `omarchy restart shell` after code changes. The maintainer reviews the pull
request and may ask for changes.

## 3. What a good pull request has

- Small and focused: one idea per PR.
- A test in `test/` when the change touches `MprisPlayerModel.js`.
- A screenshot for anything visual.
- `README.md` and `CHANGELOG.md` updated for user-visible changes.

`CLAUDE.md` documents the architecture, the theme contract (how to add a theme),
the gotchas and how to verify a change in the real shell.
