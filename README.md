# Q Safe post-quantum scan action

[![GitHub Marketplace](https://img.shields.io/badge/Marketplace-Q%20Safe%20post--quantum%20scan-blue?logo=github)](https://github.com/marketplace/actions/q-safe-post-quantum-scan)

A composite GitHub Action that calls the public Q Safe scan API
(`https://www.qsafe.in/api/v1/scan`) with your API key, prints the findings to
the log and the job summary, saves a CycloneDX 1.6 CBOM, sets the score as an
output, and fails the job when the score is under a threshold.

The same scan is available in the browser at [qsafe.in/scan](https://www.qsafe.in/scan).
API docs live at [qsafe.in/developers](https://www.qsafe.in/developers).

## Set up

1. Sign in at https://www.qsafe.in/login and create a key under API keys on
   the dashboard. The key is shown once.
2. In your repository, add it as an Actions secret named `QSAFE_API_KEY`
   (Settings, Secrets and variables, Actions).

## Use it

```yaml
name: Post-quantum check
on:
  schedule:
    - cron: "0 6 * * 1"
  workflow_dispatch:

jobs:
  qsafe:
    runs-on: ubuntu-latest
    steps:
      - id: qsafe
        uses: QsafeHQ/qsafe-action@v1
        with:
          host: www.example.com
          api-key: ${{ secrets.QSAFE_API_KEY }}
          min-score: "60"
          require-pq: "true"
      - run: echo "Score was ${{ steps.qsafe.outputs.score }}"
        if: always()
      - uses: actions/upload-artifact@v4
        if: always()
        with:
          name: qsafe-cbom
          path: qsafe-cbom.cdx.json
```

Pin to `QsafeHQ/qsafe-action@v1` for the latest compatible 1.x release, or to a
full tag such as `v1.0.0` if you want it frozen.

Without an API key you can pass `email` instead. Hosted runners share IP
ranges, so a key is the better option, and a weekly or daily schedule is
kinder than running on every push.

## Inputs

| Input | Default | Meaning |
| --- | --- | --- |
| host | required | Hostname to scan |
| api-key | empty | API key, from a secret. Recommended |
| email | empty | Only without a key: the work email that owns the scan |
| min-score | 60 | Fail under this score (0 turns it off) |
| require-pq | false | Fail when no post-quantum group is accepted |
| checks | full | `tls` skips SSH, mail, VPN, DNS and JWKS |
| cbom-path | qsafe-cbom.cdx.json | Where to save the CBOM (empty to skip) |
| api-url | https://www.qsafe.in/api/v1/scan | API endpoint |

Outputs: `score`, `pq-level`, `label`.

## What it checks

The default `full` scan covers post-quantum key exchange on HTTPS, the
certificate chain (including whether a CA key uses P-256, which Chrome will
stop trusting from 15 March 2027), SSH key exchange, mail TLS, IKEv2 where
it is reachable, DNS records such as DNSSEC, CAA, SPF, DMARC, MTA-STS and
DKIM, and JWKS keys. Use `checks: tls` when you only want the HTTPS edge.

The score is the same number you would see on the website. Some newer checks
are reported but not scored, so historical scores stay comparable.

## Limits

With a key: 30 scans per 10 minutes and 100 a day per key. Without a key:
10 scans per 10 minutes per IP and 50 a day per email.

Questions, higher volume or enterprise access: hello@qsafe.in.

## License

MIT. Copyright Q Safe.
