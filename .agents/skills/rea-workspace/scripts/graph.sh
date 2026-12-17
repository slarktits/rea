#!/bin/sh
set -eu

app=$(git app)
graph="$app/analysis/graphify-out/graph.json"
case "${1:-}" in
    update)
        set -- graphify extract "$app/reconstructed" --out "$app/analysis" --code-only --no-gitignore --max-workers 2
        for pattern in '.git/' 'node_modules/' 'third_party/' 'vendor/' 'build/' 'dist/' '*.app/' '__pycache__/' '.venv/' 'cache/' 'tmp/' 'obj/' 'previous/' 'downloads/' 'tools/lib/' 'tools/bin/' 'tools/include/' '*.min.js'; do
            set -- "$@" --exclude "$pattern"
        done
        "$@"
        exec graphify cluster-only "$app/analysis" --no-label --no-viz
        ;;
    query|path|explain)
        if [ ! -s "$graph" ]; then
            sh "$0" update >&2
        fi
        exec graphify "$@" --graph "$graph"
        ;;
    *)
        printf 'git app-graph update | query "вопрос" | path "A" "B" | explain "имя"\n' >&2
        exit 1
        ;;
esac
