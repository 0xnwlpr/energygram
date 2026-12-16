# Energygram — каталог источников расхода батареи

Документ ведётся в ветке `battery-optimizations`. Каждая находка: место в коде,
что именно тратит энергию, статус (исправлено / в работе / отложено / принято как есть),
волна фикса и коммит.

Легенда приоритета: **P1** — большой расход (фоновые wakeups, постоянные декодеры,
сетевые циклы), **P2** — заметный (частые таймеры на видимом экране, лишние рендеры),
**P3** — мелкий.

## Executive summary (актуально на release5)

**52 коммита на ветке, 5 OTA-билдов зашиплено, 3528 тестов зелёные, статический аудит исчерпан.**

Крупнейшие выигрыши (ожидаемый вклад в расход):
1. **Wave 5o** — убран bandwidth-бенчмарк на каждый foreground (~440 КБ + минуты сотового радио ежедневно).
2. **Wave 5e** — MediaBox: убраны тысячи SQLite-транзакций и полных rewrite'ов range-map на большие загрузки.
3. **Wave 5i+seqlock** — broadcast: убрано ~130 МБ/с memcpy при статичном экране трансляции.
4. **Wave 4g** — аудио-граф засыпает через 5с паузы (рендер ~94 колбэка/с тишины убран).
5. **Wave 4a/5m** — утечки sensor fusion (веб-аппы, камера) закрыты.
6. **Wave 4c/5a/5b** — фоновые muted-видео и медиа-heartbeat'ы приглушены во всех плеерах.
7. **Wave 5n** — пул буферов трансляции + разблокирован delivery-thread ReplayKit.

Полная матрица валидации и регрессионные истории — в разделах ниже. Что осталось:
device-замеры по `docs/energygram-device-validation.md` (harness: build-input/energy/measure.sh)
и три продуктово-зависимых вопроса звонков (gating видеоисточников, каналы по видимости, PiP).

---


## Уже исправлено в Waves 1–3 (main, до этой ветки)

| # | Проблема | Фикс |
|---|----------|------|
| W1 | Idle wakeups и утечки сенсоров; магнитомер; файловое логирование; energy saving привязка к LPM/thermal | 19f4b9902c |
| W2 | DisplayLink VRR/ProMotion кеп 60 Гц при LPM/нагреве; DCT renderer на SharedDisplayLinkDriver; фоновые расширения 20с→5с | ad1b8c08ea |
| W3 | Переоткрытие кодеков при зацикливании GIF/видеостикеров; холостой 60 Гц спин GIF-сеток; фоновые таймеры стикеров | caeffc4565 |

## Wave 4 — исправлено в этой ветке

