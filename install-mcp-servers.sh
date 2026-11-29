#!/bin/bash
set -eu

dotfiles_dir="$(cd "$(dirname "$0")" && pwd)"
config_home="${1:-$HOME}"
mcp_servers="$(cat "$dotfiles_dir/ai/mcp.json")"

if [[ "$config_home" != /* ]]; then
    echo "The configuration home must be an absolute path." >&2
    exit 1
fi

# Merge the MCP servers into a JSON config, keeping everything else that's in there.
merge_json_config() {
    local config_target="$1"
    local config_filter="$2"
    local config_temp

    mkdir -p "$(dirname "$config_target")"
    if [[ ! -s "$config_target" ]]; then
        echo '{}' > "$config_target"
    fi

    config_temp="$(mktemp "${config_target}.XXXXXX")"
    jq --argjson servers "$mcp_servers" "$config_filter" "$config_target" > "$config_temp"
    mv "$config_temp" "$config_target"
}

# Claude Code
merge_json_config "$config_home/.claude.json" \
    '.mcpServers = (.mcpServers // {}) + ($servers | map_values({type: "http", url}))'

# Amp
merge_json_config "$config_home/.config/amp/settings.json" \
    '."amp.mcpServers" = (."amp.mcpServers" // {}) + ($servers | map_values({url}))'

# Codex (CLI and app), leaving servers that are already configured alone.
codex_config="$config_home/.codex/config.toml"
mkdir -p "$(dirname "$codex_config")"
touch "$codex_config"
for server_name in $(jq -r 'keys[]' <<< "$mcp_servers"); do
    if ! grep -q "^\[mcp_servers\.$server_name\]" "$codex_config"; then
        printf '\n[mcp_servers.%s]\nurl = "%s"\n' "$server_name" "$(jq -r --arg name "$server_name" '.[$name].url' <<< "$mcp_servers")" >> "$codex_config"
    fi
done
