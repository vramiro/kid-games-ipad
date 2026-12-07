# Deploy: Scaleway Serverless Containers → soso.victor.cl

Push to `main` → GitHub Actions builds the image, pushes `rg.<region>.scw.cloud/<ns>/kid-games:<sha>`, and updates the container to that image (rollout).

## One-time setup (scw CLI, region fr-par)

```sh
# 1. Private registry namespace
scw registry namespace create name=kid-games is-public=false region=fr-par

# 2. Container namespace + container (bootstrapped on Scaleway's sample image; CI replaces it)
scw container namespace create name=kid-games region=fr-par            # -> NAMESPACE_ID
scw container container create namespace-id=<NAMESPACE_ID> name=soso \
  image=rg.fr-par.scw.cloud/serverless-catalog/sample-website:latest \
  port=8080 min-scale=0 max-scale=1 \
  memory-limit-bytes=134217728 mvcpu-limit=70 \
  privacy=public https-connections-only=true region=fr-par              # -> CONTAINER_ID, domain_name

# 3. DNS at victor.cl's provider
#    soso  CNAME  <domain_name from step 2>.

# 4. Custom domain (after the CNAME resolves; Let's Encrypt cert is issued automatically)
scw container domain create container-id=<CONTAINER_ID> hostname=soso.victor.cl region=fr-par
```

## IAM

Create an IAM **application** + API key for CI. Policy scoped to the project:
`ContainerRegistryFullAccess`, `ContainersFullAccess`.
Set the API key's preferred project to the same project.

## GitHub (Settings → Secrets and variables → Actions)

| Kind     | Name                     | Value                     |
|----------|--------------------------|---------------------------|
| Secret   | `SCW_ACCESS_KEY`         | API key access key        |
| Secret   | `SCW_SECRET_KEY`         | API key secret key        |
| Variable | `SCW_PROJECT_ID`         | project ID                |
| Variable | `SCW_REGION`             | `fr-par`                  |
| Variable | `SCW_REGISTRY_NAMESPACE` | `kid-games`               |
| Variable | `SCW_CONTAINER_ID`       | CONTAINER_ID from step 2  |

## Notes

- `min-scale=0`: ~free when idle, but the first request after idle has a cold start (~1–3 s for nginx). `min-scale=1` removes it and is billed 24/7.
- Old images pile up in the registry (billed per GB, tiny here). Prune occasionally: `scw registry tag list` / `scw registry tag delete`.
- Site files live at the repo root. HTML is served `no-cache`, everything else `max-age=86400`.
