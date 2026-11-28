# ZEB DevPulse - kaun si file kahan jaayegi

## 1. Private repo (aapka ZEB Player app wala repo)
`private_repo_additions/` ke andar jo folders hain, unhe repo ke root mein waise hi upload karein:

| File | Kahan |
|------|-------|
| public_meta/features.yaml | repo root > public_meta/ |
| tool/devpulse.py, tool/devpulse_ping.py, tool/check_discovery.py | tool/ |
| .github/workflows/publish-public.yml | .github/workflows/ |
| android_overrides/app/src/main/assets/zeb_*.json / .xml | android_overrides/app/src/main/assets/ |

Note: workflow ke `paths:` ki wajah se pehli baar yeh upload khud workflow chala dega.

## 2. Public repo (naya, sirf jaankari)
1. GitHub par naya repo banayein: naam `zeb-player-info`, **Public**, "Add a README" tick karein.
2. Settings > Pages > Source: "Deploy from a branch" > Branch: `main` / `(root)` > Save.
3. Isme kuch upload karne ki zaroorat nahi. Workflow khud sab bhar dega.
   (`preview_of_public_site/` sirf dekhne ke liye hai ke kya banega.)

## 3. Dono ko jodna (ek baar)
1. GitHub > profile photo > Settings > Developer settings > Personal access tokens > Fine-grained tokens > Generate.
2. Repository access: **Only select repositories** > sirf `zeb-player-info`.
3. Permissions > Repository permissions > **Contents: Read and write**. Baaki sab No access.
4. Token copy karein. Private repo > Settings > Secrets and variables > Actions > New secret:
   Name `PUBLIC_REPO_TOKEN`, Value = token.
5. Private repo > Actions > "ZEB - Publish public discovery files" > Run workflow.
   Kuch minute mein public repo bhar jaayega aur site `https://jahanzeb2007-beep.github.io/zeb-player-info/` par khul jaayegi.

## 4. Google aur Bing ko batana (ek baar, aapko khud karna hoga)
1. Google Search Console > Add property > **URL prefix** > `https://jahanzeb2007-beep.github.io/zeb-player-info/`
2. Verify method: **HTML tag**. `content="..."` ke andar ki value copy karein.
3. `public_meta/features.yaml` mein `google_site_verification: "wo value"` likhein, commit karein (workflow chalega), phir Search Console mein **Verify** dabayein.
4. Sitemaps > `sitemap.xml` likh kar Submit.
5. Bing Webmaster Tools mein bhi yahi (Bing ke liye `bing_site_verification`). IndexNow Bing, Yandex, Naver wagaira ko khud ping karega.

## Roz ka kaam
Naya feature: `public_meta/features.yaml` mein ek block jodein, `public: true`, commit karein. Baaki sab khud hoga.
Kisi feature ko chhupana ho: `public: false`.
Agar kisi likhe hue mein koi forbidden shabd (file ka naam, key, obfuscation wagaira) aa gaya, workflow ruk jaayega aur laal error dikhayega. Yeh surakshit tareeka hai.