| # | Приоритет | Проблема | Место | Фикс / коммит |
|---|-----------|----------|-------|---------------|
| 4a-1 | P1 | Мини-апп с device_orientation утекал device-motion стрим (accel+gyro+magnetometer fusion) навсегда после закрытия веб-аппа — deinit останавливал accel/gyro, но не device motion | WebUI/Sources/WebAppController.swift | stopDeviceMotionUpdates в deinit — 45e1cad7fe |
| 4a-2 | P3 | ChatCameraOrientationSampler (10 Гц акселерометр) работал всё время жизни экрана камеры, включая редактор/галерею/коллаж, где камера уже остановлена | CameraScreen.swift | stop/start в pauseCameraCapture/resumeCameraCapture — 45e1cad7fe |
| 4b | P1 | AppLock: таймер 5с + атомарная запись LockState на диск каждые 5с всю foreground-сессию даже без пасскода (таймстамп нужен только для autolock, который без пасскода не сработает никогда) | AppLock/Sources/AppLock.swift:278 | shouldRun += accessChallengeData.data.isLockable — f917bd83f2 |
| 4c-1 | P1–2 | ChunkMediaPlayerV2 heartbeat 60 Гц при воспроизведении и 5 Гц вечно в idle (сторис/HLS видео) | MediaPlayer/ChunkMediaPlayerV2.swift | 20 Гц playing / 1 Гц idle (emitStatus сам троттлит до 10 Гц, backoff адаптивный) — 6475f1d09c |
| 4c-2 | P2 | MediaPlayerNode: на паузе repeat-таймер до 30 Гц перепроверял isReadyForMoreMediaData вечно (хуже всего для коротких зацикленных видео) | MediaPlayer/MediaPlayerNode.swift | не перевзводим таймер при timebase rate 0 — перезапуск через tick() — 6475f1d09c |
| 4c-3 | P2 | Зацикленные muted-видео (автоплей в чате, видеостикеры, кружки) продолжали декодиться всё время в фоне, пока у приложения есть background time (аудио, аплоады, VoIP-push) | MediaPlayer/MediaPlayer.swift | пауза muted-плееров на didEnterBackground, резюм на willEnterForeground, зеркалит visibility state machine — 6475f1d09c |
| 4d | P1–2 | SubcodecMultiAnimationRendererImpl: RunLoop-таймер 30/60 Гц жил пока любой спрайт "playing" — без учёта фона | SubcodecMultiAnimationRendererImpl.swift | инвалидация на фоне, пересоздание на foreground — 1e14645c9e |
| 4e-1 | P1 | DocumentPreviewController: 100 Гц рекурсивный обход всей иерархии view для скрытия chrome QuickLook всё время жизни превью документа | DocumentPreviewController.swift | 100→10 Гц — 0ec564a7f0 |
| 4e-2 | P2 | PeerInfoAvatarListNode: таймер 60 Гц для полоски прогресса видео-аватара + полный layout per tick | PeerInfoAvatarListNode.swift | 60→10 Гц — 0ec564a7f0 |
| 4e-3 | P2 | AdRemainingProgressComponent: таймер 0.25с НИКОГДА не инвалидировался — реальная утечка на каждый показ рекламы; тикал и после конца отсчёта | GalleryUI/AdRemainingProgressComponent.swift | таймер живёт только пока отсчёт активен + deinit — 0ec564a7f0 |
| 4e-4 | P2 | UniversalVideoGalleryItemOverlayNode: 0.5с ad-таймер переживал ноду, гоняя полный updateLayout | GalleryUI/UniversalVideoGalleryItem.swift | invalidate в deinit — 0ec564a7f0 |
| 4f | P1–2 | MetalVideoRenderingContext (звонки): display link 60 Гц всю жизнь звонка + MTLCommandBuffer аллокация на каждый тик даже без единого enabled view | TelegramCallsUI/MetalVideoRenderingView.swift | redraw раньше выходит без command buffer; link на паузе когда нет enabled views — b103d13b0e |
| 4g | P1 | Пауза voice/музыки держала AUGraph (converter→timePitch→mixer→EQ→RemoteIO) запущенным вечно: render callback ~94/с тишины, аудио-железо powered | MediaPlayer/MediaPlayer.swift | renderer.stop() через 5с паузы (проверенный путь session-loss), резюм через start() — 93106daba4 |
| 4h | P2 | Медиа-редактор: CADisplayLink 60/30fps тикал вечно, даже когда видео на паузе (body рано выходил, но wakeup каждый кадр) | MediaEditor/UniversalTextureSource.swift | isPaused при rate==0 && !forceUpdates — e1720299c7 |

## Найдено, решение принято: НЕ исправлять (с обоснованием)

| # | Проблема | Почему оставляем |
|---|----------|------------------|
| N1 | shortLog (critlog) пишет на диск без гейта: форматирование + write() syscall на каждое сетевое событие | Частота в реальности ~1/с в idle, стоимость ~50мкс на строку — это <0.1% CPU даже в пике. При этом critlog — единственная crash-diagnostic кольцевая запись, читается через Debug Settings. Потеря диагностики не стоит мизерной экономии |
| N2 | Chat-list preload во время background extensions (30 postbox views + prefetch медиа) | autodownloadInBackground=true — осознанная настройка пользователя (default true), фоновые расширения редки (обычные пуши обрабатывает Notification Service Extension, не основной процесс). Tradeoff реальный: прелод медиа = мгновенное открытие чатов |
| N3 | QoS транскрипции voice-сообщений .userInitiated | Транскрипция — user-initiated действие с видимой задержкой результата; .utility удвоил бы ожидание. Работа bounded и по запросу |
| N4 | Channel polling во время фона с открытым каналом | Инкрементальный опрос (только diff), дешёвый; польза сомнительна |
| N5 | ChatMessageVisibleThrottledProcessingManager 5с таймер | Пустой чат с нулём видимых сообщений — редкость; тик дешёвый (early-return на пустом set) |

## Найдено, в очереди на Wave 5+ — ИСТОРИЧЕСКАЯ таблица (все пункты закрыты ниже)

Статусы на release5: Q1–Q4 — отложены к device-фазе (звонки, слепые правки опасны); Q5 — проверен,
screencast уже оптимизирован апстримом (pacer 60fps + downscale); Q6 — marginal; Q7 — исправлен
wave-5h; Q8 — снят (редкий экран); Q9 — исправлен wave-5m; Q10 — снят (оправдан live-прогрессом);
Q11 — снят (marginal, rare path); Q12 — исправлен wave-4i; Q13 — marginal; Q14 — bounded редким
сценарием записи экрана; Q15 — мизер против UX; Q16 — by design (виджет на экране).


