# Bash gets this from /etc/bashrc. Tools installed for one user live here.
if status is-interactive; and test -d ~/.local/bin
    fish_add_path --global --path ~/.local/bin
end
