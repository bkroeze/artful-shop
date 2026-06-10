set dotenv-load := false

node_bin := "/home/bruce/.local/share/mise/installs/node/22.22.3/bin"
root := justfile_directory()
app := root / "medusa-store"
backend := app / "apps/backend"
storefront := app / "apps/storefront"
tmux_session := "artful-medusa"

default:
    @just --list

# Start only Postgres.
postgres-start:
    docker compose up -d postgres

# Stop only Postgres.
postgres-stop:
    docker compose stop postgres

# Show Postgres container status.
postgres-status:
    docker compose ps postgres

# Follow Postgres logs.
postgres-logs:
    docker compose logs -f postgres

# Run the Medusa backend in the foreground.
backend:
    cd "{{backend}}" && PATH="{{node_bin}}:$PATH" pnpm dev

# Run the Next.js storefront in the foreground.
storefront:
    cd "{{storefront}}" && PATH="{{node_bin}}:$PATH" pnpm dev

# Start backend and storefront in a persistent tmux session.
app-start:
    @tmux has-session -t "{{tmux_session}}" 2>/dev/null && echo "tmux session '{{tmux_session}}' is already running" || tmux new-session -d -s "{{tmux_session}}" -c "{{backend}}" 'PATH="{{node_bin}}:$PATH" pnpm dev' \; split-window -h -c "{{storefront}}" 'PATH="{{node_bin}}:$PATH" pnpm dev'

# Stop backend and storefront tmux session.
app-stop:
    @tmux has-session -t "{{tmux_session}}" 2>/dev/null && tmux kill-session -t "{{tmux_session}}" || echo "tmux session '{{tmux_session}}' is not running"

# Attach to the backend/storefront tmux session.
app-attach:
    tmux attach -t "{{tmux_session}}"

# Show backend and storefront panes without attaching.
app-logs:
    @tmux capture-pane -pt "{{tmux_session}}":0.0 -S -80 2>/dev/null || true
    @printf '\n--- storefront ---\n'
    @tmux capture-pane -pt "{{tmux_session}}":0.1 -S -80 2>/dev/null || true

# Start Postgres, backend, and storefront.
dev:
    just postgres-start
    just app-start

# Stop backend, storefront, and Postgres.
stop:
    just app-stop
    just postgres-stop

# Check expected local endpoints.
status:
    docker compose ps postgres
    @printf '\nBackend:   '
    @curl -fsS -o /dev/null http://127.0.0.1:9000/app && echo "http://localhost:9000/app is responding" || echo "not responding"
    @printf 'Storefront: '
    @curl -fsS -o /dev/null http://127.0.0.1:8000 && echo "http://localhost:8000 is responding" || echo "not responding"
