# Admire the yak
[group('MajesticOS')]
yak:
    @cat /usr/share/majesticos/fastfetch/yak.txt

# Show which commit this OS was built from
[group('MajesticOS')]
yak-info:
    @cat /usr/share/majesticos/build-info

# Turn the desktop theme on or off (on also resets your wallpaper and accent)
[group('MajesticOS')]
yak-theme state:
    @/usr/libexec/majesticos-theme {{ if state == "on" { "on" } else if state == "off" { "off" } else { "help" } }}

# Copy the source of this OS to ~/majesticos-source
[group('MajesticOS')]
yak-source:
    #!/usr/bin/env bash
    set -euo pipefail
    dest="${HOME}/majesticos-source"
    if [[ -e "${dest}" ]]; then
        echo "${dest} already exists, leaving it alone." >&2
        exit 1
    fi
    cp -r --no-preserve=ownership /usr/share/majesticos/source "${dest}"
    chmod -R u+w "${dest}"
    echo "Copied to ${dest}"

# Browse the system logs from this boot with lnav (press q to leave)
[group('MajesticOS')]
yak-logs:
    #!/usr/bin/env bash
    set -euo pipefail
    lnav="$(command -v lnav || echo /home/linuxbrew/.linuxbrew/bin/lnav)"
    if [[ ! -x "${lnav}" ]]; then
        echo "lnav is still being installed in the background. Try again in a few minutes." >&2
        exit 1
    fi
    journalctl --boot --no-pager --output=short-iso | "${lnav}"

# Install Kubernetes and AI command line tools with Homebrew
[group('MajesticOS')]
yak-tools:
    brew bundle --file=/usr/share/ublue-os/homebrew/majesticos.Brewfile

# Tidy up unused images, packages and runtimes
[group('MajesticOS')]
shave:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "This removes untagged Podman images, old Homebrew downloads and unused"
    echo "Flatpak runtimes. Containers, volumes and tagged images are left alone."
    read -rp "Shave the yak? [y/N] " answer
    [[ "${answer}" == [yY] ]] || exit 0
    podman image prune --force
    if command -v brew >/dev/null; then brew cleanup; fi
    flatpak uninstall --unused --assumeyes
    echo "The yak is slightly less shaggy."

# Ask Goose about this OS (run `ujust yak-tools` and `goose configure` first)
[group('MajesticOS')]
ask-yak:
    #!/usr/bin/env bash
    set -euo pipefail
    if ! command -v goose >/dev/null; then
        echo "Goose is not installed. Run: ujust yak-tools, then: goose configure" >&2
        exit 1
    fi
    # Goose reads AGENTS.md from the directory it starts in
    cd /usr/share/majesticos
    exec goose session

# Start a three-node Kubernetes cluster
[group('MajesticOS')]
lab-up:
    #!/usr/bin/env bash
    set -euo pipefail
    export KIND_EXPERIMENTAL_PROVIDER=podman
    for tool in kind kubectl; do
        if ! command -v "${tool}" >/dev/null; then
            echo "${tool} is not installed. Run: ujust yak-tools" >&2
            exit 1
        fi
    done
    if kind get clusters 2>/dev/null | grep -qx majestic; then
        echo "The lab is already running."
    else
        # Rootless Podman needs its own delegated cgroup for this
        systemd-run --scope --user --quiet -p Delegate=yes \
            kind create cluster --config /usr/share/majesticos/lab/kind.yaml --wait 120s
    fi
    kubectl --context kind-majestic get nodes

# Add Argo CD to the lab cluster
[group('MajesticOS')]
lab-argocd:
    #!/usr/bin/env bash
    set -euo pipefail
    k=(kubectl --context kind-majestic)
    "${k[@]}" create namespace argocd --dry-run=client -o yaml | "${k[@]}" apply -f -
    # Server-side apply: Argo CD's CRDs are too big for the client-side kind
    "${k[@]}" apply --server-side --force-conflicts -n argocd \
        -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
    "${k[@]}" -n argocd rollout status deployment/argocd-server --timeout=300s
    echo
    echo "Open it with:"
    echo "  kubectl --context kind-majestic -n argocd port-forward svc/argocd-server 8080:443"
    echo "Then visit https://localhost:8080 and log in as admin. Get the password with:"
    echo "  kubectl --context kind-majestic -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"

# Delete the lab cluster and everything in it
[group('MajesticOS')]
lab-down:
    KIND_EXPERIMENTAL_PROVIDER=podman kind delete cluster --name majestic