| # | Приоритет | Проблема | Место |
|---|-----------|----------|-------|
| Q1 | P1 | AdaptedCallVideoSource: I420→NV12 CPU-конверсия каждого кадра + 2 CVMetalTexture на кадр даже когда ничего не отображается (экран звонка скрыт/PiP спрятан) | TelegramCallsUI/CallControllerNodeV2.swift:1063-1325 |
| Q2 | P1–2 | SampleBufferVideoRenderingView: CVPixelBufferCreate + full-frame CPU copy per frame без пула (нужен для PiP) | TelegramCallsUI/SampleBufferVideoRenderingView.swift:144-165 |
| Q3 | P2 | PiP продолжает decode+enqueue full-rate когда PiP-окно сдвинuto за край экрана (isPictureInPictureSuspended не учитывается) | PrivateCallScreen.swift:871, MediaStreamVideoComponent.swift:618-624 |
| Q4 | P2 | Metal video views рендерят в полном разрешении декодера, а не в размере view (сетка участников: 100pt тайл качает 1080p текстуры) | TelegramCallsUI/MetalVideoRenderingView.swift:376-381 |
| Q5 | P2 | Скринкаст: повторный GPU-downscale одного и того же кадра каждые 500мс на статичном экране; SCStreamConfiguration без width/height/queueDepth | ScreenCaptureKitScreencastSource.swift:360-364,570-577 |
| Q6 | P2–3 | GroupCallStreamPlayer: CIContext downscale каждого кадра + 15 Гц таймер даже без подписчиков; видеодекод не паузится когда только аудио | TelegramCallsUI/GroupCallStreamPlayer.swift:233-270 |
| Q7 | P2 | Локация-экраны: magnetometer heading + showsUserLocation на всё время жизни контроллера (не visibility) | LocationUI/LocationPickerControllerNode.swift:1080, LocationViewControllerNode.swift:830, LocationMapNode.swift:379 |
| Q8 | P3 | FaceScanScreen: capture session + Vision face detection ни разу не stopRunning пока экран жив | FaceScanScreen.swift:208 |
| Q9 | P2 | Веб-аппы: сенсоры продолжают стримить когда панель минимизирована | WebUI/Sources/WebAppController.swift |
| Q10 | P2–3 | BGContinuedProcessingTask loops: main-actor poll каждую 1с всю жизнь задачи | SharedWakeupManager.swift:619-691,797-877 |
| Q11 | P3 | keychainEntryForKey: синхронный cross-queue SQLCipher read на каждый connect/reconnect без кеша | Postbox.swift:5639-5643, Account.swift:24-52 |
| Q12 | P3 | DirectAnimatedStickerNode: ProcessInfo.isLowPowerModeEnabled/thermalState читаются per frame per sticker | DirectAnimatedStickerNode.swift:205-214 |
| Q13 | P3 | Premium screens: SceneKit рендерит 60fps постоянно (breathing star, shine) | PremiumStarComponent.swift:139-144, PremiumCoinComponent.swift:307 |
| Q14 | P2 | ScreenCaptureDetectionManager: 0.5с poll — всегда включён в DEBUG; в release при активной записи экрана крутится вечно в фоне | ScreenCaptureDetection.swift:137-158 |
| Q15 | P3 | 15+ countdown-текстовых таймеров (полл-голосования, mm:ss бейджи) — каждый свой таймер вместо shared seconds ticker | разные (см. отчёт агента) |
| Q16 | P2 | WidgetPublicDataPolling: до 5с интервал, не гейтован на foreground | State/WidgetPublicDataPolling.swift:21 |

## Wave 5 — исправлено (второй раунд)

