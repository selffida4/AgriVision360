# Using AgriVision360 Evaluation

## Test on this PC and phone

1. Keep the PC awake on the same trusted Wi-Fi as the phone. This build expects the PC at `192.168.0.102`, port `8448`. Internet access alone does not connect the phone to the PC. The evaluation database is separate from the owner's records. Use only test information.
2. The services were started during verification. After a reboot, open PowerShell at the project root under the Windows account that prepared the evaluation and run the command below once. The script checks the private database, binds PHP to loopback, starts the Laravel expiry scheduler and runs a separate Apache TLS proxy. It checks the IP certificate. A message that the ports are in use means to check the existing processes first.

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\docs\stage-8\tools\Start.ps1
   ```
3. The Vivo already has **AgriVision360 Evaluation**. On a second phone transfer [the signed APK](../../mobile/build/stage8-review/AgriVision360-FYP-1.0.0-10.apk) through a trusted local transfer method, tap the file and allow that file manager to install it for this install only. Revoke that permission afterwards. USB debugging can stay off. Do not install a system certificate. If Android reports an incompatible signature, stop and check the installed package and its owner. Do not uninstall an existing app or clear its data.
4. Turn off debugging, disconnect USB and relaunch. A connected dashboard should reload its counters. Use the menu to open Marketplace, Knowledge, and Profile. The test account may already be signed in. To try your own test account, use Profile → Sign out → Create account. Use a unique test phone and a password kept outside this repository. A Service Provider needs an active service category. Email is optional. Sign in with the registered phone or email.
5. If requests time out, confirm the PC address, Wi-Fi client isolation, and whether another VPN is changing the route. Check that Windows allows inbound TCP 8448 for the individual test phones on the trusted network. Never open MySQL or port 18388 to the LAN. Do not disable the firewall or TLS. A normal browser will generally distrust this private issuer. The APK includes its own public evaluation certificate.

## What to try

- **Farmer** — Create a farm and a field in acres or kanal, then a cycle with crop, season and sowing date. Add a dated activity. Compare an estimate against the budget before and after confirmation. Record a harvest and a loss, then confirm the remaining quantity. Publish a crop listing within current stock. Review incoming offers, compare them if useful and accept only a fully covered proposal. Record a partial sale using eligible batches. Check the unused reservation is released and the selling costs draw only from this crop's share. Check recorded result to date, the closure checklist, advice and the report. Open Print preview → Print or save → Save as PDF. Check the saved file in Downloads.
- **Service Provider** — Register separately, choose a service category, publish a machinery or service listing and inspect the allowed billing units. Browse the Farmer's listing. Save it, enquire, submit an offer, and check responses in Notifications and Submitted offers. Private farm expenses should remain inaccessible. Use My Listings for drafts. The private backup image fixture is a draft.
- **Both roles** — Change the language in Profile and save. Restart. Confirm the interface direction and original record text. Search Knowledge by title and select crop and topic. Use an available language explicitly if the preferred version has no review. Try a nonmatching search, clear filters and test a withdrawal with an authorized Admin.
- **Admin** — Use the protected English portal in the [Stage 7 procedure](../stage-7/verification/report.md) with an authorized test Admin and this evaluation schema. The Wi-Fi proxy does not publish the Admin portal. The local web process is at `http://127.0.0.1:18388/admin/login`. Secure cookies require a browser supporting secure localhost contexts or the existing protected local Admin setup. Verify test accounts, bilingual categories and moderation with an audited reason. For an email-less account verify the registered phone by direct contact before issuing a temporary password. For Knowledge enter a genuine reference and reviewed content, review and publish. Publication in each language is independent. Never invent production reviews.

For the true 08:00 check schedule a future activity, allow reminders and exact alarms, leave the account signed in and note the actual device time the notification arrives. Tap it, check the activity ID and repeat after rescheduling. Reboot only with the device owner's agreement. Android force-stop suppresses alarms until the app is reopened.

## Operating the evaluation

The scripts in [tools](tools) target this workstation. Prerequisites include Flutter at C:\flutter, Android SDK at C:\androidsdk\Sdk, Android Studio JBR, Git OpenSSL, XAMPP Apache with SSL and HTTP proxy modules, installed Composer dependencies, and PHP 8.4 plus MySQL 8.4 under `%TEMP%\agrivision360-stage1-tools`. Preserve these tools before temporary-file cleanup. The scripts require the local Windows profile and its protected evaluation files. A Git checkout alone cannot reproduce the existing signing identity. Use separate PowerShell processes for tests and evaluation.

