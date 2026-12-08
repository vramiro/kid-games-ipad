# kid-games-ipad

Static HTML games (FR/EN/ES) served from a Scaleway Serverless Container at https://soso.victor.cl.

Every push to `main` builds the image, pushes it to Scaleway Container Registry, points the container at the new `:<git-sha>` tag via the Containers API, deploys and waits for `ready` (`.github/workflows/deploy.yml`).

## One-time manual setup

### 1. Scaleway (console, region **fr-par**)

1. **Container Registry → namespace**: reuse `ns-websites` (or create one, privacy *private*).
2. **Serverless Containers → namespace**: create one (e.g. `kid-games`), same region.
3. **Container** in that namespace:
   - Image: any existing one for the first creation (e.g. `rg.fr-par.scw.cloud/serverless-catalog/sample-website:latest`). CI replaces it.
   - Port `8080`, privacy **public**, min scale `0`, max scale `1`.
   - Resources: smallest option (128 MB / 70 mVCPU).
   - Copy the **container ID** and its endpoint `xxxx.functions.fnc.fr-par.scw.cloud`.
4. **IAM**: create an **application** (e.g. `gh-kid-games`) and a policy on it, scoped to the project, with `ContainerRegistryFullAccess` and `ContainersFullAccess`. Generate an **API key** for the application with its preferred project set to that same project.

### 2. GitHub (Settings → Secrets and variables → Actions)

| Kind     | Name                     | Value                                   |
|----------|--------------------------|-----------------------------------------|
| Secret   | `SCW_SECRET_KEY`         | API key secret key                      |
| Variable | `SCW_CONTAINER_ID`       | container ID                            |
| Variable | `SCW_REGISTRY_NAMESPACE` | `ns-websites`                           |
| Variable | `SCW_REGION`             | `fr-par` (optional, it is the default)  |

Then run the workflow once (Actions → *Deploy to Scaleway Serverless Containers* → Run workflow) or push to `main`.

### 3. Custom domain (DNS on Scaleway)

1. **Domains and DNS → victor.cl → add record**: `soso` `CNAME` `xxxx.functions.fnc.fr-par.scw.cloud.` (TTL 300).
2. Wait until `dig +short soso.victor.cl CNAME` returns the endpoint.
3. **Container → Endpoints → Add custom domain**: `soso.victor.cl`. Scaleway issues the Let's Encrypt certificate (a few minutes).
4. Check: `curl -I https://soso.victor.cl` → `200`, valid cert.

**Apex (`victor.cl`), only if ever needed.** A CNAME isn't allowed at the apex. To try: add an `ALIAS` record `@ → xxxx.functions.fnc.fr-par.scw.cloud.`, add `victor.cl` as custom domain, and verify that (a) the domain leaves the *pending* state, (b) `curl -I https://victor.cl` presents a valid cert for `victor.cl`, (c) it still works after the container scales to zero and back. If any step fails, fall back to a 301 from the apex to `https://soso.victor.cl`. Point an `A`/`AAAA` record at any host you already run, with Caddy: `victor.cl { redir https://soso.victor.cl{uri} 301 }`. That gives automatic TLS, and it's a single line. Remove the ALIAS and the custom domain before switching.

## Notes

- Scale to zero: the first request after idle has a cold start of about 1 to 3 s.
- Each deploy leaves a `:<sha>` tag in the registry (billed per GB, tiny). Prune old tags now and then.
- Cache: HTML `no-cache`, other files `max-age=86400`. A missing path serves `/404.html` if present.