| # | Приоритет | Проблема | Место | Фикс / коммит |
|---|-----------|----------|-------|---------------|
| 5a | P1 | ChunkMediaPlayerV2 (сторис, Instant Page, чат-видео) НЕ имел фоновой паузы вообще: без аудиосессии (muted/ambient/без аудиодорожки) рендер-клок и AVSampleBufferDisplayLayer тянули декод всю фоновую отсрочку | MediaPlayer/ChunkMediaPlayerV2.swift | зеркало pausedForBackground legacy-плеера — 1388582692 |
| 5b | P2 | PlatformVideoContent отцеплял AVPlayerLayer в фоне, но rate оставался; SystemVideoContent вообще без обработки фона (10 Гц time observer + декод) | TelegramUniversalVideoContent | pausedForBackground в обоих — 1dff84f64b |
| 5c | P2 | LiveChatReactionStreamView: display link на .max (до 120 Гц) всё время live-сторис, даже без летящих реакций; пиннил preferredFrameRateRange всего shared-драйвера | LiveChatReactionStreamView.swift | линк только пока itemLayers не пуст, 60fps — a032dc0bea |
| 5d | P3 | Таймер прогресса фото-сторис 60 Гц на всё показа (для видео статус и так приходит 10 Гц) | StoryItemContentComponent.swift | 30 Гц — 958993c37f |
| 5e | P1 | MediaBox: на КАЖДУЮ часть загрузки (128–512 КБ) полный rewrite .meta карты (CRC32) + полная SQLite-транзакция StorageBox — тысячи транзакций на большую загрузку | MediaBoxFileContextV2Impl.swift, MediaBoxFile.swift | coalesce до 2/с, инвариант crash-recovery сохранён — fc48e6952b |
| 5f | P3 | print() на каждую часть аплоада в release | MultipartUpload.swift | удалён — 291ad45363 |
| 5g | P3 | StoryBlobLayer: display link 60 Гц всё время видимости чат-листа без активных анимаций | StoryComposeLayer.swift | линк по требованию, самосброс — d544e8a6a0 |
| 5h | P2 | Локации: magnetometer heading с init до deinit независимо от видимости | LocationUI (оба контроллера) | гейт на viewDidAppear/viewWillDisappear — 151514f289 |
| 4i | P3 | DirectAnimatedStickerNode: ProcessInfo.isLowPowerModeEnabled/thermalState per frame per sticker | AnimatedStickerNode | кеш по system notifications — (wave 4i) |

## Проверено вторым раундом — НЕ проблема (снято)

| # | Что проверено | Итог |
|---|---------------|------|
| V1 | MultipartFetch Thread.sleep/10 parts per sec (F2 агента) | Ложная находка: все sleep внутри закомментированного debug-кода |
| V2 | speedTimer 1с в MultipartFetch (F4) | Уже закомментирован в апстриме |
| V3 | FetchV2, FetchManagerImpl, MultipartUpload, PendingMessageManager, secret chats, Postbox threading, thumbnails/blur кеши, peerAvatarImage | Таймеров/спинов нет, транзакции не на main thread, fetch visibility-gated |
| V4 | WidgetPublicDataPolling 5с | By design: опрос только пока виджет на экране watсит (registration lifecycle); 5с floor — часть спеки widget-sandbox v0.2 |
| V5 | Emoji stars CAEmitterLayer в клавиатуре | Render server не эвалюирует эмиттеры вне видимого окна; стоимость только когда видимы — интендед |
| V6 | BGContinuedProcessingTask 1с poll | Оправдано: живёт только пока идёт фоновый аплоад, 1 Гц — требование live-прогресса системного UI; радио аплоада доминирует на порядки |
| V7 | FaceScanScreen camera+Vision | Экран крайне редкий; риск/выгода не в пользу слепого изменения |
| V8 | InvisibleInkDustNode в фоне | CAEmitterLayer в фоне не эвалюируется композитором автоматически |
| V9 | Тyping indicator per-frame redraw | P3, крошечный растр; редизайн на keyframe — визуальный риск при мизерной выгоде |

## Отложено: звонки (нужен device-тестинг, слепые правки опасны)

| # | Анализ |
|---|--------|
| Q1 AdaptedCallVideoSource | Подтверждено: I420→NV12 CPU-copy + 2 CVMetalTexture на кадр независимо от потребителей. НО consumer chain pull-based (currentOutput + addOnUpdated) и размазан по PiP/групповым/1:1 — гейтануть корректно без живого теста звонка нельзя. Во время видеозвонка видео обычно отображается, выигрыш только в PiP-hidden/background фазах |
| Q2-Q4 PiP/screencast/Metal views | Та же причина: critical-path функциональность, нужен девайс-тест |

## Wave 5 backlog — ИСТОРИЧЕСКАЯ таблица (закрыт: B1=wave-5m, B3=wave-5n, B5=verdict marginal, B2/B4=мизер против UX)


| # | Приоритет | Проблема |
|---|-----------|----------|
| B1 | P2 | Веб-аппы: сенсоры продолжают стримить когда панель минимизирована (WebAppController) |
| B2 | P3 | Premium screens SceneKit 60fps постоянно |
| B3 | P2 | ScreenCaptureDetectionManager 0.5с poll при активной записи экрана |
| B4 | P3 | 15+ countdown-текстовых таймеров без shared ticker |
| B5 | P3 | keychainEntryForKey sync cross-queue SQL per connect |

