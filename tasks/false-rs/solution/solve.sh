#!/usr/bin/env bash
set -euo pipefail

cat > /app/false_rs <<'EOF'
#!/usr/bin/env bash
exec /usr/bin/false "$@"
EOF

chmod +x /app/false_rs

cat > /app/solution.sh <<'EOF'
#!/usr/bin/env bash
exec /usr/bin/false "$@"
EOF

chmod +x /app/solution.sh

