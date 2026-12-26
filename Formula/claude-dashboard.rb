class ClaudeDashboard < Formula
  desc "Claude Mission Control: local dashboard for Claude Code sessions"
  homepage "https://github.com/JonImmsWordpressDev/claude-dashboard"
  url "https://github.com/JonImmsWordpressDev/claude-dashboard/archive/refs/tags/v1.24.0.tar.gz"
  sha256 "97f649b349347e9523c26b36c57e718465de7ba35bcd167d8edc8315e09826f0"
  license "MIT"

  depends_on "node"

  def install
    libexec.install Dir["*"]
    # SwiftBar runs the plugin with neither the shell profile nor the env file below,
    # so read the port from that env file when the environment does not set one.
    # inreplace reads backslashes in the replacement, so \\2 lands in the plugin as \2.
    inreplace libexec/"menubar/claude-dash.15s.sh", 'PORT="${CLAUDE_DASH_PORT:-4517}"', <<~'SH'.chomp
      if [ -z "$CLAUDE_DASH_PORT" ]; then
        f="${CLAUDE_DASH_CONFIG_DIR:-$HOME/.config/claude-dashboard}/env"
        [ -f "$f" ] && CLAUDE_DASH_PORT=$(sed -n -E 's/^[[:space:]]*(export[[:space:]]+)?CLAUDE_DASH_PORT=["'"'"']?([0-9]+).*/\\2/p' "$f" | head -n 1)
      fi
      PORT="${CLAUDE_DASH_PORT:-4517}"
    SH
    # Config outside the Cellar so upgrades keep names/ignores/settings.
    (bin/"claude-dashboard").write <<~EOS
      #!/bin/bash
      export CLAUDE_DASH_CONFIG_DIR="${CLAUDE_DASH_CONFIG_DIR:-$HOME/.config/claude-dashboard}"
      # launchd ignores the shell profile, so `brew services` users set CLAUDE_DASH_* here.
      # One KEY=value per line; a variable already set in the environment wins.
      # Accepts the shell-profile forms too: `export`, surrounding quotes, a trailing # comment.
      if [ -f "$CLAUDE_DASH_CONFIG_DIR/env" ]; then
        n=0 dq='"' sq="'"
        while IFS= read -r line || [ -n "$line" ]; do
          n=$((n + 1))
          line="${line%$'\\r'}"
          line="${line#"${line%%[![:space:]]*}"}"
          case "$line" in
            "" | "#"*) continue ;;
            export[[:space:]]*) line="${line#export}"; line="${line#"${line%%[![:space:]]*}"}" ;;
          esac
          key="${line%%=*}" value="${line#*=}"
          case "$key" in
            CLAUDE_DASH_*[!A-Za-z0-9_]* | "$line") key= ;;
            CLAUDE_DASH_?*) ;;
            *) key= ;;
          esac
          if [ -z "$key" ]; then
            echo "claude-dashboard: ignoring line $n of $CLAUDE_DASH_CONFIG_DIR/env, expected CLAUDE_DASH_NAME=value" >&2
            continue
          fi
          case "$value" in
            "$dq"*"$dq"*) value="${value:1}"; value="${value%%"$dq"*}" ;;
            "$sq"*"$sq"*) value="${value:1}"; value="${value%%"$sq"*}" ;;
            *) value="${value%%[[:space:]]#*}"; value="${value%"${value##*[![:space:]]}"}" ;;
          esac
          printenv "$key" >/dev/null || export "$key=$value"
        done < "$CLAUDE_DASH_CONFIG_DIR/env"
      fi
      if [ "$1" = "statusline" ] || [ "$1" = "mcp" ]; then
        exec "#{formula_opt_bin("node")}/node" "#{libexec}/bin/claude-dashboard.js" "$@"
      fi
      exec "#{formula_opt_bin("node")}/node" "#{libexec}/server.js" "$@"
    EOS
  end

  def caveats
    <<~EOS
      Start the dashboard with `brew services start claude-dashboard`, then open
        http://127.0.0.1:4517

      SwiftBar menu bar plugin: point SwiftBar's plugin folder at
        #{opt_libexec}/menubar
      This path stays the same across upgrades; the versioned Cellar path does not.

      Claude Code statusline, in ~/.claude/settings.json:
        "statusLine": { "type": "command", "command": "claude-dashboard statusline", "padding": 0 }

      MCP server for Claude Code:
        claude mcp add --scope user mission-control -- claude-dashboard mcp

      To change the port or other CLAUDE_DASH_* settings for `brew services`,
      put them in ~/.config/claude-dashboard/env, one KEY=value per line:
        mkdir -p ~/.config/claude-dashboard
        echo CLAUDE_DASH_PORT=4600 >> ~/.config/claude-dashboard/env
        brew services restart claude-dashboard
    EOS
  end

  service do
    run [opt_bin/"claude-dashboard"]
    keep_alive true
    log_path var/"log/claude-dashboard.log"
    error_log_path var/"log/claude-dashboard.log"
  end

  test do
    port = free_port
    (testpath/"config/env").write "# brew test\nexport CLAUDE_DASH_PORT=\"#{port}\"  # dev port\n"
    pid = spawn({ "CLAUDE_DASH_CONFIG_DIR" => (testpath/"config").to_s }, bin/"claude-dashboard")
    sleep 5
    assert_match "ok", shell_output("curl -s http://127.0.0.1:#{port}/api/health")
    assert_match "Opus", pipe_output("#{bin}/claude-dashboard statusline", '{"model":{"display_name":"Opus"}}')
    initialize = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05",' \
                 '"capabilities":{},"clientInfo":{"name":"brew-test","version":"1"}}}'
    assert_match '"jsonrpc":"2.0"', pipe_output("#{bin}/claude-dashboard mcp", "#{initialize}\n")
    # The SwiftBar plugin, run with a bare environment as SwiftBar does, finds the port in the env file.
    (testpath/".config/claude-dashboard").install_symlink testpath/"config/env"
    plugin = shell_output("env -i HOME=#{testpath} PATH=/usr/bin:/bin bash #{opt_libexec}/menubar/claude-dash.15s.sh")
    refute_match "offline", plugin
    assert_match "href=http://127.0.0.1:#{port}", plugin
  ensure
    Process.kill("TERM", pid)
  end
end