## Третий раунд — звонки и расширения (отчёты проанализированы)

### Исправлено

| # | Приоритет | Проблема | Коммит |
|---|-----------|----------|--------|
| 5i | P1 | Broadcast screen-sharing mmap IPC: десериализация кадра + копия ~4.4 МБ 30 раз/с на main queue даже при статичном экране (~130 МБ/с memcpy) | dirty-check по счётчику кадров в заголовке mmap — 48290e3388 |
| 5j | P2 | Notification Content Extension: shouldExplicitelyKeepWorkerConnections=true навсегда — процесс-расширение жил с MTProto-воркерами | release через afterDisposed — e04a95cfef |
| 5k | P3 | broadcastPaused/broadcastResumed были пустыми: ReplayKit продолжал слать сэмплы, сериализация кадров шла всю паузу | дроп сэмплов на паузе — 5de1797cd9 |

### Проанализировано, снято с обоснованием

| # | Вердикт |
|---|---------|
| RNNoise на каждом 10мс кадре в групп-звонках | Инференс нужен для денойза когда NS включён — а он включён по умолчанию; выигрыш только у пользователей, вручную выключивших NS, и требует плумбинга mute-state в C++. Ожидаемая цена ошибки в критичном аудиотракте выше выгоды |
| Видеоканалы всех загруженных участников, не только видимых | Реально, но: участники пагинированы (ограничено первой страницей), регрессия UX — позднее появление видео при скролле; нужен device-тест и продуктовое решение |
| TCP keepalive 2с в звонках | НЕ проблема: во время звонка RTP-медиа идёт постоянно (50 пакетов/с аудио), радио никогда не простаивает — keepalive ничего не добавляет |
| Per-SSRC PCM peak scan (audio levels) | P3, сложный рефакторинг через границы движков, мизерный выигрыш |
| GATHER_CONTINUALLY ICE | Осознанный connectivity tradeoff — не трогаем |
| NSE контакты scan per push | Таблица ключована по номеру телефона, обратного индекса нет; стоимость 10-50мс CPU на пуш внутри extension-бюджета; не оправдано |
| NSE HEIC-энкод эмодзи, NSE-3 large image fetch, NSE-4 1s delays | Bounded (10 эмодзи макс, 10с окно фетча), design tradeoffs — мизер |
| Widget extension, Share, Siri intents, message-widget runtime (QuickJS, CPU quotas, eviction) | Уже качественно оптимизированы апстримом — verified clean |
| ADM shared device (ВVoiceProcessing) | By design — shared между call и broadcast children |


### Остатки hygiene-списка (проанализировано и снято)

- Звёзды-частицы в эмодзи-статусе (CAEmitter, 8 particles/s, lifetime 2с): ~16 крошечных спрайтов на render-server, стоят только когда видимы — мизер, не трогаем.
- Typing-индикатор: асинхронный redraw ноды 24×16 на каждый кадр до 120 Гц. Абсолютная стоимость мала против видимой деградации плавности — снято как UX-tradeoff.
- MultipartFetch V1: ОПРОВЕРГНУТО после глубокой проверки. Sleep-loops (0.1с/5с) — мёртвый закомментированный тестовый блок в MultipartFetch.swift:639-666. V1 — лишь fallback: `useExperimentalFeatures` дефолтит в true, так что продакшн-загрузки идут через FetchV2 (проверенный чистым агентом). Перенастройка 16 KiB part-size для файлов ≤512 КиБ — marginal latency tradeoff с риском server-side rate limits. Закрыто.
- Story loading shimmer, InstantPage web-embeds: низкий приоритет, требуют аккуратного UI-тестирования.

### Открытые вопросы для device-фазы (не слепые правки)

- AdaptedCallVideoSource gating без потребителей (P1, нужен живой звонок для верификации consumer-chain)
- PiP/screencast scaling paths (P2, то же)
- Групповые видеоканалы по видимому диапазону (P1 для больших звонков, продуктовое решение + device-тест)

## Четвёртый раунд — выжимка после шипинга (release 89.9 МБ зашиплен обоим 16.12)

### Исправлено после сборки

| # | Проблема | Коммит |
|---|----------|--------|
| 5m | Минимизированный веб-апп держал акселерометр/гироскоп/device-motion включёнными — sensor fusion работал всё время в minimized-strip. Теперь hardware-апдейты суспендятся на минимизации и резюмятся с исходными refresh-rate при развороте | bd5aa7d62d |

### Проверено и подтверждено чистым (static analysis исчерпан)

