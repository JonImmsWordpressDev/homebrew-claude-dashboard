# Homebrew tap for claude-dashboard

Claude Dashboard is a local web page that shows everything Claude Code is doing on your Mac: every running session, whether one is waiting for your answer and what it asked, what each session changed, and what it cost. It reads the files Claude Code already writes and never modifies them.

Install:

```bash
brew tap jonimmswordpressdev/claude-dashboard
brew trust jonimmswordpressdev/claude-dashboard
brew install claude-dashboard
brew services start claude-dashboard
```

Then open http://127.0.0.1:4517.

For the SwiftBar menu bar plugin, point SwiftBar's plugin folder at `$(brew --prefix)/opt/claude-dashboard/libexec/menubar`. That path survives upgrades; the versioned `Cellar/claude-dashboard/<version>` path does not. `brew info claude-dashboard` shows this and the statusline and MCP setup.

Upgrade to a new release:

```bash
brew update && brew upgrade claude-dashboard
brew services restart claude-dashboard
```

A PR bumping the formula is opened automatically within a day of a new claude-dashboard version reaching npm (its tag must exist upstream), after `brew audit`, `brew install` and `brew test` run against it.

`brew services` runs the dashboard under launchd, which does not read your shell profile, so exporting `CLAUDE_DASH_PORT` in `.zshrc` does not reach it. Put `CLAUDE_DASH_*` settings in `~/.config/claude-dashboard/env` instead, one `KEY=value` per line, then restart the service:

```bash
mkdir -p ~/.config/claude-dashboard
echo CLAUDE_DASH_PORT=4600 >> ~/.config/claude-dashboard/env
brew services restart claude-dashboard
```

A variable already set in the environment wins over the file.

Main repo and full docs: https://github.com/JonImmsWordpressDev/claude-dashboard
Release notes: https://github.com/JonImmsWordpressDev/claude-dashboard/releases
