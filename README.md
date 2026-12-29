# budgetbuddy-app

BudgetBuddy: personal budgeting and shared expense management app (web + Android via Capacitor).

## Run

```bash
npm ci
npx vite
```

## Build APK (Windows)

```powershell
npm run build:apk
```

Release builds need a signing keystore and the variables listed in `.env.example`, set as environment variables. Never commit the keystore or passwords.
