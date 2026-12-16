# Energygram push enablement runbook

Как включить пуши в форке после enrolment в Apple Developer Program.
Разведано 16.12.2026 по исходникам + issues TelegramMessenger/Telegram-iOS (#29, #49, #178 — автор Nicegram).

## Архитектура: как пуши вообще работают у форков

Telegram — федеральная инфраструктура по api_id:

1. Клиент получает APNs token от iOS (топик = bundle id приложения).
2. `account.registerDevice(tokenType: 1 apns / 9 voip, token, appSandbox, secret)` шлёт токен серверам
   Telegram вместе с master-key для E2E-шифрования payload'а (расшифровка в Notification Service Extension).
3. Серверы Telegram пушат в APNs **сертификатом, загруженным владельцем api_id** на
   `https://my.telegram.org/apps/apns_cert`. Не своим ключом Telegram FZ-LLC — ключом того api_id,
   под которым клиент авторизован.

Следствия:
- **Relay-сервер не нужен.** Пуши — вопрос правильного сертификата на портале, а не инфраструктуры.
- VoIP-пуши (tokenType 9) несут не только звонки: live location, обновления DC IP, отзыв уведомлений
  при удалении сообщений, отзыв сессий. Всё это заработает вместе со звонками.
- Один комбинированный сертификат покрывает APNS + VoIP (подтверждено автором Nicegram).

## Текущее состояние клиента (уже готово)

- `energygram-configuration.json`: api_id 36782782, bundle `app.energygram.ios`, tokenEnvironment
  выбирается по `#if DEBUG` → release-установки регистрируются как production — совпадает с
  `aps-environment: production` в профилях.
- Профили в `build-input/fake-codesigning-energygram/profiles/` уже содержат полный набор
  entitlements: aps-environment, pushkit.unrestricted-voip, app groups, iCloud, siri, associated domains.
  Это зеркало того, что нужно от настоящего аккаунта — реальные профили генерятся с тем же набором.
- Клиентский код пушей полностью upstream: ничего в исходниках менять не надо.

## Чеклист enrolment-day

### 1. Apple Developer Portal

- [ ] Explicit App IDs: `app.energygram.ios` + все extensions (NotificationService, NotificationContent,
  Share, Intents, Widget, BroadcastUpload, watch-таргеты) с точными bundle-суффиксами из профилей.
  Capabilities: Push Notifications, App Groups, iCloud, Siri, Associated Domains, Sign in with Apple.
- [ ] App Group `group.app.energygram.ios` (сверить с группами в профилях) — зарегистрировать.
- [ ] APNs certificate: **Apple Push Services** (универсальный, покрывает production обычных и voip)
  + sandbox-вариант, если портал различает. CSR → cert в портале разработчика.
- [ ] Distribution certificate (Apple Distribution) + provisioning profiles для каждого таргета
  (ad-hoc для OTA-установок, с UDID устройств обоих пользователей).

### 2. PEM для my.telegram.org

```
# Экспортировать cert+key из Keychain в p12, затем:
openssl pkcs12 -in apns-cert.p12 -out apns.pem -nodes
# В PEM должны быть И сертификат, И приватный ключ (без пароля — флаг -nodes).
```

- [ ] Загрузить production PEM на `https://my.telegram.org/apps/apns_cert` для api_id 36782782.
- [ ] Загрузить sandbox PEM туда же (отдельный слот) — для debug-сборок.

### 3. Пересборка

- [ ] `team_id` в `build-input/energygram-configuration.json` → реальный team id аккаунта
  (сейчас стоит C67CF9S4VU — чужой, из имени сертификата-заглушки).
- [ ] Заменить `build-input/fake-codesigning-energygram/certs/` и `profiles/` реальными ассетами
  (структура каталога та же; process-and-sign потребляет её прозрачно).
- [ ] `is_internal_build`/`is_appstore_build` — оставить как есть (internal-тип отдельно разумен для форка,
  wave-5o уже выключил его дренажный side-effect).
- [ ] Release-сборка, OTA-публикация по стандартному пайплайну (AGENTS.md).

### 4. Верификация (на устройстве, по порядку)

- [ ] В логе устройства: `didRegisterForRemoteNotificationsWithDeviceToken` с ненулевым токеном —
  значит APNs выдал токен под наш bundle (энтитлменты сработали).
- [ ] Ручной тест APNs напрямую (curl HTTP/2 к api.push.apple.com с нашим ключом) — payload доходит,
  приложение в фоне просыпается.
- [ ] Сообщение от другого аккаунта при свёрнутом приложении → пуш через серверы Telegram.
- [ ] Звонок при убитом приложении → voip-пуш, CallKit-экран.
- [ ] Удаление сообщения с другого клиента → исчезновение уведомления (revoke через voip).

## Риски и открытые вопросы

- **Кто владеет api_id 36782782?** Сертификат грузится на my.telegram.org в аккаунт, создавший это
  api_id. Если это не аккаунт пользователя — нужен доступ/пересоздание api_id на своём.
- **Свежие жалобы (2024–2025, issue #1495/#1897)**: у части форков пуши не работают даже после
  загрузки сертификата. Непонятно, сломал ли Telegram портал или это production/sandbox-мисматчи.
  Митигация: верификация по шагам выше — ручной APNs-тест изолирует сторону Telegram.
- **iOS 13+ voip-ограничение**: если по voip-пушу не показан CallKit, iOS убивает приложение и перестаёт
  доставлять voip-пуши. Upstream-код это обрабатывает (показывает/завершает dummy-call), форк наследует
  обработку — но это первое место для отладки, если voip-пуши "отваливаются через некоторое время".
- **OTA-установка без TestFlight**: ad-hoc distribution — aps-environment production, всё консистентно.
  Текущий вектор установки (ipa.lightperson.me) продолжает работать.

## Ссылки

- https://github.com/TelegramMessenger/Telegram-iOS/issues/29 — загрузка сертификата, формат PEM
- https://github.com/TelegramMessenger/Telegram-iOS/issues/178 — voip-пуши у форков (автор Nicegram)
- https://github.com/TelegramMessenger/Telegram-iOS/issues/49 — APP_PUSH_CERT_MISSING для voip