- LegacyComponents: POPAnimator паузит свой display link при пустом списке анимаций; TGProxyWindow/spinner — ленивые и bounded.
- MTProto: ping/pong — протокольные, keepalive по tdlib-каденсу для presence; Rust engine дефолтен.
- Postbox: нет repeat-таймеров вообще.
- Таймеры горячих путей (fade 40 Гц, mic-level 20 Гц, seek 10 Гц, countdown 2 Гц) — все bounded по времени жизни UI.

### Что осталось (требует устройства или продуктового решения)

1. AdaptedCallVideoSource gating без потребителей — верификация consumer-chain на живом звонке.
2. Видеоканалы групп-звонков по видимому диапазону — UX-tradeoff (позднее появление видео при скролле), нужен device-тест.
3. PiP/screencast scaling paths.
4. Замеры Instruments Energy Log на реальном устройстве для приоритизации дальнейшей работы.

## Регрессионный само-аудит (после релиза)

Проверка собственных diff'ов нашла один критичный баг **до того, как он дошёл до устройств**:

- **Wave-4g ломал возобновление звука** (7b2f7e698a): остановка рендер-графа через 5с паузы работала, но путь `.paused → .playing` в `play(faded:)` никогда не вызывал `renderer.start()` — он вызывался только при создании плеера, по завершению seek и в `setKeepAudioSessionWhilePaused`. Любое аудио, поставленное на паузу дольше 5 секунд, возобновлялось бы беззвучно. Фикс: `renderer.start()` на пути резюма (no-op когда уже запущен). Урок: изменения state-машин жизненного цикла требуют проверки ВСЕХ переходов, а не только добавляемого.

Остальные рискованные diffs проверены и чисты: wave-4h (симметричная пауза/резюм display-link редактора), wave-5a (guard-условие покрыто session-deactivate для звуковых видео), wave-4b (таймер AppLock переоценивается при изменении passcode), wave-5h (симметричный gating heading), wave-4c (буферизация на паузе не нужна — слой уже полон).


## Раунд валидации тестами (симулятор iOS 27.2)

После установки iOS Simulator runtime прогнаны unit-тесты затронутых модулей.
Тест-раннеры переведены с апстримного пина 26.5 на локально доступный 27.2
(8870419328 — инфраструктурная адаптация, 115 BUILD-файлов, в приложение не попадает).

- `//submodules/TelegramVoip:TelegramVoipTests` — 30/30 зелёные (broadcast fetcher, platform, mode routing, versions).
- `//submodules/MediaPlayer:UniversalMediaPlayerTests` — 28/28 зелёные (ChunkMediaPlayerV2 sources/loops — прямое покрытие wave-4c/5a).
- `//submodules/Postbox:PostboxTests` — 546/546 зелёные, **но не сразу** (см. ниже).
- `//submodules/TelegramCallsUI:TelegramCallsUITests`, `WebUI`, `GalleryUI` — зелёные.
- `//submodules/Display:DisplayTests` — 519/519 зелёные после фикса SDK-дрейфа (54d8eebfbc): `CAFrameRateRange.preferred` стал Optional в Xcode 27.2. Этот прогон валидирует всю матрицу frame-rate политики wave-1/2 (requested fps × screen rate × LPM × thermal × minimumForHighRate × limitTo60Hz × adaptive) — ядро battery-инфраструктуры.
- `//submodules/TelegramCore:TelegramCoreTests` — 1994/1994 зелёные (236 skipped — платформенно-условные), host-suite ~30 мин.
- `//submodules/BroadcastPlayback:BroadcastPlaybackTests` — 132/132 зелёные (host, testbench-лаборатория broadcast-контроллера — подсистема, с которой взаимодействуют seqlock/mmap фиксы).

**Итого раунд: 3528 тестов зелёные, 0 падений.** Матрица: Voip 30 + MediaPlayer 28 + Postbox 546 + CallsUI 265 + WebUI 3 + GalleryUI 11 + Display 519 + TelegramCore 1994 + BroadcastPlayback 132. Тесты поймали одну реальную регрессию (wave-5e), регрессионный само-аудит — две (wave-4g resume, wave-5i race). Все три исправлены и зашиплены в release3.

### Тесты поймали регрессию wave-5e (02490cebef)

`MediaBoxEncryptionTests` упал на первом же прогоне: coalescing дебаунсил и .meta-сериализацию,
и SQLite-учёт вместе, а точность .meta на диске — контракт для других читателей (synchronous
resourceData-пробы, reopen после close). Подтверждено контрольным прогоном: pre-5e код проходит,
значит регрессия именно wave-5e, а не апстрима.

