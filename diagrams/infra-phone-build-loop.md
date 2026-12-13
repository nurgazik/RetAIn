# Phone-driven build loop

How a feature goes from the founder's phone to his phone, with nobody at the Mac (set up
2026-12-12; CLAUDE.md "Phone-driven loop"; skill `.claude/skills/ios-loop/`). Solid arrows are
the normal path; dashed are the branch taken when the phone is away from home Wi-Fi.

```mermaid
flowchart TD
    A["Founder, Claude iOS app (Code tab)"] -->|"outbound HTTPS only (Remote Control)"| B["com.retain.remote-control<br/>claude remote-control in the repo (launchd)"]
    B --> C["Session in Plan mode:<br/>restate as spec, wait for yes"]
    C --> D["Branch feat/slug, implement<br/>restart com.retain.service if src/ changed"]
    D --> E["sim.sh: build, launch signed in, screenshot<br/>AXe reads and taps native UI"]
    E -->|"doesn't match spec"| D
    E --> F{"deliver.sh:<br/>phone's CoreDevice tunnel connected?"}
    F -->|"yes (home Wi-Fi)"| G["Debug build → devicectl install + launch"]
    F -.->|"no (away)"| H["Release archive, development-signed<br/>→ .ipa + manifest in ~/RetAIn-builds/stamp/"]
    H -.-> I["com.retain.builds 127.0.0.1:8586<br/>→ Tailscale Serve :8443 (tailnet only, not Funnel)"]
    I -.-> J["Founder opens the link in Safari, taps Install"]
    G --> K["Reply in 2–3 lines + next step; commit locally"]
    J -.-> K
    K --> A
```

**Why this shape:**
- Apple's command-line tools + AXe instead of an MCP server: MobileBuildMCP can't see into
  web views, and Apple's Xcode MCP needs Xcode open plus a human click.
- An install link instead of TestFlight for builds away from home: minutes with no Apple queue,
  versus 10–30+ minutes and reported invite failures.
- `devicectl` can't reach the phone over Tailscale: CoreDevice needs Bonjour on the same network.
- Remote Control as a launchd agent so nothing has to stay open; it restarts itself if it exits.
