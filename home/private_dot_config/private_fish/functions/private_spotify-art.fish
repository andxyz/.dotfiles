# ~/code/personal/userkey-app-shell/apps/spotify-art.toml
function spotify-art --description "Show cached Spotify album art in the terminal"
    set -l src "$HOME/.local/bin/spotify-art.go"
    set -l bin "$HOME/Library/Caches/spotify-art/spotify-art"

    if not test -x "$bin"
        mkdir -p (dirname "$bin")
        go build -o "$bin" "$src"; or return $status
    end

    "$bin" $argv; return $status
end
