import Foundation

enum HomebrewFixture {
    static let formulaVersions = """
    gh 2.80.0
    glab 1.70.0
    node 24.7.0 24.8.0
    openssl@3 3.5.2
    """

    static let caskVersions = """
    font-jetbrains-mono 2.304
    """

    static let leaves = """
    example/tap/glab
    gh
    node
    """

    static let info = """
    {
      "formulae": [
        {"name": "gh", "full_name": "gh", "desc": "GitHub command-line tool", "versions": {"stable": "2.80.0"}, "installed": [{"version": "2.80.0", "installed_on_request": true}]},
        {"name": "openssl@3", "full_name": "openssl@3", "desc": "Cryptography and SSL/TLS Toolkit", "installed": [{"version": "3.5.2", "installed_on_request": false}]},
        {"name": "glab", "full_name": "example/tap/glab", "desc": null}
      ],
      "casks": [
        {"token": "font-jetbrains-mono", "name": ["JetBrains Mono"], "desc": "Typeface for developers", "installed": "2.304", "version": "2.304"}
      ]
    }
    """

    static let outdated = """
    {
      "formulae": [
        {"name": "gh", "installed_versions": ["2.80.0"], "current_version": "2.81.0", "pinned": false, "pinned_version": null},
        {"name": "node", "installed_versions": ["24.7.0", "24.8.0"], "current_version": "24.9.0", "pinned": false, "pinned_version": null}
      ],
      "casks": [
        {"name": "font-jetbrains-mono", "installed_versions": ["2.304"], "current_version": "2.305"}
      ]
    }
    """

    static let zprofile = """
    # Homebrew
    eval "$(/opt/homebrew/bin/brew shellenv)"

    export EDITOR=vim
    export GITHUB_TOKEN=ghp_examplesecretvalue
    export PATH="$HOME/.local/bin:/usr/local/go/bin:$PATH"
    path+=("$HOME/bin" ~/tools)
    typeset -U path
    path=(/opt/example/bin $path)
    [[ -f ~/.aliases ]] && source ~/.aliases
    . "$HOME/.cargo/env"
    export PATH=$PATH:/opt/secret/bin API_TOKEN=abc123
    eval "$(rbenv init - zsh)"
    export MANPATH=/opt/man
    """
}