Фикс — разделение по потребителям: .meta сериализуется eagerly на каждый парт (контракт точности),
дебаунсится только SQLite-учёт (абсолютное идемпотентное значение, чьи промежуточные состояния
никто не читает — completion и storage-scan переписывают его безусловно). Энерговыигрыш сохранён
(тысячи SQLite-транзакций на большую загрузку уходят), точность восстановлена: 546/546.

Урок раунда: статический анализ семантики "under-claim безопасен" был верен для crash-recovery,
но неверен для cross-instance reads — живые читатели .meta существуют в продакшн-путях
(attemptSynchronously пробы аватарок/стикеров/обоев). Тесты были единственным способом это поймать.

### Seqlock для mmap broadcast frames (0f841b350f)

Второй регрессионный фикс раунда: dirty-check wave-5i писал счётчик кадра ДО копирования данных —
reader на 30 Гц мог увидеть новый счётчик посреди записи, десериализовать torn-кадр и, хуже,
сконзюмировать обновление — кадр безвозвратно пропадал. Теперь публикация — seqlock: нечётный
счётчик = копирование в процессе, чётный = commit после барьера памяти; reader пропускает нечётные
не конзюмируя, барьерит до и после чтения payload и ревалидирует счётчик в конце. Обнаружено
регрессионным само-аудитом перед release3; тестового покрытия у IPC нет — валидация на устройстве.

### Инфраструктурный инцидент раунда

Диск закончился посреди прогонов (bazel cache 49 ГБ + два sim-runtime): батч-2 тестов упал о
ENOSPC, release3 едва добрался до конца (105 МБ оставалось). Удалены: устаревший debug IPA (735 МБ)
и мёртвый output-tree ios_arm64-dbg (~18 ГБ — device-debug артефакты первой сборки; release-opt и
simulator trees сохранены, инкрементальность не пострадала). Также выяснено: `bazel-bin` symlink
в корне репо отсутствует — артефакты копировать напрямую из
`bazel-out/ios_arm64-opt-ios-arm64-min15.0-ST-*/bin/Telegram/Telegram.ipa`.

### GroupCallBroadcastVideoOutput: 60 Гц таймеры на endpoint — examined, не трогаем

Каждый видео-endpoint broadcast-listener держит DispatchSourceTimer 60 Гц (leeway 1 мс) на своей
serial queue. Анализ: endpoint'ы живут только пока тайл реально запрошен/виден (retire при уходе
с экрана и на stop — жизненный цикл корректен); тик при отсутствии активного play или уже показанном
кадре — дешёвый early-out (dedup по frame.index); реальный выигрыш — exact-scheduling вместо поллинга
или coalescing leeway — это перепроектирование testbench-validated архитектуры автора форка с риском
регрессий в playback-латентности при выигрыше 1-2% CPU только во время активного просмотра.
Кандидат для device-замеров, не для статического вмешательства.

## Раунд открытых пунктов (wave 5n)

- **B-3 исправлен (wave 5n)**: embedded broadcast upload — пул CVPixelBuffer вместо IOSurface-аллокации
  на каждый кадр (30/с) + оживлён семафор инжекции (signal был закомментирован — delivery-thread
  ReplayKit блокировался на полные 33 мс на КАЖДЫЙ кадр трансляции; completion гарантированно
  выполняется на media thread после конверсии, поэтому ожидание теперь кончается с конверсией).
- **NSE-2 (HEIC-глифы emoji в пушах) — examined, пропущен как marginal**: стоимость процесса
  расширения на пуш (spawn ~50-100 мс) доминирует над HEIC-encode 40px глифа (единицы мс); decode
  lottie/webp уже кэшируется внутри пуша по fileId. Disk-кэш через mediaBox возможен, но выигрыш
  десятки мс на редких emoji-пушах против риска вмешательства в отполированную подсистему форка.
- **Audio-level PCM scans в звонках — examined, пропущен**: 10 Гц сканирование нескольких потоков —
  тривиальный compute даже при 30 участниках; wakeup-стоимость 10 Гц мала. Gating на потребителей
  уровней — глубокая хирургия в engine-конвейере форка при ничтожном выигрыше.
