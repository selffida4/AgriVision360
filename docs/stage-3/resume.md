# Stage 3 handoff · 9 December 2026

All four implementation increments are committed on `feature/stage-3-harvest-expenses`. Stage 2 baseline `ec16a33` is preserved. Increment D is `a9ddd28`. The [verification report](verification/report.md) links the bilingual previews, requirement checks and the physical walkthrough. The [technical plan](technical-plan.md) and original [M14](M14-reference.png) and [M26](M26-reference.png) visual references are retained.

## Next device session

The owner reported that the Vivo was unavailable. The six-screen Stage 3 handset pass and final owner review of all seven bilingual Stage 2 screens remain open. Check for evidence of the original 08:00 local planting notification on 9 December 2026. Keep FR-031 and AT-16 open without timestamped delivery evidence. The owner authorized implementation with those items outstanding. Stage 4 needs separate approval.

A signed ARM64 debug APK is available at `mobile/build/stage3-review/agrivision360-stage3-vivo.apk` on this workstation. Its application ID is `com.agrivision.agrivision360.stage3review`. The API endpoint is the USB-forwarded loopback URL on port 8319. The original reminder app uses the separate `.stage1` package. The standard release assembly is unsigned and requires an HTTPS endpoint when built for deployment.

From the project root, once the review database, Laravel server and Vivo are ready:

```powershell
adb devices
adb reverse tcp:8319 tcp:8319
adb install -r mobile/build/stage3-review/agrivision360-stage3-vivo.apk
```

If the ignored APK needs rebuilding, from `mobile/android` use the project's Gradle wrapper with the explicit review property. The following commands assume Java and the Android SDK from the existing Flutter setup:

```powershell
$reviewDefine = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('API_BASE_URL=http://127.0.0.1:8319/api/v1'))
./gradlew.bat :app:assembleDebug -Pstage3Review=true -Ptarget-platform=android-arm64 "-Pdart-defines=$reviewDefine"
```

The Gradle output is `mobile/build/app/outputs/apk/debug/app-debug.apk`. Check `aapt dump badging` for the complete review application ID and `apksigner verify` for the signature before using a rebuilt APK. Install the verified file and follow the [Vivo walkthrough](verification/report.md#vivo-walkthrough-for-the-next-device-session).

## Local data

The disposable MySQL 8.4.13 data directory is under `%TEMP%/av3-db-61602043b6994c9e97ed98c2c11a1b23`. Bind it to loopback port 33319. Use `agrivision360_stage3_review` for the review API and `agrivision360_stage3_test` for destructive test migrations. The original project database uses port 33307. Start Laravel with the review connection set explicitly, then serve it on 127.0.0.1:8319. Create a fresh QA Farmer for the device. The automated review account was signed out. The saved [response evidence](verification/review-responses.json) can reproduce the host previews even if the temporary database has expired.

## Policy for later stages

Stage 5 still needs an owner decision on estimated selling costs in sale proceeds. Stage 6 still needs an owner decision on outstanding estimates at closure and in final crop profit. The confirmed-expense decision applies to crop budgets.