- Private state is under `%LOCALAPPDATA%\AgriVision360-Evaluation`. This includes the isolated MySQL data directory, encrypted credentials, private keys, signing store, Laravel storage, PID files, and backups. Restrict this folder and secure it with encrypted storage. Never commit or send it. Windows DPAPI protects saved secret strings. The Apache server key, raw SQL, and attachment snapshots require filesystem protection. Protect shell access to operational commands.
- The isolated MySQL server listens on 127.0.0.1 port 33328. It has a unique protected root password. The application uses a restricted DML account for `agrivision360_evaluation`. For a new machine, provision a separate MySQL 8.4 instance and empty evaluation schema with the same connection convention. Have its administrator save that instance's password with `Read-Host -AsSecureString | ConvertFrom-SecureString | Set-Content "$root\db.secure"` after creating the private folder. Never repoint test tools at a working database.
- Use [Prepare.ps1](tools/Prepare.ps1) with `-Address 192.168.0.102` for initial preparation or a replacement LAN address, then run migrations using a privileged deployment connection on the evaluation schema. The four approved service category keys come from `artisan db:seed`. Omitting this step prevents Service Provider registration. This stage adds only the non-destructive location/status and category/id indexes. Check the migration plan first. Never use fresh, reset or rollback against existing owner records.
- The following commands use the protected evaluation environment in a dedicated local PowerShell session. Run from the project root. Close this shell after administrative work. The operator must supply any genuine Admin credentials interactively.

  ```powershell
  . .\docs\stage-8\tools\Environment.ps1
  Set-Location $backend
  $env:DB_USERNAME='root'
  $env:DB_PASSWORD=Read-EvaluationSecret db
  & $php artisan migrate:status
  & $php artisan migrate --force
  $env:DB_USERNAME='av_evaluation'
  $env:DB_PASSWORD=Read-EvaluationSecret client
  & $php artisan db:seed --force
  & $php artisan schedule:list
  ```
- Use `artisan agrivision:create-admin` only for authorized provisioning. Existing Admin identities must be preserved. The email exercise uses a single-use local test SMTP receiver on loopback 19258. From the evaluation environment in the project root, `& $php docs/stage-8/tools/Smoke.php` creates disposable role fixtures, processes one reset in memory, checks token replay and exits. It does not operate a persistent mail service. Normal users need an approved live SMTP configuration to receive email. Keep recovery tokens out of logs and URLs sent to other people.
- The temporary services are independent of the normal XAMPP site. To stop after evaluation, check `web.pid`, `scheduler.pid` and `apache.pid` against the active command lines and ports. Stop only those matching evaluation processes. Keep MySQL available for the daily task. A LAN address change requires stopping the evaluation web processes, reissuing the server certificate with Prepare, rebuilding the APK and starting the services again. Preserve the same evaluation signing key. Reserve the PC address on the router where possible.
- [Build.ps1](tools/Build.ps1) builds a release APK with the private LAN API URL, public CA, original package ID and evaluation label. It signs with the isolated evaluation identity then checks the label and signature. Keep the published build number stable for this checkpoint and increment for any later update. Only the APK in `mobile/build/stage8-review` bearing the filename and checksum in the report is the handoff artifact. The intermediate Flutter release output is unsigned. No store publication or production key is involved.

## Backup and restore

The limited Windows task **AgriVision360-Evaluation-Backup** is set for 03:00 on the PC clock, daily, under the current user's interactive logon. It can catch up after a missed run and retry three times. The PC needs the user session, tools and evaluation database available. Monitor LastTaskResult and the newest manifest. Only register via [Schedule.ps1](tools/Schedule.ps1) if the task is absent. The script refuses to overwrite another task. Never point this task at an owner database.

[Backup.ps1](tools/Backup.ps1) writes a single-transaction SQL dump, private file ZIP and SHA-256 manifest and expires only timestamped evaluation backup files older than 30 days. For restore verification, pause evaluation writes and run the following command. It creates a unique database and recovery folder and refuses a name collision. It checks table checksums and SHA-256 for every referenced listing photo. A concurrent write can produce a mismatch, so investigate before relying on any failed run. MySQL and files are separate resources. Manually secure isolated restore copies as carefully as the source.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\docs\stage-8\tools\Backup.ps1 -RestoreCheck
```

Before recovering a selected older snapshot compare both artifact hashes with its manifest and restore only into a new restricted schema and private file directory. Confirm row integrity, image hashes, revocations and any subsequent anonymizations before considering a controlled cutover. The local exercise is not a production disaster recovery deployment. Production requires independent off-machine storage and monitoring.

## Reproducing automated checks

- In mobile, use `flutter analyze`, `flutter test`, and `flutter test integration_test/role_journeys_test.dart -d DEVICE_ID` on an authorized Android test device. The SDK runner uses the debug suffix. Inspect installed packages before running it. Keep the signed evaluation build for actual network tests.
- For backend tests use only a dedicated PHP shell with MySQL on 33328 and the test administrator connection. Set APP_ENV to testing, MAIL_MAILER, CACHE_STORE and SESSION_DRIVER to array, APP_DEBUG to false and DB_DATABASE to `agrivision360_stage7_test` on **this isolated server** for the coordinated PHPUnit suite. The retained Admin concurrency guard requires that exact disposable name. Run `& $php artisan test`. These tests rebuild their disposable schema.
- In a separate migrated `agrivision360_stage8_test` database on the same isolated server, run `& $php tests/Support/stage8-races.php`. The harness leaves test rows and revokes its test tokens. The performance tool creates a unique performance schema from that test schema's table definitions. Run [Performance.ps1](tools/Performance.ps1) once ports 18340–18343 are free. It terminates only the workers it started.
