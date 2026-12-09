# AgriVision360

AgriVision360 is a Flutter Android app backed by Laravel, Sanctum and MySQL. It includes authentication and role dashboard shells, farm and field records, crop planning, activities and local reminders. The [approved UI/UX plan](AgriVision360_UI_UX_Implementation_Plan.md) describes when each screen and its dashboard data are delivered.

## Stage 3 harvests and expenses

For the marketplace, offers, in-app notifications and the combined Vivo review, see the [Stage 4 verification record](docs/stage-4/verification/report.md).

From a Farmer's crop details, open **Harvest records** for batches and losses, or **Expenses & budget** for actual spending and estimates. Open a source expense to allocate it across crops. The Laravel API calculates the stock balance and each crop's eligible spend. Development and test setup, English and Urdu previews, and the Vivo walkthrough are in the [Stage 3 verification report](docs/stage-3/verification/report.md). The [Stage 2 verification report](docs/stage-2/verification/report.md) tracks the earlier screens and reminder.

The [Stage 2 implementation and verification record](docs/stage-2/implementation.md) tracks the Android readiness gate and the three increments. The [screen-layout preview](docs/stage-2/layout-preview.html) shows proposed farm, crop cycle and Urdu activity screens.

## Local setup

Use PHP 8.4 with PDO MySQL and the extensions required by Composer, MySQL 8.4, and the Flutter SDK configured for Android. The backend lockfile retains Laravel 13 from the demo source. The mobile SDK floor is Android 7.0, API 24. Install the side-by-side NDK version requested by Flutter for Android APK builds.

1. Create an empty local MySQL database and a local database user with access to it.
2. In `backend/`, copy `.env.example` to `.env` and set the local database connection. Use a real SMTP transport or a local mail catcher for recovery testing. Configure the HTTPS base URL and a non-logging mail transport for a deployment.
3. Run the backend commands below.

```powershell
composer install
php artisan key:generate
php artisan migrate --seed
php artisan serve --host=127.0.0.1 --port=8000
```

4. For a USB-connected Android device, run `adb reverse tcp:8000 tcp:8000`. From `mobile/` install dependencies and run the debug app.

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

The debug build installs separately as `com.agrivision.agrivision360.stage1` to avoid replacing the demo APK. Local HTTP is limited to debug loopback and emulator addresses. Non-debug builds require an explicit HTTPS API URL. Keep database credentials, app keys, and reset URLs out of logs and version control. The temporary local backend environment set up during this task uses MySQL on port 33307.

## Stage 1 API

| Method and path under `/api/v1` | Input and outcome |
|---|---|
| GET `/service-categories` | Returns active category keys for provider forms. |
| POST `/auth/register` | Accepts role, name, phone, optional email, district/service area, language and matching passwords. Service Providers supply at least one active category. Returns the created profile with HTTP 201. |
| POST `/auth/login` | Accepts `identifier` and `password`. On success returns `data.user` and a Sanctum token. Invalid credentials return a generic HTTP 401. |
| GET `/me` | Requires the current bearer token and returns the caller's profile and password-change status. |
| PUT `/profile` | Requires an active mobile account. Saves the caller's own profile, language and contact settings. The role is immutable here. |
| POST `/auth/logout` | Revokes the current token. |
| POST `/auth/password/recovery` | Requests a single-use email link. Returns a neutral acknowledgement. |
| POST `/auth/password/reset` | Accepts the single-use reset token and matching new passwords. Revokes existing tokens. The recovery email also links to a browser reset form. |
| POST `/auth/password/change` | Requires the current token, current password, and matching new passwords. Revokes existing tokens and requires sign-in again. |

Success responses use `data`. Validation failures return HTTP 422 with field keys under `errors`. Public registration accepts only Farmer and Service Provider roles. Restore checks the token with Laravel before showing authenticated screens.

For assisted recovery, create the first Admin through the protected `php artisan agrivision:create-admin` command and replace the initial password on first sign-in. The Admin recovery screen is at `/admin/login`. Directly verify the account's registered phone before generating a temporary password. The reset is audited and the mobile user must replace the temporary password on the first sign-in. Recovery links use a browser fragment so web access logs do not receive the reset token in the request URL.

## Verify Stage 1

Run `php artisan test --testsuite=Feature` from `backend/`. For MySQL verification set `DB_CONNECTION=mysql` and `DB_DATABASE` to a dedicated **empty test database** before running the suite. RefreshDatabase runs migrations against the selected database.

Run `flutter analyze` and `flutter test` from `mobile/`. On the Google Pixel 8, verify both public account roles, phone-or-email sign-in, session restoration after force-closing, rejection of a revoked token, and English/Urdu front-end direction. The Stage 1 dashboards intentionally show shells.
