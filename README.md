# Healthcare App

A Flutter workspace for doctors with patient records, appointments, a lab and pharmacy, nurse and ambulance coordination, a doctor directory, and messaging. The FastAPI backend uses PostgreSQL for records and Redis for signup verification and real-time messaging. Supabase Auth handles SMS verification when configured.

## Run locally

Install Docker with Compose, Python 3, and Flutter with Dart 3.10.4 or newer.

From the repository root, enter `backend` and create a local `.env` if you do not already have one.

```powershell
Set-Location backend
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

Set `JWT_SECRET` in `backend/.env` to the generated value if it is empty or still uses the old example value. See the SMS setup below to enable phone sign-in. If reusing a local environment file, check that its database and Redis URLs match the Docker service names in `.env.example`.

```powershell
docker compose up -d --build
docker compose exec api alembic upgrade head
Invoke-RestMethod http://localhost:8000/health
```

The health endpoint returns HTTP 200 when both services respond and HTTP 503 when either is unavailable. [Local API docs](http://localhost:8000/docs)

In another terminal at the repository root, start the app.

```powershell
Set-Location mobile
flutter pub get
flutter run
```

| Target | API address |
| --- | --- |
| Android emulator | `http://10.0.2.2:8000` by default |
| Web, desktop, or iOS Simulator | `http://localhost:8000` by default |
| Physical device | Start an Android debug build with `flutter run --dart-define=API_BASE_URL=http://YOUR_COMPUTER_IP:8000`. Set `API_BIND_HOST=0.0.0.0` in the backend's `.env` and recreate the API container on a trusted development network. |

For a deployed API, pass its HTTPS URL through `API_BASE_URL`. Changing the JWT secret invalidates access tokens issued with the previous secret.

Update the Flutter app and backend together. Signup now passes the verification token returned by the API, and chat authenticates through the WebSocket handshake header.

## Receive OTPs by SMS

1. Open your Supabase project. Go to **Authentication → Sign In / Providers → Phone** and enable phone sign-in. Leave new-user signup enabled if doctors need to register from the app. [Supabase phone sign-in](https://supabase.com/docs/guides/auth/phone-login)
2. Configure an SMS delivery provider in Supabase if you need codes delivered to a phone. Supabase Auth requires a delivery provider for SMS. The app communicates with Supabase Auth using only the project URL and publishable key. [Supabase SMS requirements](https://supabase.com/docs/guides/auth/phone-login#enabling-phone-sign-in)
3. Copy the **Project URL** and **Publishable key** from the Supabase **Connect** dialog into `backend/.env`. [Supabase API keys](https://supabase.com/docs/guides/getting-started/api-keys)

   ```dotenv
   SUPABASE_URL=https://your-project-ref.supabase.co
   SUPABASE_PUBLISHABLE_KEY=sb_publishable_your_key
   DEV_LOG_OTP=false
   ```

4. Restart the FastAPI process. With Docker Compose, run `docker compose up -d --build --force-recreate api` from `backend`. In Flutter, choose your country code, enter your number, tap **Send OTP**, and enter the code from your SMS inbox.

Supabase Auth requests delivery through the configured provider and verifies the phone code. The FastAPI backend uses the verified phone number to sign in the existing doctor or continue registration. Doctor profiles and patient records are stored in the app's PostgreSQL database.

For the local acceptance scripts, leave both Supabase settings unset and opt in to the synthetic OTP flow with `DEV_LOG_OTP=true`. Those codes appear in `docker compose logs --tail=30 api`. The backend selects SMS whenever both Supabase settings are configured.

## Project layout and checks

| Path | Contents |
| --- | --- |
| `backend/app/modules` | FastAPI routes, models, and schemas by feature |
| `backend/alembic/versions` | PostgreSQL schema migrations |
| `mobile/lib/features` | Flutter screens, models, and state by feature |
| `mobile/lib/core` | API configuration, HTTP client, and token storage |

Run `flutter analyze` and `flutter test` from `mobile`. With the development stack running, execute the backend acceptance scripts below from `backend`. They create synthetic records in the configured database.

```powershell
python test_phase6.py
python test_phase7.py
docker compose exec -T api python test_phase8.py
docker compose exec -T api python test_ai_llm.py
```

## Deployment status

The current setup is for development with synthetic data. A deployment for real patient records needs a configured SMS provider, doctor identity verification, access controls suited to the organization, and a privacy and operational review. The medicine assistant uses an optional external API and a built-in reference fallback. Keep patient-identifiable information out of its prompts and validate the feature before clinical use.