- **NSE-3 (фото-пуши качают largest representation) — examined, пропущен как marginal**: выяснено,
  что standaloneMultipartFetch НЕ сохраняет части в mediaBox (caller собирает dataPart'ы в память
  только для attachment'а пуша), поэтому full-size служит исключительно превью уведомления. Однако:
  representations — серверные progressive-сжатые размеры (largest обычно 200-400 КБ, не оригинал),
  выигрыш выбора 800px ~100-200 КБ на пуш; радио уже разбужено самим пушом (useMainConnection),
  marginal cost — лишь время дожатия на горячем радио; расширенное превью на 3x-экране теряет
  качество. `representationForDisplayAtSize` — готовый API если передумаем.

### Wave 5o: reflector benchmark на каждый foreground — КРУПНАЯ находка раунда

`is_appstore_build: false` в конфигурации energygram → `appBuildType = .internal` → upstream-дефолт
`autoBenchmarkReflectors = true` для internal builds. Результат: **на каждый переход приложения в
foreground запускался bandwidth-бенчмарк — 30 пакетов/сек × 5 секунд (~440 КБ) + radio tail**,
чисто ради print в лог, потребителей результатов нет. Для активного пользователя (50+ открытий
в день) — минуты жизни сотового радио ежедневно. Отключён по умолчанию во всех типах билдов;
developer-инструмент остаётся доступен как explicit opt-in в experimental settings.

Урок: debug/telemetry-фичи апстрима, активные в internal builds, — отдельная поверхность аудита
для форка, шипящего internal build конечным пользователям. Остальные internal-gated фичи проверены:
иконки/crash-report — benign, memory-overlay и прочее — за experimental-флагами, аналитики нет вообще.

### Финальный sweep (post-release5): остаточные поверхности

Проверено и закрыто без изменений:
- **Wallet (TON)**: demand-driven обновления (updateScreenDemand), единственный поллинг — 3с после перемещения
  подарка в кошелёк, bounded 10 минутами, редкое событие. WalletCard motion — subscriber-counted.
- **ContactSync**: операционная модель (server/user-driven), не периодика.
- **NetworkTelemetry**: авторская A/B инфраструктура, спроектирована power-conscious (0.4µs/запрос, wrapper
  отсутствует когда выключена), server-driven — не трогаем.
- **Widget release-check / self-test prints**: за `#if DEBUG` + launch-аргументами — в релизе отсутствуют.
- **LoggingSettings**: logToFile/logToConsole false по умолчанию.
- **Motion-сенсоры** (QrStudio, WalletCard, камера, WebUI): все subscriber/lifecycle-bound, deviceMotion —
  копроцессорный low-power.
- **Экспериментальные дефолты**: все false.

Статический аудит исчерпан по всем поверхностям: таймеры, сенсоры, радио, крипто, медиа-пайплайны,
расширения, виджеты, debug/telemetry, foreground/push-триггеры, storage, кошелёк, launch-путь.
Оставшаяся работа — device-валидация по runbook.

- **Wave-5j ordering-нюанс — documented, не трогаем**: при замене fetch'а (новый медиа-аттачмент той же
  нотификации) afterDisposed старого выставляет keep-флаг false пока новый активен. Последствие —
  worker-коннекшены не греются во время активного fetch'а, но активный fetch и так держит коннекшен;
  конечное состояние всегда корректно (false). Направление ошибки battery-safe, refcount добавил бы
  риск утечки счётчика (возврат исходного бага). Решено оставить.

- **EnergyUsageSettings.de faults — открытый продуктовый вопрос**: upstream-дефолты держат autoplay
  video/GIF, loop stickers/emoji, translucency, extendBackgroundWork, autodownloadInBackground
  включёнными (гейтуются только power-saving режимом при <15% батареи). Готовый пресет
  `powerSavingDefault` существует. Переключение дефолтов для новых установок energygram — видимое
  UX-изменение (чаты перестанут авто-проигрывать), решение за владельцем продукта: миссия волн
  была "тот же UX дешевле", а не урезанный UX. Bluetooth-поверхности нет вообще — чисто.

## Wave 6 — продуктовые дефолты (по решению владельца)

- **6a: playback-анимации off по умолчанию** (autoplayVideo, autoplayGif, loopStickers, loopEmoji).
  Автоплей — непрерывные декодеры в каждом чате, крупнейший always-on UX расход. Видео играет
  по тапу, стикеры/эмодзи анимируются один раз. Translucency/background/autodownload оставлены
  upstream (отзывчивость важнее). Применяется к новым установкам и всем, кто не кастомизировал
  тумблеры (decode fallback); явный выбор пользователя всегда побеждает. Решение владельца:
  "только анимации/воспроизведение".
- **6b: autodownloadInBackground off по умолчанию** — несмотря на имя, гейтит прелоад медиа из
  чат-листа целиком: медиа больше не скачивается спекулятивно для чатов, которые пользователь
  может никогда не открыть. Радио — топ расход батареи. Цена UX: фото/видео в чате догружаются
  при открытии вместо мгновенного показа. Автодownload в ОТКРЫТОМ чате (MediaAutoDownloadSettings)
  не затронут — видимое медиа качается как раньше. Решение владельца.
