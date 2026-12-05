import Foundation

enum ListeningPortFixture {
    static let lsof = """
    p668
    cControlCenter
    f10
    tIPv4
    PTCP
    n*:7000
    f11
    tIPv6
    PTCP
    n*:7000
    p4312
    cnode
    f21
    tIPv4
    PTCP
    n127.0.0.1:3000
    f22
    tIPv6
    PTCP
    n[::1]:3000
    f23
    tIPv4
    PTCP
    n127.0.0.1:9229
    p5021
    cExample App Helper
    f7
    tIPv6
    PTCP
    n[fe80:1::1]:8080
    f8
    tIPv4
    PTCP
    n192.168.1.20:5353

    """

    static let ps = """
      668 Sun Nov 29 13:52:14 2026     /System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter
     4312 Thu Dec  3 09:05:07 2026     /opt/homebrew/bin/node  server.js --port 3000
     5021 Fri Dec  4 22:10:00 2026     /Applications/Example App.app/Contents/MacOS/Example App Helper
    """

    static let cwd = """
    p668
    fcwd
    n/
    p4312
    fcwd
    n/Users/alex/Projects/example-app/web
    p5021
    fcwd
    n/Users/alex/Projects/example app

    """
}
