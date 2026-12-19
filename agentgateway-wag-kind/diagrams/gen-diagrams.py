# Generates the two lab diagrams (white background, light mode):
#   diagrams/wag-overview.svg   the five components and the one-time trust
#   diagrams/wag-sequence.svg   the two-leg exchange, step by step
# Run from the repo root: python3 agentgateway-wag-kind/diagrams/gen-diagrams.py
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SANS = "-apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif"
MONO = "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace"
INK, MUTED, L1, L2, OK = "#0f172a", "#475569", "#7c3aed", "#0e7490", "#15803d"


def esc(t):
    return t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def text(x, y, t, size=14, fill=INK, weight=None, anchor="start", mono=False):
    w = f' font-weight="{weight}"' if weight else ""
    f = f' font-family="{MONO}"' if mono else ""
    return f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}" text-anchor="{anchor}"{w}{f}>{esc(t)}</text>'


def head(w, h, title, desc):
    return [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img" '
        f'aria-labelledby="t d" font-family="{SANS}">',
        f"<title id=\"t\">{esc(title)}</title>",
        f"<desc id=\"d\">{esc(desc)}</desc>",
        "<defs>",
        *[
            f'<marker id="a-{n}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" '
            f'orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="{c}"/></marker>'
            for n, c in (("ink", "#334155"), ("l1", L1), ("l2", L2), ("ok", OK), ("muted", "#64748b"))
        ],
        "</defs>",
        f'<rect x="0" y="0" width="{w}" height="{h}" fill="#ffffff"/>',
    ]


# ---------------------------------------------------------------- overview
def overview():
    W, H = 1280, 630
    o = head(W, H, "How Workload Authorization Grant (WAG) works",
             "Five components. The agent sends its own workload credential to Solo Enterprise for agentgateway "
             "the egress proxy. The gateway exchanges it at the Workload Identity Provider https://wip.acme.example for a WAG "
             "(leg 1), redeems the WAG at the authorisation server https://auth.tickets.example for an access token (leg 2), and "
             "calls the tickets API https://api.tickets.example. The authorisation server trusts the Workload Identity Provider once, so no agent "
             "needs its own client registration and no API key is shared.")

    def box(x, y, w, h, fill, stroke, lines):
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="12" fill="{fill}" stroke="{stroke}" stroke-width="1.8"/>')
        cy = y + 34
        for i, (t, kind) in enumerate(lines):
            if kind == "title":
                o.append(text(x + w / 2, cy, t, 17, INK, 700, "middle"))
                cy += 26
            elif kind == "port":
                o.append(text(x + w / 2, cy, t, 13, stroke, 600, "middle", mono=True))
                cy += 24
            else:
                o.append(text(x + w / 2, cy, t, 13, MUTED, None, "middle"))
                cy += 19

    o.append(text(40, 44, "How Workload Authorization Grant (WAG) works", 20, INK, 700))
    o.append(text(40, 68, "Five components. The agent only ever holds its own workload credential.", 14, MUTED))

    # top row: agent, gateway, API
    box(40, 100, 210, 140, "#fff7ed", "#ea580c", [("Agent / workload", "title"), ("report-builder", "port"),
                                                    ("ticket-triager", "port"), ("own workload JWT only", "sub")])
    box(390, 100, 500, 140, "#f5f3ff", L1, [("Solo Enterprise for agentgateway", "title"),
                                             ("egress proxy", "port"),
                                             ("does both exchanges for the agent", "sub"),
                                             ("and caches the access token", "sub")])
    box(1020, 100, 230, 140, "#f0fdf4", OK, [("Target Tickets API", "title"), ("https://api.tickets.example", "port"),
                                              ("checks the scoped", "sub"), ("access token", "sub")])
    # bottom row: WIP and AS
    box(300, 360, 280, 124, "#faf5ff", L1, [("Workload Identity Provider", "title"), ("https://wip.acme.example", "port"),
                                             ("checks the workload JWT,", "sub"), ("signs a 60 s WAG", "sub")])
    box(700, 360, 280, 140, "#ecfeff", L2, [("Authorisation Server", "title"), ("https://auth.tickets.example", "port"),
                                             ("trusts the Workload", "sub"), ("Identity Provider, issues", "sub"), ("scoped access tokens", "sub")])

    # agent <-> gateway
    o.append(f'<line x1="254" y1="160" x2="384" y2="160" stroke="#334155" stroke-width="2.2" marker-end="url(#a-ink)"/>')
    o.append(text(319, 148, "workload JWT", 13, "#334155", 600, "middle"))
    o.append(f'<line x1="384" y1="196" x2="254" y2="196" stroke="{OK}" stroke-width="2.2" marker-end="url(#a-ok)"/>')
    o.append(text(319, 218, "200 OK", 13, OK, 600, "middle"))
    # gateway <-> API
    o.append(f'<line x1="894" y1="160" x2="1014" y2="160" stroke="#334155" stroke-width="2.2" marker-end="url(#a-ink)"/>')
    o.append(text(954, 148, "access token", 13, "#334155", 600, "middle"))
    o.append(f'<line x1="1014" y1="196" x2="894" y2="196" stroke="{OK}" stroke-width="2.2" marker-end="url(#a-ok)"/>')
    o.append(text(954, 218, "200 OK", 13, OK, 600, "middle"))
    # leg 1: gateway <-> WIP (x=440), leg 2: gateway <-> AS (x=840)
    o.append(f'<line x1="440" y1="244" x2="440" y2="354" stroke="{L1}" stroke-width="2.4" marker-start="url(#a-l1)" marker-end="url(#a-l1)"/>')
    o.append(text(454, 290, "Leg 1: RFC 8693", 14, L1, 700))
    o.append(text(454, 312, "workload JWT in, WAG out", 13, L1))
    o.append(f'<line x1="840" y1="244" x2="840" y2="354" stroke="{L2}" stroke-width="2.4" marker-start="url(#a-l2)" marker-end="url(#a-l2)"/>')
    o.append(text(826, 290, "Leg 2: RFC 7523", 14, L2, 700, "end"))
    o.append(text(826, 312, "WAG in, access token out", 13, L2, None, "end"))
    # one-time trust, AS -> WIP
    o.append(f'<line x1="696" y1="422" x2="584" y2="422" stroke="#64748b" stroke-width="2" stroke-dasharray="6 5" marker-end="url(#a-muted)"/>')
    o.append(text(640, 409, "trusts once", 13, MUTED, 700, "middle"))
    o.append(text(640, 443, "issuer + JWKS", 13, MUTED, None, "middle"))

    # why-box
    o.append('<rect x="40" y="518" width="1200" height="84" rx="12" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1.4"/>')
    o.append(text(64, 548, "Why there is no per-agent client registration and no shared API key", 15, INK, 700))
    o.append(text(64, 572, "The AS has one registration: the Workload Identity Provider (issuer https://wip.acme.example, subjects under spiffe://acme.example/).", 14, "#334155"))
    o.append(text(64, 592, "Each WAG names one agent in its sub claim, so a new agent works the moment the platform gives it an identity.", 14, "#334155"))
    o.append("</svg>")
    return "\n".join(o) + "\n"


