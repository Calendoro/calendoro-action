# Calendoro GitHub Action

```yaml
- uses: Calendoro/calendoro-action@v0.1.0
  id: hook
  with:
    api-key: ${{ secrets.CALENDORO_API_KEY }}
    method: POST
    path: /v1/webhooks
    body: '{"url":"https://example.com/hook","events":["booking.created"]}'
- run: echo "Request ${{ steps.hook.outputs.request-id }} returned ${{ steps.hook.outputs.status }}"
```

Inputs: `api-key`, `method`, `path`, `body`, `idempotency-key`, `base-url`, `fail-on-error`. Outputs: `status`, `response`, `request-id`. Runs on any runner with bash and curl.

GET, PUT, DELETE and calls with an `idempotency-key` retry twice on timeouts and on 408, 429 and 5xx; other writes are never repeated. Listing on the GitHub Marketplace needs a repository with `action.yml` at its root, so it needs a mirror repository and a manual publish.