# ---------------------------------------------------------------- sequence
def sequence():
    W = 1600
    X = {"agent": 120, "agw": 335, "wip": 550, "as": 765, "api": 980}
    heads = {"agent": (["Agent"], "report-builder", "#fff7ed", "#ea580c"),
             "agw": (["agentgateway"], "egress proxy", "#f5f3ff", L1),
             "wip": (["Workload Identity", "Provider"], "https://wip.acme.example", "#faf5ff", L1),
             "as": (["Authorisation Server"], "https://auth.tickets.example", "#ecfeff", L2),
             "api": (["Tickets API"], "https://api.tickets.example", "#f0fdf4", OK)}
    RX = 1110  # right-hand detail column
    LH = 19
    # (from, to, colour key, arrow label, label centre lifelines, detail lines, band)
    steps = [
        ("agent", "agw", "ink", "request + workload JWT", ("agent", "agw"),
         [("1. The agent calls the gateway", "b"), ("GET /tickets", "m"), ("Authorization: Bearer <workload JWT>", "m")], None),
        ("agw", "wip", "l1", "token exchange", ("agw", "wip"),
         [("2. Leg 1: RFC 8693 token exchange at the Workload Identity Provider", "b"),
          ("grant_type=urn:ietf:params:oauth:grant-type:token-exchange", "m"),
          ("subject_token=<workload JWT>", "m"),
          ("requested_token_type=urn:ietf:params:oauth:token-type:wag", "m"),
          ("audience=https://auth.tickets.example", "m")], "l1"),
        ("wip", "agw", "l1", "WAG", ("agw", "wip"),
         [("3. The Workload Identity Provider returns a short-lived WAG", "b"), ("typ: oauth-wag+jwt", "m"),
          ("ES256, sub = SPIFFE ID, aud = AS, 60 s, unique jti", "t")], "l1"),
        ("agw", "as", "l2", "jwt-bearer + resource", ("wip", "as"),
         [("4. Leg 2: RFC 7523 jwt-bearer at the authorisation server", "b"),
          ("grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer", "m"),
          ("assertion=<WAG>", "m"),
          ("resource=https://api.tickets.example  (RFC 8707)", "m"),
          ("No client authentication", "t")], "l2"),
        ("as", "agw", "l2", "access token", ("wip", "as"),
         [("5. The authorisation server returns a scoped access token", "b"), ("typ: at+jwt   aud: https://api.tickets.example", "m"),
          ("Scopes limited to what the WAG asserts", "t")], "l2"),
        ("agw", "api", "ink", "request + access token", ("as", "api"),
         [("6. The gateway forwards the request", "b"), ("Authorization: Bearer <access token>", "m"),
          ("The workload JWT is not forwarded", "t")], None),
        ("api", "agw", "ok", "200 OK", ("as", "api"),
         [("7. The API checks the token and answers", "b")], None),
        ("agw", "agent", "ok", "200 OK", ("agent", "agw"),
         [("8. The agent gets the response", "b"), ("It never sees the WAG or the access token", "t")], None),
    ]
    colour = {"ink": "#334155", "l1": L1, "l2": L2, "ok": OK}

    # lay out rows
    y = 184
    rows = []
    for s in steps:
        n = len(s[5])
        rows.append((y, s))
        y += max(64, n * LH + 30)
    life_end = y - 20
    note_y = y + 6
    H = note_y + 104

    o = head(W, H, "The two-leg WAG exchange, step by step",
             "Sequence diagram. 1: the agent sends GET /tickets to agentgateway with its workload JWT. "
             "2: leg 1, the gateway sends an RFC 8693 token exchange to the Workload Identity Provider with "
             "requested_token_type urn:ietf:params:oauth:token-type:wag. 3: the Workload Identity Provider returns a WAG with typ "
             "oauth-wag+jwt. 4: leg 2, the gateway presents the WAG to the authorisation server with the RFC 7523 "
             "jwt-bearer grant and an RFC 8707 resource, without client authentication. 5: the authorisation server "
             "returns an at+jwt access token. 6: the gateway forwards the request with the access token. 7 and 8: "
             "200 OK goes back to the agent. Repeat calls with the same workload credential reuse the cached "
             "access token.")
    o.append(text(30, 40, "The two-leg exchange, step by step", 20, INK, 700))

    # leg bands
    for key, label, col, fill in (("l1", "Leg 1", L1, "#faf5ff"), ("l2", "Leg 2", L2, "#ecfeff")):
        ys = [r[0] for r in rows if r[1][6] == key]
        idx = [i for i, r in enumerate(rows) if r[1][6] == key]
        top = ys[0] - 34
        nxt = rows[idx[-1] + 1][0] if idx[-1] + 1 < len(rows) else life_end
        bottom = nxt - 34
        o.append(f'<rect x="16" y="{top}" width="{W - 32}" height="{bottom - top}" rx="10" fill="{fill}" stroke="{col}" stroke-opacity="0.35"/>')
        o.append(text(28, top + 20, label, 13, col, 700))

    # lifelines + header boxes
    for k, (names, sub, fill, stroke) in heads.items():
        x = X[k]
        o.append(f'<line x1="{x}" y1="134" x2="{x}" y2="{life_end}" stroke="#94a3b8" stroke-width="1.6" stroke-dasharray="4 5"/>')
        o.append(f'<rect x="{x - 102}" y="58" width="204" height="76" rx="9" fill="{fill}" stroke="{stroke}" stroke-width="1.6"/>')
        if len(names) == 1:
            o.append(text(x, 88, names[0], 15, INK, 700, "middle"))
        else:
            o.append(text(x, 80, names[0], 15, INK, 700, "middle"))
            o.append(text(x, 99, names[1], 15, INK, 700, "middle"))
        o.append(text(x, 121, sub, 12, MUTED, None, "middle", mono=sub.startswith("https")))
    o.append(text(RX, 96, "What is sent", 15, INK, 700))

    for y, (a, b, ck, label, between, lines, _) in rows:
        x1, x2 = X[a], X[b]
        d = 1 if x2 > x1 else -1
        o.append(f'<line x1="{x1 + 3 * d}" y1="{y}" x2="{x2 - 3 * d}" y2="{y}" stroke="{colour[ck]}" stroke-width="2.2" marker-end="url(#a-{ck})"/>')
        cx = (X[between[0]] + X[between[1]]) / 2
        o.append(text(cx, y - 9, label, 12.5, colour[ck], 600, "middle"))
        ty = y - 6
        for t, kind in lines:
            if kind == "b":
                o.append(text(RX, ty, t, 14, INK, 700))
            elif kind == "m":
                o.append(text(RX + 12, ty, t, 12, colour[ck] if ck != "ok" else "#334155", None, mono=True))
            else:
                o.append(text(RX + 12, ty, t, 13, MUTED))
            ty += LH

    # caching note
    o.append(f'<rect x="16" y="{note_y}" width="{W - 32}" height="84" rx="10" fill="#fffbeb" stroke="#f59e0b" stroke-width="1.4"/>')
    o.append(text(36, note_y + 30, "Repeat calls", 15, "#92400e", 700))
    o.append(text(36, note_y + 53, "The gateway caches the access token against the workload credential, so the next call with the same credential skips steps 2 to 5.", 14, "#334155"))
    o.append(text(36, note_y + 73, "Each WAG is presented once: the AS records its jti and refuses a replay.", 14, "#334155"))
    o.append("</svg>")
    return "\n".join(o) + "\n"


for name, fn in (("wag-overview.svg", overview), ("wag-sequence.svg", sequence)):
    with open(os.path.join(HERE, name), "w") as f:
        f.write(fn())
    print("wrote", name)
